import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';

import 'package:viro_team_v2/config/viro_colors.dart';
import 'package:viro_team_v2/config/viro_haptics.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/providers/club_audience_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_access_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_detail_providers.dart';
import 'package:viro_team_v2/features/planning/utils/planning_event_display.dart';
import 'package:viro_team_v2/features/planning/widgets/planning_event_away_match_header.dart';
import 'package:viro_team_v2/features/planning/widgets/planning_convocation_sheet.dart';
import 'package:viro_team_v2/features/planning/widgets/planning_edit_event_sheet.dart';
import 'package:viro_team_v2/features/planning/widgets/planning_event_detail_header.dart';
import 'package:viro_team_v2/features/planning/widgets/planning_event_detail_lifecycle.dart';
import 'package:viro_team_v2/features/planning/widgets/planning_event_detail_members_section.dart';
import 'package:viro_team_v2/features/planning/widgets/planning_event_detail_permissions.dart';
import 'package:viro_team_v2/features/planning/widgets/planning_event_detail_staff_actions_section.dart';
import 'package:viro_team_v2/features/planning/widgets/planning_rsvp_badge.dart';
import 'package:viro_team_v2/features/teams/providers/team_providers.dart';
import 'package:viro_team_v2/models/club_access.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/club_team.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/utils/date_format_fr.dart';
import 'package:viro_team_v2/utils/viro_snackbar.dart';
import 'package:viro_team_v2/widgets/common/club_accent_theme.dart';
import 'package:viro_team_v2/widgets/common/viro_status_toast.dart';
import 'package:viro_team_v2/services/federation/federation_provider.dart';
import 'package:viro_team_v2/features/guide/providers/club_guide_anchors.dart';
import 'package:viro_team_v2/widgets/guide/viro_guide_target.dart';

/// Feuille de détail d'un événement du planning : en-tête (standard ou match
/// extérieur), actions staff, réponses des convoqués et RSVP de la cible.
class PlanningEventDetailSheet extends ConsumerStatefulWidget {
  const PlanningEventDetailSheet({
    super.key,
    required this.clubId,
    required this.event,
    required this.scrollController,
    this.teamLabel,
    this.excludeCoachUids = const {},
    required this.onCanceled,
    required this.rsvpAudience,
    this.onRsvpUpdated,
  });

  final String clubId;
  final ClubEvent event;
  final ScrollController scrollController;
  final String? teamLabel;
  final Set<String> excludeCoachUids;
  final VoidCallback onCanceled;

  /// Notifie l'écran parent après un RSVP (invalidation des listes).
  final VoidCallback? onRsvpUpdated;

  /// Pour qui la feuille répond, fixé par l'appelant selon la liste d'où
  /// vient l'événement : [RsvpAudience.self] depuis l'accueil / le planning
  /// perso (événements de l'uid connecté), [RsvpAudience.selectedAudience]
  /// depuis le planning du club (cible Moi | enfant sélectionnée).
  final RsvpAudience rsvpAudience;

