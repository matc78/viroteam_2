import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:viro_team_v2/config/viro_motion.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/providers/club_detail_providers.dart';
import 'package:viro_team_v2/features/members/providers/member_providers.dart';
import 'package:viro_team_v2/features/members/widgets/member_detail_sheet.dart';
import 'package:viro_team_v2/features/planning/utils/planning_rsvp_badge.dart';
import 'package:viro_team_v2/features/planning/widgets/planning_member_rsvp_row.dart';
import 'package:viro_team_v2/features/teams/providers/team_providers.dart';
import 'package:viro_team_v2/features/teams/utils/team_roster_members.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/club_member.dart';
import 'package:viro_team_v2/models/club_team.dart';
import 'package:viro_team_v2/widgets/common/viro_empty_error_state.dart';
import 'package:viro_team_v2/widgets/common/viro_logo_loader.dart';
import 'package:viro_team_v2/widgets/common/viro_role_badge.dart';

/// Liste des réponses des convoqués de l'événement : compteur, coachs en tête
/// puis joueurs, lignes [PlanningMemberRsvpRow] avec œil « vu » en cascade.
class PlanningEventDetailMembersSection extends ConsumerWidget {
  const PlanningEventDetailMembersSection({
    super.key,
    required this.clubId,
    required this.event,
    this.excludeCoachUids = const {},
    required this.canEditMemberRsvp,
    required this.onRsvpSelected,
  });

  final String clubId;
  final ClubEvent event;
  final Set<String> excludeCoachUids;

  /// Droit d'éditer le RSVP d'un convoqué (calculé par la feuille).
  final bool canEditMemberRsvp;

  /// RSVP édité par le staff sur un convoqué de la liste.
  final void Function(String memberId, RsvpStatus status) onRsvpSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context).textTheme;
    final palette = context.viroPalette;
    final membersAsync = ref.watch(clubMembersProvider(clubId));
    final teams = ref.watch(clubTeamsProvider(clubId)).value ?? [];
    final eventTeams = _eventTeams(teams);

    return membersAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(ViroSpacing.xl),
        child: Center(child: ViroLogoLoader()),
      ),
      error: (_, _) => const ViroErrorState(),
      data: (members) {
        final entries = _sortedEntries(
          indexClubMembersById(members),
          eventTeams,
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              AppCopy.planning.responsesCount(entries.length),
              style: theme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: palette.brandText,
              ),
            ),
            const SizedBox(height: ViroSpacing.sm),
            if (entries.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: ViroSpacing.lg),
                child: Text(
                  AppCopy.planning.noMembersCalled,
                  style: theme.bodyMedium?.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
              )
            else
              ..._memberRows(context, ref, entries),
          ],
        );
      },
    );
  }

  /// Coachs en tête, puis joueurs ; dans chaque groupe : présent → en attente →
  /// absent, puis alphabétique.
  List<({String id, ClubMember member, ViroRole? badge})> _sortedEntries(
    Map<String, ClubMember> byId,
    List<ClubTeam> eventTeams,
  ) {
    int order(RsvpStatus status) => switch (status) {
      RsvpStatus.yes => 0,
      RsvpStatus.none || RsvpStatus.maybe => 1,
      RsvpStatus.no => 2,
    };

    int compareEntries(
      ({String id, ClubMember member, ViroRole? badge}) left,
      ({String id, ClubMember member, ViroRole? badge}) right,
    ) {
      final statusOrder = order(
        event.rsvpStatusForUser(left.id),
      ).compareTo(order(event.rsvpStatusForUser(right.id)));
      if (statusOrder != 0) return statusOrder;
      return left.member.fullName.toLowerCase().compareTo(
        right.member.fullName.toLowerCase(),
      );
    }

    final seenIds = <String>{};
    final coachEntries = <({String id, ClubMember member, ViroRole? badge})>[];

    for (final team in eventTeams) {
      for (final coachId in team.coachIds) {
        final member = byId[coachId];
        if (member == null || !seenIds.add(coachId)) continue;
        coachEntries.add((
          id: coachId,
          member: member,
          badge: planningRsvpRowBadge(
            event: event,
            member: member,
            coachesEventTeam: true,
          ),
        ));
      }
    }
    coachEntries.sort(compareEntries);

    final playerEntries = <({String id, ClubMember member, ViroRole? badge})>[];
    for (final id in event.playerMemberIds(excludeCoachUids)) {
      final member = byId[id];
      if (member == null || !seenIds.add(id)) continue;
      playerEntries.add((
        id: id,
        member: member,
        badge: planningRsvpRowBadge(
          event: event,
          member: member,
          coachesEventTeam: false,
        ),
      ));
    }
    playerEntries.sort(compareEntries);

    return [...coachEntries, ...playerEntries];
  }

  /// Lignes de réponse ; les yeux « vu » s'ouvrent en cascade dans l'ordre
  /// de la liste (rang compté parmi les seules lignes « vu »).
  List<Widget> _memberRows(
    BuildContext context,
    WidgetRef ref,
    List<({String id, ClubMember member, ViroRole? badge})> entries,
  ) {
    final club = ref.watch(clubProvider(clubId)).value;
    final accent = ref.watch(clubMemberAccentProvider(clubId));
    var seenRank = 0;
    final rows = <Widget>[];
    for (final entry in entries) {
      final status = event.rsvpStatusForUser(entry.id);
      final lastUpdatedAt = event.rsvpUpdatedAtForUser(entry.id);
      final seenAt = event.seenAtForUser(entry.id);
      final opensEye =
          seenAt != null &&
          PlanningMemberRsvpRow.showsSeenEye(
            status: status,
            lastUpdatedAt: lastUpdatedAt,
          );
      final member = entry.member;
      rows.add(
        PlanningMemberRsvpRow(
          key: ValueKey(entry.id),
          member: member,
          status: status,
          lastUpdatedAt: lastUpdatedAt,
          seenAt: seenAt,
          seenEyeDelay: opensEye
              ? ViroMotion.seenEyeStartDelay +
                    ViroMotion.seenEyeStagger * seenRank++
              : Duration.zero,
          badge: entry.badge,
          onRsvpSelected: canEditMemberRsvp
              ? (next) => onRsvpSelected(entry.id, next)
              : null,
          onProfileTap: club != null && member.hasLinkedAccount
              ? () => showMemberDetailSheet(
                  context,
                  ref: ref,
                  club: club,
                  member: member,
                  accentColor: accent,
                )
              : null,
        ),
      );
    }
    return rows;
  }

  /// Équipes ciblées par l'événement (aucune si pas d'équipe liée).
  List<ClubTeam> _eventTeams(List<ClubTeam> teams) {
    if (event.teamIds.isEmpty) return const [];
    final eventTeamIds = event.teamIds.toSet();
    return teams.where((team) => eventTeamIds.contains(team.id)).toList();
  }
}
