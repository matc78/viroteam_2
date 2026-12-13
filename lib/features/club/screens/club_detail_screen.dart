import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:viro_team_v2/config/project_config.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/config/viro_haptics.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/announcements/providers/announcement_providers.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_audience_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_attendance_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_detail_providers.dart';
import 'package:viro_team_v2/features/club/widgets/club_audience_switcher.dart';
import 'package:viro_team_v2/features/club/widgets/club_detail_family_slivers.dart';
import 'package:viro_team_v2/features/club/widgets/club_detail_member_slivers.dart';
import 'package:viro_team_v2/features/club/widgets/club_detail_next_event_todo_slivers.dart';
import 'package:viro_team_v2/features/club/widgets/club_family_header.dart';
import 'package:viro_team_v2/features/home/providers/home_teams_provider.dart';
import 'package:viro_team_v2/features/home/providers/member_events_provider.dart';
import 'package:viro_team_v2/features/planning/utils/planning_event_display.dart';
import 'package:viro_team_v2/features/planning/widgets/planning_event_detail_sheet.dart';
import 'package:viro_team_v2/features/teams/providers/team_providers.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/club_member.dart';
import 'package:viro_team_v2/models/club_team.dart';
import 'package:viro_team_v2/models/planning_notice.dart';
import 'package:viro_team_v2/services/analytics_identity.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/providers/session_provider.dart';
import 'package:viro_team_v2/services/attendance/attendance_stats.dart';
import 'package:viro_team_v2/utils/club_color.dart';
import 'package:viro_team_v2/utils/viro_snackbar.dart';
import 'package:viro_team_v2/widgets/common/club_accent_theme.dart';
import 'package:viro_team_v2/widgets/common/viro_empty_error_state.dart';
import 'package:viro_team_v2/widgets/common/viro_logo_loader.dart';
import 'package:viro_team_v2/widgets/common/viro_refresh_indicator.dart';
import 'package:viro_team_v2/widgets/common/viro_scaffold.dart';

/// Fiche club : aperçu vivant (en-tête, prochain événement, à faire,
/// raccourcis informatifs, gestion) ou vue famille quand un enfant est
/// sélectionné.
class ClubDetailScreen extends ConsumerStatefulWidget {
  const ClubDetailScreen({super.key, required this.clubId});

  final String clubId;

  @override
  ConsumerState<ClubDetailScreen> createState() => _ClubDetailScreenState();
}