  /// Ouvre la feuille de détail de [event] ; [rsvpAudience] : voir le champ.
  static Future<void> show({
    required BuildContext context,
    required String clubId,
    required ClubEvent event,
    String? teamLabel,
    Set<String> excludeCoachUids = const {},
    required VoidCallback onCanceled,
    required RsvpAudience rsvpAudience,
    VoidCallback? onRsvpUpdated,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => Consumer(
        builder: (context, sheetRef, _) {
          // Watch (pas read) : l'accent se met à jour si le club charge après
          // l'ouverture (cold start) — évite de figer un fallback rouge.
          final accent = sheetRef.watch(clubMemberAccentProvider(clubId));
          return ClubAccentTheme(
            accentColor: accent,
            child: DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.65,
              minChildSize: 0.4,
              maxChildSize: 0.9,
              builder: (_, scrollController) => PlanningEventDetailSheet(
                clubId: clubId,
                event: event,
                scrollController: scrollController,
                teamLabel: teamLabel,
                excludeCoachUids: excludeCoachUids,
                onCanceled: onCanceled,
                rsvpAudience: rsvpAudience,
                onRsvpUpdated: onRsvpUpdated,
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  ConsumerState<PlanningEventDetailSheet> createState() =>
      _PlanningEventDetailSheetState();
}

class _PlanningEventDetailSheetState
    extends ConsumerState<PlanningEventDetailSheet> {
  bool _sendingPush = false;
  late ClubEvent _event;

  @override
  void initState() {
    super.initState();
    _event = widget.event;
  }

  IconData get _typeIcon => switch (_event.type) {
    EventTypes.training => ViroIcons.whistle,
    EventTypes.match => ViroIcons.ball,
    EventTypes.tournament => ViroIcons.trophy,
    EventTypes.meeting => ViroIcons.groups,
    _ => ViroIcons.calendar,
  };

  /// Droits du compte connecté (fiche + réglages coach du club).
  ClubAccess get _access => ref.watch(clubAccessProvider(widget.clubId));

  /// Modifier / annuler l'événement : droit planning, ou coach de **toutes**
  /// ses équipes avec le réglage `canCreateEvents` (jamais « tout le club »).
  bool get _canManageEvent => planningCanManageEvent(_event, _access);

  /// Coach / admin : infos d'un événement non annulé modifiables.
  bool get _canEditEvent => planningCanEditEvent(_event, _access);

  /// Ouvre [location] (écran d'entraînement) en fermant la feuille.
  void _openTrainingScreen(String location) {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.push(location);
  }

  /// Met à jour le RSVP d'un convoqué via callable staff.
  Future<void> _setMemberRsvp({
    required String audienceId,
    required RsvpStatus status,
  }) async {
    final eventService = ref.read(eventServiceProvider);
    try {
      await eventService.updateRsvp(
        clubId: widget.clubId,
        eventId: _event.id,
        uid: audienceId,
        status: status,
        event: _event,
        viaCallable: true,
      );
      if (!mounted) return;
      final fresh = await eventService.getEvent(
        clubId: widget.clubId,
        eventId: _event.id,
      );
      if (!mounted) return;
      if (fresh != null) setState(() => _event = fresh);
      widget.onRsvpUpdated?.call();
      ViroSnackBar.show(context, AppCopy.planning.staffRsvpUpdated);
    } catch (_) {
      if (!mounted) return;
      ViroHaptics.error();
      ViroSnackBar.show(context, AppCopy.planning.staffRsvpUpdateFailed);
    }
  }

  Future<void> _openConvocations() async {
    final saved = await PlanningConvocationSheet.show(
      context: context,
      clubId: widget.clubId,
      event: _event,
    );
    if (!saved || !mounted) return;
    final fresh = await ref
        .read(eventServiceProvider)
        .getEvent(clubId: widget.clubId, eventId: _event.id);
    if (!mounted) return;
    if (fresh != null) setState(() => _event = fresh);
    widget.onRsvpUpdated?.call();
  }

  Future<void> _openEditEvent() async {
    final saved = await PlanningEditEventSheet.show(
      context: context,
      clubId: widget.clubId,
      event: _event,
    );
    if (!saved || !mounted) return;
    final fresh = await ref
        .read(eventServiceProvider)
        .getEvent(clubId: widget.clubId, eventId: _event.id);
    if (!mounted) return;
    if (fresh != null) setState(() => _event = fresh);
    widget.onRsvpUpdated?.call();
  }

  /// Cible RSVP de la feuille selon [PlanningEventDetailSheet.rsvpAudience],
  /// suivie dans `build()` (`null` tant qu'elle n'est pas connue).
  RsvpTarget? _watchRsvpTarget() => switch (widget.rsvpAudience) {
    RsvpAudience.self => ref.watch(selfRsvpTargetProvider(widget.clubId)),
    RsvpAudience.selectedAudience =>
      ref.watch(rsvpTargetProvider(widget.clubId)).asData?.value,
  };

  /// Cible RSVP de la feuille, lue au moment d'écrire la réponse.
  Future<RsvpTarget?> _readRsvpTarget() async => switch (widget.rsvpAudience) {
    RsvpAudience.self => ref.read(selfRsvpTargetProvider(widget.clubId)),
    RsvpAudience.selectedAudience => await ref.read(
      rsvpTargetProvider(widget.clubId).future,
    ),
  };

  /// Met à jour le RSVP de la cible de la feuille (soi ou enfant), puis
  /// rafraîchit le détail.
  Future<void> _setRsvp(RsvpStatus status) async {
    final rsvpTarget = await _readRsvpTarget();
    if (rsvpTarget == null) return;

    final eventService = ref.read(eventServiceProvider);
    try {
      await eventService.updateRsvp(
        clubId: widget.clubId,
        eventId: _event.id,
        uid: rsvpTarget.memberId,
        status: status,
        event: _event,
        viaCallable: rsvpTarget.viaCallable,
      );
      final fresh = await eventService.getEvent(
        clubId: widget.clubId,
        eventId: _event.id,
      );
      if (!mounted) return;
      if (fresh != null) setState(() => _event = fresh);
      widget.onRsvpUpdated?.call();
    } catch (_) {
      widget.onRsvpUpdated?.call();
      if (mounted) {
        ViroHaptics.error();
        ViroSnackBar.show(context, AppCopy.planning.rsvpFailed);
      }
    }
  }

  /// Envoie une notification push ponctuelle à l'audience de l'événement.
  Future<void> _sendEventPush() async {
    if (_sendingPush) return;
    setState(() => _sendingPush = true);
    try {
      await ref
          .read(pushNotificationServiceProvider)
          .sendEventPush(clubId: widget.clubId, eventId: _event.id);
      if (!mounted) return;
      ViroStatusToast.show(
        context,
        message: AppCopy.planning.notifSent,
        success: true,
      );
    } catch (error) {
      if (!mounted) return;
      final message = error.toString().contains('resource-exhausted')
          ? AppCopy.planning.notifRateLimited
          : AppCopy.planning.notifSendFailed;
      ViroStatusToast.show(context, message: message, success: false);
    } finally {
      if (mounted) setState(() => _sendingPush = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final event = _event;
    final accent = Theme.of(context).colorScheme.primary;
    final headline = PlanningEventDisplay.headline(event);
    final subtitle = PlanningEventDisplay.subtitle(event, widget.teamLabel);
    final location = PlanningEventDisplay.locationLine(event);
    final showVenueNotice =
        PlanningEventDisplay.needsVenueNotice(event) && _canEditEvent;
    final venueNoticeProvider = showVenueNotice
        ? FederationProvider.fromId(event.source)
        : null;
    final venueNotice = venueNoticeProvider == null
        ? null
        : AppCopy.standings.venueToFill(venueNoticeProvider);
    final isAwayMatch =
        event.type == EventTypes.match && event.matchVenue == MatchVenues.away;
    final startStr = formatEventTime(event.startTime);
    final endStr = formatEventTime(event.endTime);
    final rdvStr = formatEventTime(event.meetingTime);
    final meetingLocation = event.meetingLocation?.trim();
    final dateStr = formatEventDate(event.date);
    final teamsById = <String, ClubTeam>{
      for (final team
          in ref.watch(clubTeamsProvider(widget.clubId)).value ?? [])
        team.id: team,
    };
    final counts = PlanningEventDisplay.rsvpCountsIncludingCoaches(
      event,
      teamsById,
    );
    final rsvpTarget = _watchRsvpTarget();
    final canRsvp =
        !event.canceled &&
        rsvpTarget != null &&
        PlanningEventDisplay.canRsvpOnEvent(
          event,
          rsvpTarget.memberId,
          teamsById,
        );
    final rsvpStatus = canRsvp
        ? event.rsvpStatusForUser(rsvpTarget.memberId)
        : null;
    final rsvpRow = canRsvp
        ? PlanningRsvpCountChoiceRow(
            counts: counts,
            status: rsvpStatus ?? RsvpStatus.none,
            onSelected: _setRsvp,
          )
        : PlanningRsvpSummaryRow(counts: counts);

    return Column(
      children: [
        Expanded(
          // Pas de liste paresseuse : Annuler et Supprimer doivent exister même
          // sous un gros effectif (cibles du guide de lancement).
          child: SingleChildScrollView(
            controller: widget.scrollController,
            padding: const EdgeInsets.fromLTRB(
              ViroSpacing.lg,
              ViroSpacing.md,
              ViroSpacing.lg,
              ViroSpacing.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isAwayMatch)
                  PlanningAwayMatchHeader(
                    typeIcon: _typeIcon,
                    headline: headline,
                    subtitle: subtitle,
                    dateStr: dateStr,
                    rdvStr: rdvStr,
                    meetingLocation: meetingLocation,
                    matchTimeStr: startStr,
                    matchAddress: location ?? venueNotice,
                    matchAddressClickable: location != null,
                    accent: accent,
                    rsvpRow: rsvpRow,
                  )
                else
                  ViroGuideTarget(
                    anchorId: ClubGuideAnchors.eventInfo,
                    enabled: event.isGuideExample,
                    child: PlanningEventDetailHeader(
                      typeIcon: _typeIcon,
                      headline: headline,
                      subtitle: subtitle,
                      dateStr: dateStr,
                      startStr: startStr,
                      endStr: endStr,
                      rdvStr: rdvStr,
                      isMatch: event.type == EventTypes.match,
                      location: location,
                      venueNotice: venueNotice,
                      accent: accent,
                      rsvpRow: rsvpRow,
                    ),
                  ),
                // Exemple du guide : ni modification, ni convocation, ni push.
                if (!event.isGuideExample)
                  PlanningEventDetailStaffActionsSection(
                    clubId: widget.clubId,
                    event: event,
                    sendingPush: _sendingPush,
                    rsvpMemberId: rsvpTarget?.memberId,
                    onEditEvent: _openEditEvent,
                    onConvocations: _openConvocations,
                    onSendPush: _sendEventPush,
                    onOpenTraining: _openTrainingScreen,
                  ),
                const SizedBox(height: ViroSpacing.md),
                PlanningEventDetailMembersSection(
                  clubId: widget.clubId,
                  event: event,
                  excludeCoachUids: widget.excludeCoachUids,
                  canEditMemberRsvp: planningCanEditMemberRsvp(event, _access),
                  onRsvpSelected: (memberId, status) =>
                      _setMemberRsvp(audienceId: memberId, status: status),
                ),
                if (_canManageEvent) ...[
                  const SizedBox(height: ViroSpacing.md),
                  // Déjà annulé (exemple du guide) : il ne reste qu'à supprimer.
                  if (!event.canceled)
                    ViroGuideTarget(
                      anchorId: ClubGuideAnchors.eventCancel,
                      enabled: event.isGuideExample,
                      child: FilledButton(
                        onPressed: () => cancelPlanningEvent(
                          context: context,
                          ref: ref,
                          clubId: widget.clubId,
                          event: event,
                          onCanceled: widget.onCanceled,
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: ViroColors.error,
                          foregroundColor: ViroColors.white,
                          minimumSize: const Size.fromHeight(
                            ViroSpacing.buttonHeightMedium,
                          ),
                        ),
                        child: Text(AppCopy.planning.cancelEventAction),
                      ),
                    ),
                  if (!_event.isFederationSynced) ...[
                    const SizedBox(height: ViroSpacing.sm),
                    ViroGuideTarget(
                      anchorId: ClubGuideAnchors.eventDelete,
                      enabled: event.isGuideExample,
                      child: OutlinedButton(
                        onPressed: () => deletePlanningEvent(
                          context: context,
                          ref: ref,
                          clubId: widget.clubId,
                          event: event,
                          onCanceled: widget.onCanceled,
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: ViroColors.error,
                          side: const BorderSide(color: ViroColors.error),
                          minimumSize: const Size.fromHeight(
                            ViroSpacing.buttonHeightMedium,
                          ),
                        ),
                        child: Text(AppCopy.planning.deleteEventAction),
                      ),
                    ),
                  ],
                ],
                SizedBox(height: MediaQuery.paddingOf(context).bottom),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
