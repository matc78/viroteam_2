import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/providers/club_detail_providers.dart';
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
import 'package:viro_team_v2/services/lineup/match_lineup_service.dart';
import 'package:viro_team_v2/widgets/common/viro_avatar_stack.dart';

/// Identifiants club / match / équipe pour le contrôleur de compo.
typedef MatchLineupArgs = ({String clubId, String eventId, String teamId});

/// État de l'écran de compo : ma compo en cours (slots, sélection, source,
/// dirty) et l'onglet de coach consulté.
class MatchLineupState {
  const MatchLineupState({
    this.slots = LineupSlots.empty,
    this.selectedId,
    this.sourceLineupName,
    this.sourceLineupId,
    this.dirty = false,
    this.submitting = false,
    this.viewedCoachUid,
  });

  /// Placement de ma compo (zones + libéro).
  final LineupSlots slots;

  /// Joueur surligné en attente d'un tap sur une case, ou `null`.
  final String? selectedId;

  /// Nom de la compo enregistrée dont on est parti, si applicable.
  final String? sourceLineupName;

  /// Id de la compo enregistrée source, si applicable.
  final String? sourceLineupId;

  /// `true` si modifiée depuis le dernier chargement / la dernière soumission.
  final bool dirty;

  /// `true` pendant l'écriture de [MatchLineupController.submit].
  final bool submitting;

  /// Coach dont on consulte l'onglet (lecture seule) ; `null` = mon onglet.
  final String? viewedCoachUid;

  /// Copie avec les champs fournis ([clearSelection] retire la sélection,
  /// [clearViewedCoach] revient sur mon onglet).
  MatchLineupState copyWith({
    LineupSlots? slots,
    String? selectedId,
    String? sourceLineupName,
    String? sourceLineupId,
    bool? dirty,
    bool? submitting,
    String? viewedCoachUid,
    bool clearSelection = false,
    bool clearSource = false,
    bool clearViewedCoach = false,
  }) => MatchLineupState(
    slots: slots ?? this.slots,
    selectedId: clearSelection ? null : (selectedId ?? this.selectedId),
    sourceLineupName: clearSource
        ? null
        : (sourceLineupName ?? this.sourceLineupName),
    sourceLineupId: clearSource
        ? null
        : (sourceLineupId ?? this.sourceLineupId),
    dirty: dirty ?? this.dirty,
    submitting: submitting ?? this.submitting,
    viewedCoachUid: clearViewedCoach
        ? null
        : (viewedCoachUid ?? this.viewedCoachUid),
  );
}

/// Vue dérivée pour l'écran : jetons terrain / banc + compteur enregistrées.
class MatchLineupView {
  const MatchLineupView({
    required this.courtPlayers,
    required this.benchPlayers,
    required this.savedCount,
  });

  /// Infos d'affichage indexées par memberId (terrain + libéro, toutes
  /// propositions confondues).
  final Map<String, LineupCourtPlayer> courtPlayers;

  /// Convoqués du match (hors exclus), indexés par memberId.
  final Map<String, LineupBenchPlayer> benchPlayers;

  /// Nombre de compos enregistrées de l'équipe.
  final int savedCount;
}

/// Onglet d'un coach de l'équipe au-dessus du terrain.
class MatchLineupCoachTab {
  const MatchLineupCoachTab({
    required this.coachUid,
    required this.label,
    required this.isMe,
    required this.proposal,
  });

  /// Uid du coach (id de sa proposition).
  final String coachUid;

  /// Libellé de l'onglet : « Toi » ou le prénom du coach.
  final String label;

  /// `true` pour l'onglet du coach connecté.
  final bool isMe;

  /// Proposition soumise, `null` si pas encore soumise.
  final MatchLineup? proposal;
}

/// Présentation d'une tuile de la feuille des compos enregistrées.
class SavedLineupTileData {
  const SavedLineupTileData({
    required this.lineup,
    required this.zoneAvatars,
    required this.liberoAvatar,
    required this.warnings,
    this.formation,
  });

  /// Compo source.
  final SavedLineup lineup;

  /// Pastille par zone occupée (1 à 6), face au match courant.
  final Map<int, ViroAvatarStackItem> zoneAvatars;

  /// Pastille du libéro, `null` si la case est vide.
  final ViroAvatarStackItem? liberoAvatar;

  /// Compteurs « non dispo » / « non confirmés ».
  final ({int unavailable, int unconfirmed}) warnings;

  /// Formation résolue (hors volley), pour le mini-terrain à postes.
  final LineupFormation? formation;
}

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

