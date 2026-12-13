import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/providers/club_detail_providers.dart';
import 'package:viro_team_v2/features/lineup/providers/match_lineup_controller.dart';
import 'package:viro_team_v2/features/lineup/providers/match_lineup_state.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_bench.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_court.dart';
import 'package:viro_team_v2/features/members/providers/member_providers.dart';
import 'package:viro_team_v2/features/teams/providers/team_providers.dart';
import 'package:viro_team_v2/features/training/providers/training_providers.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/club_member.dart';
import 'package:viro_team_v2/models/match_lineup.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/services/lineup/lineup_formations.dart';
import 'package:viro_team_v2/services/lineup/lineup_logic.dart';
import 'package:viro_team_v2/widgets/common/viro_avatar_stack.dart';

// Réexporte les modèles d'état et le contrôleur : les importeurs de ce
// fichier (écran, feuilles, tests) continuent de voir l'API publique.
export 'match_lineup_controller.dart';
export 'match_lineup_state.dart';

/// Événement du match en direct (délègue à [trainingFeedbackServiceProvider]).
final matchLineupEventProvider = StreamProvider.autoDispose
    .family<ClubEvent?, ({String clubId, String eventId})>((ref, target) {
      if (ref.watch(trainingAuthUidProvider) == null) {
        return Stream.value(null);
      }
      return ref
          .watch(trainingFeedbackServiceProvider)
          .watchEvent(clubId: target.clubId, eventId: target.eventId);
    });

/// Propositions soumises par les coachs de l'équipe pour le match.
final matchLineupProposalsProvider = StreamProvider.autoDispose
    .family<List<MatchLineup>, MatchLineupArgs>((ref, args) {
      return ref
          .watch(matchLineupServiceProvider)
          .watchProposals(
            clubId: args.clubId,
            eventId: args.eventId,
            teamId: args.teamId,
          );
    });

/// Compos enregistrées de l'équipe, triées par `updatedAt` décroissant.
final savedLineupsProvider = StreamProvider.autoDispose
    .family<List<SavedLineup>, ({String clubId, String teamId})>((ref, target) {
      return ref
          .watch(matchLineupServiceProvider)
          .watchSaved(clubId: target.clubId, teamId: target.teamId);
    });

/// Construit les onglets des coachs : moi d'abord (« Toi »), puis les
/// coachs de l'équipe ayant un compte, triés par prénom. Un ancien coach
/// qui a soumis mais n'encadre plus l'équipe n'a pas d'onglet.
List<MatchLineupCoachTab> buildMatchLineupCoachTabs({
  required String myUid,
  required List<String> coachIds,
  required Map<String, ClubMember> membersById,
  required List<MatchLineup> proposals,
}) {
  final byCoach = {
    for (final proposal in proposals) proposal.coachUid: proposal,
  };
  final others = <MatchLineupCoachTab>[];
  for (final coachId in coachIds.toSet()) {
    if (coachId == myUid) continue;
    final member = membersById[coachId];
    // Une fiche liée vit à `members/{uid}` : sans compte, pas de soumission.
    if (member == null || member.accountUid != coachId) continue;
    others.add(
      MatchLineupCoachTab(
        coachUid: coachId,
        label: member.preferredFirstName.isNotEmpty
            ? member.preferredFirstName
            : member.initials,
        isMe: false,
        proposal: byCoach[coachId],
      ),
    );
  }
  others.sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));
  return [
    MatchLineupCoachTab(
      coachUid: myUid,
      label: AppCopy.lineup.myTabLabel,
      isMe: true,
      proposal: byCoach[myUid],
    ),
    ...others,
  ];
}

/// Onglets des coachs de l'équipe avec leur proposition éventuelle.
final matchLineupCoachTabsProvider = Provider.autoDispose
    .family<List<MatchLineupCoachTab>, MatchLineupArgs>((ref, args) {
      final myUid = ref.watch(trainingAuthUidProvider);
      if (myUid == null) return const [];
      final teams = ref.watch(clubTeamsProvider(args.clubId)).value ?? const [];
      final coachIds = [
        for (final team in teams)
          if (team.id == args.teamId) ...team.coachIds,
      ];
      final members =
          ref.watch(clubMembersProvider(args.clubId)).value ?? const [];
      final proposals =
          ref.watch(matchLineupProposalsProvider(args)).value ?? const [];
      return buildMatchLineupCoachTabs(
        myUid: myUid,
        coachIds: coachIds,
        membersById: {for (final member in members) member.memberId: member},
        proposals: proposals,
      );
    });

/// Construit avatars + alertes d'une [SavedLineup] face au [event] courant.
SavedLineupTileData buildSavedLineupTileData({
  required SavedLineup lineup,
  required ClubEvent event,
  required Map<String, ClubMember> membersById,
  LineupSport? sport,
}) {
  final copy = AppCopy.lineup;
  final liberoId = lineup.slots.liberoId;
  return SavedLineupTileData(
    lineup: lineup,
    formation: sport == null
        ? null
        : resolveLineupFormation(sport, lineup.slots.formationId),
    zoneAvatars: {
      for (final entry in lineup.slots.zones.entries)
        entry.key: _savedAvatarItem(
          memberId: entry.value,
          membersById: membersById,
          event: event,
          copy: copy,
        ),
    },
    liberoAvatar: liberoId == null
        ? null
        : _savedAvatarItem(
            memberId: liberoId,
            membersById: membersById,
            event: event,
            copy: copy,
            libero: true,
          ),
    warnings: lineupWarnings(lineup.slots, event),
  );
}

