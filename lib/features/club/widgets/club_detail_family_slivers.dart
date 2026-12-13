import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';

import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/providers/club_detail_providers.dart';
import 'package:viro_team_v2/features/club/services/club_analytics.dart';
import 'package:viro_team_v2/features/club/widgets/announcement_preview.dart';
import 'package:viro_team_v2/features/club/widgets/club_detail_section_title.dart';
import 'package:viro_team_v2/features/club/widgets/club_fee_due_banner.dart';
import 'package:viro_team_v2/features/club/widgets/quick_actions_grid.dart';
import 'package:viro_team_v2/features/fees/models/member_fee.dart';
import 'package:viro_team_v2/features/fees/providers/fee_providers.dart';
import 'package:viro_team_v2/features/fees/utils/fee_format.dart';
import 'package:viro_team_v2/features/home/widgets/event_rsvp_card.dart';
import 'package:viro_team_v2/models/club.dart';
import 'package:viro_team_v2/models/club_announcement.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/widgets/common/section_shimmer.dart';
import 'package:viro_team_v2/widgets/common/viro_empty_error_state.dart';

/// Vue famille de la fiche club (enfant sélectionné) : prochain événement de
/// l'enfant, cotisation à régler, annonces puis accès rapides famille.
List<Widget> buildClubDetailFamilySlivers(
  BuildContext context,
  WidgetRef ref, {
  required Club club,
  required Color memberAccent,

  /// Non utilisée dans la vue famille (pas de bloc gestion) ; conservée pour
  /// l'appel symétrique de l'écran.
  required Color managementAccent,
  Color? accentSecondary,
  required String childMemberId,
  required String childLabel,
  required AsyncValue<ClubEventsState> eventsAsync,
  required AsyncValue<List<ClubAnnouncement>> announcementsAsync,
  required void Function(ClubEvent event, RsvpStatus status) onSetRsvp,
  required void Function({
    required String action,
    required String zone,
    required String route,
    String? badgeOverride,
  })
  onTrackAction,
}) {
  final clubId = club.id;
  final feeAsync = ref.watch(
    myFeeProvider((clubId: clubId, memberId: childMemberId)),
  );

  return [
    ...eventsAsync.when(
      loading: () => [
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.all(ViroSpacing.screenHorizontal),
            child: SectionShimmer(itemCount: 1),
          ),
        ),
      ],
      error: (_, _) => [const SliverToBoxAdapter(child: ViroErrorState())],
      data: (state) {
        final next = state.upcoming.firstOrNull;
        if (next == null) {
          return [
            SliverToBoxAdapter(
              child: ClubDetailSectionTitle(
                title: AppCopy.club.nextEventSection,
                accentColor: memberAccent,
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: ViroSpacing.screenHorizontal,
                ),
                child: Text(AppCopy.club.noUpcomingForChild(childLabel)),
              ),
            ),
          ];
        }
        return [
          SliverToBoxAdapter(
            child: ClubDetailSectionTitle(
              title: AppCopy.club.nextEventSection,
              accentColor: memberAccent,
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: ViroSpacing.screenHorizontal,
            ),
            sliver: SliverToBoxAdapter(
              child: EventRsvpCard(
                event: next,
                clubName: club.name,
                clubColor: memberAccent,
                clubColorSecondary: accentSecondary,
                onPresent: () => onSetRsvp(next, RsvpStatus.yes),
                onAbsent: () => onSetRsvp(next, RsvpStatus.no),
              ),
            ),
          ),
        ];
      },
    ),
    ...feeAsync.when(
      loading: () => const <Widget>[],
      error: (_, _) => const <Widget>[],
      data: (data) {
        final season = data.season;
        final fee = data.fee;
        if (season == null || fee == null) return const <Widget>[];
        if (fee.status != MemberFeeStatus.aPayer &&
            fee.status != MemberFeeStatus.partiel) {
          return const <Widget>[];
        }
        final remaining = fee.remainingCents(season);
        if (remaining <= 0 && fee.pendingAidsCents <= 0) {
          return const <Widget>[];
        }
        return [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                ViroSpacing.screenHorizontal,
                ViroSpacing.lg,
                ViroSpacing.screenHorizontal,
                0,
              ),
              child: ClubFeeDueBanner(
                title: AppCopy.club.familyFeeBanner(childLabel),
                subtitle: AppCopy.club.remainingDue(
                  formatFeeAmountCents(remaining),
                ),
                onTap: () => context.push(AppRoutes.clubMyFeePath(clubId)),
              ),
            ),
          ),
        ];
      },
    ),
    ..._buildAnnouncementsSlivers(
      context,
      ref,
      announcementsAsync,
      clubId: clubId,
      accent: memberAccent,
    ),
    SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClubDetailSectionTitle(
            title: AppCopy.club.quickAccessSection,
            accentColor: memberAccent,
          ),
          FamilyQuickActionsGrid(
            accentColor: memberAccent,
            onPlanning: () => onTrackAction(
              action: ClubAnalytics.actionPlanning,
              zone: ClubAnalytics.zoneFamily,
              route: AppRoutes.clubPlanningPath(clubId),
              badgeOverride: 'parent',
            ),
            onFee: () => onTrackAction(
              action: ClubAnalytics.actionMyFee,
              zone: ClubAnalytics.zoneFamily,
              route: AppRoutes.clubMyFeePath(clubId),
              badgeOverride: 'parent',
            ),
            onInfos: () => onTrackAction(
              action: ClubAnalytics.actionAnnouncements,
              zone: ClubAnalytics.zoneFamily,
              route: AppRoutes.clubAnnouncementsPath(clubId),
              badgeOverride: 'parent',
            ),
          ),
          const SizedBox(height: ViroSpacing.xl),
        ],
      ),
    ),
  ];
}

List<Widget> _buildAnnouncementsSlivers(
  BuildContext context,
  WidgetRef ref,
  AsyncValue<List<ClubAnnouncement>> announcementsAsync, {
  required String clubId,
  required Color accent,
}) {
  return announcementsAsync.when(
    loading: () => const [],
    error: (_, _) => const [],
    data: (items) {
      if (items.isEmpty) return const [];
      final previews = items.take(3).toList();
      return [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: ViroSpacing.screenHorizontal,
            ),
            child: Row(
              children: [
                Expanded(
                  child: ClubDetailSectionTitle(
                    title: AppCopy.club.announcementsSection,
                    accentColor: accent,
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      context.push(AppRoutes.clubAnnouncementsPath(clubId)),
                  child: Text(AppCopy.common.seeAll),
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(
            horizontal: ViroSpacing.screenHorizontal,
          ),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) => Padding(
                padding: const EdgeInsets.only(bottom: ViroSpacing.sm),
                child: AnnouncementPreview(
                  announcement: previews[index],
                  accentColor: accent,
                ),
              ),
              childCount: previews.length,
            ),
          ),
        ),
      ];
    },
  );
}