/// Contrôleur de la compo : ma compo (sélection, placement, chargement,
/// soumission) et l'onglet de coach consulté.
class MatchLineupController extends Notifier<MatchLineupState> {
  /// Crée le contrôleur pour [args] (club, événement, équipe).
  MatchLineupController(this.args);

  /// Identifiants du match et de l'équipe.
  final MatchLineupArgs args;

  ClubEvent? _event;
  bool _initializedFromProposal = false;

  MatchLineupApi get _service => ref.read(matchLineupServiceProvider);

  String? get _uid => ref.read(trainingAuthUidProvider);

  @override
  MatchLineupState build() {
    final eventRef = (clubId: args.clubId, eventId: args.eventId);
    // Lecture seule (pas de watch) : un watch rejouerait build() à chaque
    // RSVP et réinitialiserait les slots (Review Focus 2).
    _event = ref.read(matchLineupEventProvider(eventRef)).asData?.value;
    ref.listen<AsyncValue<ClubEvent?>>(matchLineupEventProvider(eventRef), (
      _,
      next,
    ) {
      _event = next.asData?.value;
    }, fireImmediately: true);

    // Ma proposition déjà connue (cas normal : l'écran attend la 1ʳᵉ valeur
    // des propositions avant de lire le contrôleur) : état initial direct.
    // `state` ne peut pas être lu pendant build(), d'où pas de
    // fireImmediately ci-dessous.
    var initial = const MatchLineupState();
    final proposals = ref.read(matchLineupProposalsProvider(args));
    if (proposals.hasValue) {
      _initializedFromProposal = true;
      initial = _stateFromProposal(_mine(proposals.requireValue)) ?? initial;
    }

    ref.listen<AsyncValue<List<MatchLineup>>>(
      matchLineupProposalsProvider(args),
      (_, next) {
        if (_initializedFromProposal) return;
        if (!next.hasValue) return;
        _initializedFromProposal = true;
        // Placements déjà faits avant la 1ʳᵉ valeur : ne pas écraser.
        if (state.dirty) return;
        final restored = _stateFromProposal(_mine(next.requireValue));
        if (restored != null) state = restored;
      },
    );

    return initial;
  }

  /// Ma proposition parmi [proposals], ou `null`.
  MatchLineup? _mine(List<MatchLineup> proposals) {
    final uid = _uid;
    for (final proposal in proposals) {
      if (proposal.coachUid == uid) return proposal;
    }
    return null;
  }

  /// État restauré depuis [proposal], `null` s'il n'y en a pas.
  MatchLineupState? _stateFromProposal(MatchLineup? proposal) {
    if (proposal == null) return null;
    return MatchLineupState(
      slots: proposal.slots,
      sourceLineupId: proposal.sourceLineupId,
      sourceLineupName: proposal.sourceLineupName,
    );
  }

  /// Affiche l'onglet du coach [coachUid] ; [isMe] revient sur mon onglet.
  void showCoach(String coachUid, {required bool isMe}) {
    state = isMe
        ? state.copyWith(clearViewedCoach: true)
        : state.copyWith(viewedCoachUid: coachUid, clearSelection: true);
  }

  /// Reprend [proposal] d'un collègue comme point de départ de ma compo,
  /// filtrée sur les convoqués, et revient sur mon onglet. Retourne le
  /// nombre de cases laissées vides.
  int adopt(MatchLineup proposal, ClubEvent event) {
    final loaded = loadSavedLineup(
      SavedLineup(
        id: proposal.coachUid,
        name: '',
        nameKey: '',
        slots: proposal.slots,
      ),
      event,
    );
    state = MatchLineupState(
      slots: loaded.slots,
      sourceLineupId: proposal.sourceLineupId,
      sourceLineupName: proposal.sourceLineupName,
      dirty: true,
    );
    return loaded.emptied;
  }

  /// Vide le terrain (titulaires et libéro) en gardant la formation : ma
  /// compo devient modifiée, sans source ; rien n'est soumis.
  void clear() {
    if (state.slots.isEmpty) return;
    state = MatchLineupState(
      slots: LineupSlots(formationId: state.slots.formationId),
      dirty: true,
    );
  }

  /// Passe ma compo en [formation] : chacun garde son numéro de case, ceux
  /// dont la case disparaît retournent au banc. Retourne leur nombre.
  int setFormation(LineupFormation formation) {
    final current = state.slots.formationId;
    if (current == formation.id) return 0;
    final applied = applyLineupFormation(
      state.slots,
      formationId: formation.id,
      slotCount: formation.slotCount,
    );
    state = state.copyWith(
      slots: applied.slots,
      clearSelection: true,
      dirty: true,
    );
    return applied.benched;
  }