ViroAvatarStackItem _savedAvatarItem({
  required String memberId,
  required Map<String, ClubMember> membersById,
  required ClubEvent event,
  required AppCopyLineup copy,
  bool libero = false,
}) {
  final member = membersById[memberId];
  final status = lineupPlayerStatus(event, memberId);
  final pending =
      status == LineupPlayerStatus.maybe ||
      status == LineupPlayerStatus.unanswered;
  final tone = switch (status) {
    LineupPlayerStatus.absent => ViroAvatarTone.unavailable,
    LineupPlayerStatus.notConvoked => ViroAvatarTone.notConvoked,
    _ when libero => ViroAvatarTone.libero,
    _ when pending => ViroAvatarTone.unconfirmed,
    _ => ViroAvatarTone.normal,
  };
  return ViroAvatarStackItem(
    label: member?.initials ?? copy.unknownMemberInitial,
    tone: tone,
    pending: pending,
  );
}

/// Terrain + banc + compteur dérivés (pas de calcul dans [build] de l'écran).
final matchLineupViewProvider = Provider.autoDispose
    .family<MatchLineupView, MatchLineupArgs>((ref, args) {
      final copy = AppCopy.lineup;
      final event = ref
          .watch(
            matchLineupEventProvider((
              clubId: args.clubId,
              eventId: args.eventId,
            )),
          )
          .value;
      final lineupState = ref.watch(matchLineupControllerProvider(args));
      final proposals =
          ref.watch(matchLineupProposalsProvider(args)).value ?? const [];
      final members =
          ref.watch(clubMembersProvider(args.clubId)).value ?? const [];
      final membersById = {
        for (final member in members) member.memberId: member,
      };
      final savedCount =
          ref
              .watch(
                savedLineupsProvider((
                  clubId: args.clubId,
                  teamId: args.teamId,
                )),
              )
              .value
              ?.length ??
          0;

      if (event == null) {
        return MatchLineupView(
          courtPlayers: const {},
          benchPlayers: const {},
          savedCount: savedCount,
        );
      }

      String initialsOf(String memberId) =>
          membersById[memberId]?.initials ?? copy.unknownMemberInitial;

      String fullNameOf(String memberId) =>
          membersById[memberId]?.fullName.isNotEmpty == true
          ? membersById[memberId]!.fullName
          : copy.unknownMemberInitial;

      ({String firstName, String lastName}) benchNameOf(String memberId) {
        final member = membersById[memberId];
        return benchDisplayNameParts(
          firstName: member?.firstName,
          lastName: member?.lastName,
          displayName: member?.displayName,
          fallbackFirstName: copy.unknownMemberInitial,
        );
      }

      final courtPlayers = <String, LineupCourtPlayer>{
        for (final memberId in {
          ...lineupState.slots.memberIds,
          for (final proposal in proposals) ...proposal.slots.memberIds,
          ...event.teamMemberIds,
        })
          memberId: LineupCourtPlayer(
            initials: initialsOf(memberId),
            firstName:
                membersById[memberId]?.preferredFirstName ??
                copy.unknownMemberInitial,
            fullName: fullNameOf(memberId),
            status: lineupPlayerStatus(event, memberId),
          ),
      };
      final benchPlayers = <String, LineupBenchPlayer>{
        for (final memberId in event.teamMemberIds)
          if (!event.excludedMemberIds.contains(memberId))
            memberId: LineupBenchPlayer(
              memberId: memberId,
              initials: initialsOf(memberId),
              firstName: benchNameOf(memberId).firstName,
              lastName: benchNameOf(memberId).lastName,
              fullName: fullNameOf(memberId),
              status: lineupPlayerStatus(event, memberId),
            ),
      };

      return MatchLineupView(
        courtPlayers: courtPlayers,
        benchPlayers: benchPlayers,
        savedCount: savedCount,
      );
    });

/// Tuiles de la feuille « compos enregistrées » (avatars + warnings précalculés).
final savedLineupTilesProvider = Provider.autoDispose
    .family<List<SavedLineupTileData>, MatchLineupArgs>((ref, args) {
      final event = ref
          .watch(
            matchLineupEventProvider((
              clubId: args.clubId,
              eventId: args.eventId,
            )),
          )
          .value;
      final lineups =
          ref
              .watch(
                savedLineupsProvider((
                  clubId: args.clubId,
                  teamId: args.teamId,
                )),
              )
              .value ??
          const [];
      if (event == null) return const [];
      final members =
          ref.watch(clubMembersProvider(args.clubId)).value ?? const [];
      final sport = ref.watch(matchLineupSportProvider(args.clubId)).value;
      final membersById = {
        for (final member in members) member.memberId: member,
      };
      return [
        for (final lineup in lineups)
          buildSavedLineupTileData(
            lineup: lineup,
            event: event,
            membersById: membersById,
            sport: sport,
          ),
      ];
    });

/// Sport de compo du club (`null` tant que le club charge ou s'il n'est pas
/// géré) : décide du terrain (volley à zones ou formation) et du banc.
final matchLineupSportProvider = Provider.autoDispose
    .family<AsyncValue<LineupSport?>, String>((ref, clubId) {
      return ref
          .watch(clubProvider(clubId))
          .whenData((club) => lineupSportFor(club?.sport));
    });
