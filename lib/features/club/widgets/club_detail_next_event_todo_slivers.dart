import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';

import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_detail_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_overview_providers.dart';
import 'package:viro_team_v2/features/club/widgets/club_detail_section_title.dart';
import 'package:viro_team_v2/features/club/widgets/club_fee_due_banner.dart';
import 'package:viro_team_v2/features/fees/utils/fee_format.dart';
import 'package:viro_team_v2/features/home/providers/home_teams_provider.dart';
import 'package:viro_team_v2/features/home/providers/member_events_provider.dart';
import 'package:viro_team_v2/features/home/widgets/event_rsvp_card.dart';
import 'package:viro_team_v2/features/planning/providers/planning_notice_providers.dart';
import 'package:viro_team_v2/features/planning/widgets/member_upcoming_events_list.dart';
import 'package:viro_team_v2/models/club.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/club_team.dart';
import 'package:viro_team_v2/models/planning_notice.dart';
import 'package:viro_team_v2/widgets/common/section_shimmer.dart';
import 'package:viro_team_v2/widgets/common/viro_card.dart';
import 'package:viro_team_v2/widgets/common/viro_empty_error_state.dart';
import 'package:viro_team_v2/widgets/lists/planning_notice_list_tile.dart';

/// Clé de masquage optimiste pour la fiche [memberId] et l'événement
/// [eventId] (partagée avec l'écran fiche club).
String clubDetailHiddenPendingKey(String memberId, String eventId) =>
    '$memberId/$eventId';

/// « Prochain événement » (toujours visible, RSVP intégré) puis « À faire »
/// (autres convocations sans réponse, cotisation à régler, avis fédération)
/// s'il y a lieu.
List<Widget> buildClubDetailNextEventTodoSlivers(
  BuildContext context,
  WidgetRef ref, {
  required Club club,
  required AsyncValue<ClubEventsState> eventsAsync,
  required ClubFeeSummary? fee,
  required Color accent,
  Color? accentSecondary,
  required Set<String> hiddenPendingKeys,
  required Set<String> busyNoticeIds,
  required void Function(ClubEvent event, RsvpStatus status) onSetRsvp,
  required void Function({
    required ClubEvent event,
    required Map<String, ClubTeam> teams,
  })
  onShowEventDetail,
  required Future<void> Function(PlanningNotice notice) onAcknowledgeNotice,
  required Future<void> Function(PlanningNotice notice) onRestoreNotice,
}) {
  final clubId = club.id;
  final feeDue = fee != null && fee.kind == ClubFeeSummaryKind.due;

  return eventsAsync.when(
    loading: () => [
      const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.all(ViroSpacing.screenHorizontal),
          child: SectionShimmer(itemCount: 1),
        ),
      ),
    ],
    error: (_, _) => [
      SliverToBoxAdapter(
        child: ViroErrorState(
          onRetry: () => ref.invalidate(memberEventsProvider),
        ),
      ),
    ],
    data: (state) {
      final next = state.upcoming.where((e) => !e.canceled).firstOrNull;
      // Vue « Moi » : convocations de sa propre fiche (members/{uid}).
      final selfMemberId = ref.watch(authStateProvider).value?.uid ?? '';
      final otherPending = state.pending
          .where(
            (e) =>
                e.id != next?.id &&
                !hiddenPendingKeys.contains(
                  clubDetailHiddenPendingKey(selfMemberId, e.id),
                ),
          )
          .toList();
      final teamsByClub =
          ref.watch(homeClubTeamsProvider).value ??
          const <String, Map<String, ClubTeam>>{};
      final notices =
          selfMemberId.isEmpty
              ? const <PlanningNotice>[]
              : ref
                      .watch(
                        pendingPlanningNoticesProvider((
                          clubId: clubId,
                          memberId: selfMemberId,
                        )),
                      )
                      .value ??
                  const <PlanningNotice>[];

      return [
        SliverToBoxAdapter(
          child: ClubDetailSectionTitle(
            title: AppCopy.club.nextEventSection,
            accentColor: accent,
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(
            horizontal: ViroSpacing.screenHorizontal,
          ),
          sliver: SliverToBoxAdapter(
            child: next == null
                ? ViroCard(
                    elevated: false,
                    child: Text(
                      AppCopy.club.noUpcomingEvent,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.viroPalette.textSecondary,
                      ),
                    ),
                  )
                : MemberUpcomingEventsList(
                    events: [next],
                    maxEvents: 1,
                    clubNames: {clubId: club.name},
                    clubColors: {clubId: accent},
                    clubSecondaryColors: {clubId: accentSecondary},
                    teamsByClub: teamsByClub,
                    onShowDetail: onShowEventDetail,
                    onSetRsvp: (event, status) => setMemberEventRsvp(
                      ref: ref,
                      context: context,
                      event: event,
                      status: status,
                      failureMessage: AppCopy.club.rsvpFailed,
                    ),
                  ),
          ),
        ),
        if (otherPending.isNotEmpty || feeDue || notices.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: ClubDetailSectionTitle(
              title: AppCopy.club.todoSection,
              accentColor: accent,
            ),
          ),
          if (feeDue)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                ViroSpacing.screenHorizontal,
                0,
                ViroSpacing.screenHorizontal,
                ViroSpacing.md,
              ),
              sliver: SliverToBoxAdapter(
                child: ClubFeeDueBanner(
                  title: AppCopy.club.feeDueTodo(
                    formatFeeAmountCents(fee.remainingCents),
                  ),
                  onTap: () => context.push(AppRoutes.clubMyFeePath(clubId)),
                ),
              ),
            ),
          if (notices.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.symmetric(
                horizontal: ViroSpacing.screenHorizontal,
              ),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate((context, index) {
                  final notice = notices[index];
                  return PlanningNoticeListTile(
                    notice: notice,
                    busy: busyNoticeIds.contains(notice.id),
                    onAcknowledge: () =>
                        unawaited(onAcknowledgeNotice(notice)),
                    onRestore: notice.isRestore
                        ? () => unawaited(onRestoreNotice(notice))
                        : null,
                  );
                }, childCount: notices.length),
              ),
            ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: ViroSpacing.screenHorizontal,
            ),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate((context, index) {
                final event = otherPending[index];
                return EventRsvpCard(
                  event: event,
                  clubName: club.name,
                  clubColor: accent,
                  clubColorSecondary: accentSecondary,
                  onPresent: () => onSetRsvp(event, RsvpStatus.yes),
                  onAbsent: () => onSetRsvp(event, RsvpStatus.no),
                );
              }, childCount: otherPending.length),
            ),
          ),
        ],
      ];
    },
  );
}