class _ClubDetailScreenState extends ConsumerState<ClubDetailScreen> {
  /// Convocations masquées en optimiste après un RSVP, par
  /// [clubDetailHiddenPendingKey] (fiche ciblée + événement) : répondre pour
  /// un enfant ne masque pas l'événement dans la vue « Moi », et inversement.
  final _hiddenPendingKeys = <String>{};
  final _busyNoticeIds = <String>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncSession());
  }

  void _syncSession() {
    ref.read(sessionProvider.notifier).setActiveClub(widget.clubId);
  }

  /// Capture un CTA fiche club puis navigue vers [route].
  void _trackClubActionAndPush({
    required String action,
    required String zone,
    required String route,
    String? badgeOverride,
  }) {
    final member = ref.read(clubMemberProvider(widget.clubId)).value;
    final role =
        badgeOverride ??
        analyticsActiveRole(
          hasMemberDoc: member != null,
          badge: member?.primaryBadge,
        );
    ref
        .read(clubAnalyticsProvider)
        .trackActionTapped(action: action, role: role, zone: zone);
    context.push(route);
  }

  Future<void> _setRsvp(ClubEvent event, RsvpStatus status) async {
    final authUid = ref.read(authStateProvider).value?.uid;
    if (authUid == null) return;

    final target = ref.read(selectedClubAudienceProvider(widget.clubId));
    final eventService = ref.read(eventServiceProvider);
    final viaCallable = target?.isChild == true;
    // Pas de repli pendant le chargement de la cible : l'écran attend
    // (clubAudienceResolvingProvider). Sans cible, c'est sa propre fiche.
    final audienceId = target?.memberId ?? authUid;
    final hiddenKey = clubDetailHiddenPendingKey(audienceId, event.id);

    // Optimistic : l'événement quitte « à répondre » tout de suite, et y
    // revient si l'écriture échoue.
    setState(() => _hiddenPendingKeys.add(hiddenKey));

    try {
      await eventService.updateRsvp(
        clubId: event.clubId,
        eventId: event.id,
        uid: audienceId,
        status: status,
        viaCallable: viaCallable,
      );
    } catch (_) {
      if (mounted) {
        setState(() => _hiddenPendingKeys.remove(hiddenKey));
        ViroHaptics.error();
        ViroSnackBar.show(context, AppCopy.club.rsvpFailed);
      }
    }
  }

  /// Ouvre le détail d'un événement (même feuille que l'accueil).
  void _showEventDetail({
    required ClubEvent event,
    required Map<String, ClubTeam> teams,
  }) {
    PlanningEventDetailSheet.show(
      context: context,
      clubId: event.clubId,
      event: event,
      teamLabel: PlanningEventDisplay.teamLabel(event, teams),
      excludeCoachUids: PlanningEventDisplay.coachUidsToExclude(event, teams),
      onCanceled: () {},
      // Vue « Moi » de la fiche club (la vue enfant n'ouvre pas la feuille) :
      // même cible que la liste, le compte connecté.
      rsvpAudience: RsvpAudience.self,
      onRsvpUpdated: () => ref.invalidate(memberEventsProvider),
    );
  }

  /// Recharge la fiche club sans bloquer indéfiniment sur les StreamProviders.
  Future<void> _refreshClub() async {
    final clubId = widget.clubId;
    final selected = ref.read(selectedClubAudienceProvider(clubId));
    final isChildView = selected?.isChild == true;

    ref.invalidate(clubMemberProvider(clubId));
    ref.invalidate(memberEventsProvider);
    ref.invalidate(clubAnnouncementsProvider(clubId));
    ref.invalidate(myTeamsProvider(clubId));
    ref.invalidate(homeClubTeamsProvider);
    if (isChildView && selected != null) {
      ref.invalidate(
        clubEventsForMemberProvider((
          clubId: clubId,
          memberId: selected.memberId,
        )),
      );
      ref.invalidate(clubAudienceMemberProvider(clubId));
    }

    ref.invalidate(
      clubAttendanceProvider((
        clubId: clubId,
        period: AttendancePeriod.last30Days,
      )),
    );
    await Future.wait([
      ref.refresh(clubProvider(clubId).future),
      ref.refresh(clubAttendanceRateProvider(clubId).future),
    ]);

    final streamWaits = <Future<Object?>>[
      ref.read(clubMemberProvider(clubId).future),
      ref.read(memberEventsProvider.future),
      ref.read(clubAnnouncementsProvider(clubId).future),
    ];
    if (isChildView && selected != null) {
      streamWaits.add(
        ref.read(
          clubEventsForMemberProvider((
            clubId: clubId,
            memberId: selected.memberId,
          )).future,
        ),
      );
      streamWaits.add(ref.read(clubAudienceMemberProvider(clubId).future));
    }

    try {
      await Future.wait(streamWaits).timeout(const Duration(seconds: 8));
    } on TimeoutException {
      // L’indicateur se ferme quand même ; les streams peuvent rattraper ensuite.
    }
  }

  Future<void> _acknowledgePlanningNotice(PlanningNotice notice) async {
    setState(() => _busyNoticeIds.add(notice.id));
    try {
      await ref.read(planningNoticeServiceProvider).acknowledge(
            clubId: widget.clubId,
            noticeId: notice.id,
          );
      if (!mounted) return;
      ViroSnackBar.show(context, AppCopy.planning.federationNoticeAcked);
    } catch (_) {
      if (!mounted) return;
      ViroSnackBar.show(context, AppCopy.planning.federationNoticeActionFailed);
    } finally {
      if (mounted) {
        setState(() => _busyNoticeIds.remove(notice.id));
      }
    }
  }

  Future<void> _restorePlanningNotice(PlanningNotice notice) async {
    setState(() => _busyNoticeIds.add(notice.id));
    try {
      await ref.read(planningNoticeServiceProvider).restore(
            clubId: widget.clubId,
            eventId: notice.eventId,
            noticeId: notice.id,
          );
      if (!mounted) return;
      ViroSnackBar.show(context, AppCopy.planning.federationNoticeRestored);
    } catch (_) {
      if (!mounted) return;
      ViroSnackBar.show(context, AppCopy.planning.federationNoticeActionFailed);
    } finally {
      if (mounted) {
        setState(() => _busyNoticeIds.remove(notice.id));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final clubId = widget.clubId;
    final clubAsync = ref.watch(clubProvider(clubId));
    final memberAsync = ref.watch(clubMemberProvider(clubId));
    final selected = ref.watch(selectedClubAudienceProvider(clubId));
    // Cible Moi | enfant pas encore connue : on attend plutôt que d'afficher
    // (et de faire répondre) la vue du compte connecté.
    final audienceResolving = ref.watch(clubAudienceResolvingProvider(clubId));
    final isChildView = selected?.isChild == true;
    final familyChildAsync = isChildView
        ? ref.watch(clubAudienceMemberProvider(clubId))
        : const AsyncValue<ClubMember?>.data(null);
    final eventsAsync = isChildView && selected != null
        ? ref.watch(
            clubEventsForMemberProvider((
              clubId: clubId,
              memberId: selected.memberId,
            )),
          )
        : ref.watch(clubEventsProvider(clubId));
    final announcementsAsync = ref.watch(
      visibleClubAnnouncementsProvider(clubId),
    );
    final memberAccent = ref.watch(clubMemberAccentProvider(clubId));

    return ClubAccentTheme(
      accentColor: memberAccent,
      child: ViroScaffold(
        fallbackRoute: AppRoutes.home,
        appBar: ViroAppBar(
          fallbackRoute: AppRoutes.home,
          title: Text(clubAsync.value?.name ?? ProjectConfig.appName),
          onTitleTap: () => context.go(AppRoutes.home),
        ),
        body: clubAsync.when(
          loading: () => const Center(child: ViroLogoLoader()),
          error: (_, _) => ViroErrorState(
            onRetry: () => ref.invalidate(clubProvider(clubId)),
          ),
          data: (club) {
            if (club == null) {
              return Center(child: Text(AppCopy.common.clubNotFound));
            }
            if (audienceResolving) {
              return const Center(child: ViroLogoLoader());
            }

            final brandColors = resolveClubBrandColors(
              brandColorHex: club.brandColorHex,
              clubId: club.id,
            );
            final memberAccent = brandColors.memberZoneColor;
            final managementAccent = brandColors.managementZoneColor;

            return ViroRefreshIndicator(
              onRefresh: _refreshClub,
              child: CustomScrollView(
                physics: ViroRefreshIndicator.scrollPhysics,
                slivers: [
                  if (isChildView && selected != null) ...[
                    SliverToBoxAdapter(
                      child: ClubFamilyHeader(
                        club: club,
                        familyChild: familyChildAsync.value,
                        accent: memberAccent,
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: ClubAudienceSwitcher(clubId: clubId),
                    ),
                    SliverToBoxAdapter(
                      child: ClubFamilyContextBanner(
                        childLabel: selected.label,
                        accent: memberAccent,
                      ),
                    ),
                    ...buildClubDetailFamilySlivers(
                      context,
                      ref,
                      club: club,
                      memberAccent: memberAccent,
                      managementAccent: managementAccent,
                      accentSecondary: brandColors.secondary,
                      childMemberId: selected.memberId,
                      childLabel: selected.label,
                      eventsAsync: eventsAsync,
                      announcementsAsync: announcementsAsync,
                      onSetRsvp: _setRsvp,
                      onTrackAction: _trackClubActionAndPush,
                    ),
                  ] else
                    ...buildClubDetailMemberSlivers(
                      context,
                      ref,
                      club: club,
                      member: memberAsync.value,
                      eventsAsync: eventsAsync,
                      announcementsAsync: announcementsAsync,
                      memberAccent: memberAccent,
                      managementAccent: managementAccent,
                      accentSecondary: brandColors.secondary,
                      hiddenPendingKeys: _hiddenPendingKeys,
                      busyNoticeIds: _busyNoticeIds,
                      onSetRsvp: _setRsvp,
                      onShowEventDetail: _showEventDetail,
                      onTrackAction: _trackClubActionAndPush,
                      onAcknowledgeNotice: _acknowledgePlanningNotice,
                      onRestoreNotice: _restorePlanningNotice,
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