  /// Le remplaçant [benchMemberId] prend la place du titulaire [starterId],
  /// qui retourne au banc (titulaire déposé sur un remplaçant).
  void swapWithStarter(String benchMemberId, String starterId) {
    final spot = lineupSpotOf(state.slots, starterId);
    if (spot == null) return;
    drop(benchMemberId, spot);
  }

  /// Sélectionne / désélectionne [memberId] ; un absent encore au banc
  /// n'est pas sélectionnable.
  ///
  /// Avec un joueur déjà sélectionné, si l'un des deux est titulaire, ils
  /// échangent leurs places (un remplaçant prend la place du titulaire, qui
  /// retourne au banc) ; deux remplaçants → la sélection change.
  void tapPlayer(String memberId) {
    final selectedId = state.selectedId;
    if (selectedId == memberId) {
      state = state.copyWith(clearSelection: true);
      return;
    }
    final tappedSpot = lineupSpotOf(state.slots, memberId);
    final event = _event;
    if (event != null) {
      final absent =
          lineupPlayerStatus(event, memberId) == LineupPlayerStatus.absent;
      if (absent && tappedSpot == null) return;
    }
    if (selectedId != null) {
      if (tappedSpot != null) {
        _place(selectedId, tappedSpot);
        return;
      }
      final selectedSpot = lineupSpotOf(state.slots, selectedId);
      if (selectedSpot != null) {
        _place(memberId, selectedSpot);
        return;
      }
    }
    state = state.copyWith(selectedId: memberId);
  }

  /// Remet le titulaire sélectionné sur le banc (sans effet sinon).
  void benchSelected() {
    final selectedId = state.selectedId;
    if (selectedId == null) return;
    if (lineupSpotOf(state.slots, selectedId) == null) return;
    _place(selectedId, const BenchSpot());
  }

  /// Place le joueur sélectionné sur [spot] (ou ne fait rien sans sélection).
  void tapSpot(LineupSpot spot) {
    final selectedId = state.selectedId;
    if (selectedId == null) return;
    _place(selectedId, spot);
  }

  /// Dépose [memberId] sur [spot] (glisser-déposer).
  void drop(String memberId, LineupSpot spot) {
    final event = _event;
    if (event != null) {
      final onCourt = state.slots.memberIds.contains(memberId);
      final absent =
          lineupPlayerStatus(event, memberId) == LineupPlayerStatus.absent;
      if (absent && !onCourt && spot is! BenchSpot) return;
    }
    _place(memberId, spot);
  }

  void _place(String memberId, LineupSpot spot) {
    state = state.copyWith(
      slots: placePlayer(state.slots, memberId, spot),
      clearSelection: true,
      dirty: true,
    );
  }

  /// Charge [saved] en filtrant les non convoqués ; renseigne la source.
  ///
  /// Retourne le nombre de cases laissées vides ([emptied]).
  int load(SavedLineup saved, ClubEvent event) {
    final loaded = loadSavedLineup(saved, event);
    state = MatchLineupState(
      slots: loaded.slots,
      sourceLineupId: saved.id,
      sourceLineupName: saved.name,
      dirty: true,
    );
    return loaded.emptied;
  }

  /// Soumet ma compo (y compris vide) : visible des autres coachs.
  Future<void> submit() async {
    if (state.submitting) return;
    final uid = _uid;
    if (uid == null) return;
    state = state.copyWith(submitting: true);
    try {
      await _service.submitProposal(
        clubId: args.clubId,
        eventId: args.eventId,
        teamId: args.teamId,
        uid: uid,
        slots: state.slots,
        sourceLineupId: state.sourceLineupId,
        sourceLineupName: state.sourceLineupName,
      );
      state = state.copyWith(dirty: false, submitting: false);
    } catch (_) {
      state = state.copyWith(submitting: false);
      rethrow;
    }
  }

  /// Enregistre ma compo sous [name] dans la bibliothèque d'équipe.
  Future<SaveLineupResult> saveAs(String name) async {
    final uid = _uid;
    if (uid == null) {
      throw StateError('session absente');
    }
    return _service.saveNamed(
      clubId: args.clubId,
      teamId: args.teamId,
      uid: uid,
      name: name,
      slots: state.slots,
    );
  }
}

/// Contrôleur de compo, vivant tant que l'écran est monté.
final matchLineupControllerProvider = NotifierProvider.autoDispose
    .family<MatchLineupController, MatchLineupState, MatchLineupArgs>(
      MatchLineupController.new,
    );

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
