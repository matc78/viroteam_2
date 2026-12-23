import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/features/club/providers/club_audience_providers.dart';
import 'package:viro_team_v2/features/home/providers/event_seen_provider.dart';
import 'package:viro_team_v2/features/home/widgets/event_seen_visibility_tracker.dart';
import 'package:viro_team_v2/features/planning/utils/planning_event_display.dart';
import 'package:viro_team_v2/features/planning/widgets/planning_event_tile.dart';
import 'package:viro_team_v2/features/planning/widgets/planning_focused_event_highlight.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/club_team.dart';
import 'package:viro_team_v2/features/guide/providers/club_guide_anchors.dart';
import 'package:viro_team_v2/widgets/guide/viro_guide_target.dart';

/// Tuile d'un événement du planning du club, habillée : RSVP de la cible
/// sélectionnée (soi ou enfant), suivi « vu » pour les parents et mise en
/// avant de l'événement focus (tap sur une notification).
class ClubPlanningEventTile extends ConsumerWidget {
  const ClubPlanningEventTile({
    super.key,
    required this.clubId,
    required this.event,
    required this.teamsById,
    required this.onOpenSheet,
    required this.onRsvp,
    this.clubColor,
    this.clubColorSecondary,
    this.focusEventId,
  });

  final String clubId;
  final ClubEvent event;
  final Map<String, ClubTeam> teamsById;

  final Color? clubColor;
  final Color? clubColorSecondary;

  /// Event mis en avant ; oublié dès que l'utilisateur change de jour.
  final String? focusEventId;

  /// Ouverture de la fiche détaillée de l'événement.
  final void Function(ClubEvent event) onOpenSheet;

  /// Mise à jour du RSVP de la cible sélectionnée sur [event].
  final Future<void> Function(ClubEvent event, RsvpStatus status) onRsvp;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.viroPalette;
    final rsvpTarget = ref.watch(rsvpTargetProvider(clubId)).asData?.value;
    // Exemple du guide : la tuile entière ouvre la fiche, sans réponse à côté.
    final canRsvp =
        !event.isGuideExample &&
        rsvpTarget != null &&
        PlanningEventDisplay.canRsvpOnEvent(
          event,
          rsvpTarget.memberId,
          teamsById,
        );
    final tile = PlanningEventTile(
      event: event,
      teamLabel: PlanningEventDisplay.teamLabel(event, teamsById),
      teamRsvpCounts: PlanningEventDisplay.rsvpCountsIncludingCoaches(
        event,
        teamsById,
      ),
      clubColor: clubColor,
      clubColorSecondary: clubColorSecondary,
      onTap: () => onOpenSheet(event),
      rsvpStatus: canRsvp ? event.rsvpStatusForUser(rsvpTarget.memberId) : null,
      onRsvpSelected: canRsvp ? (next) => onRsvp(event, next) : null,
    );
    // Parent : la vue du planning de l'enfant vaut « vu » (pas de home enfant).
    final trackedTile =
        canRsvp &&
            rsvpTarget.viaCallable &&
            event.awaitsSeenBy(rsvpTarget.memberId)
        ? EventSeenVisibilityTracker(
            trackingKey: '${event.clubId}/${event.id}/${rsvpTarget.memberId}',
            onSeen: () => ref
                .read(eventSeenControllerProvider)
                .markSeen(
                  clubId: event.clubId,
                  eventId: event.id,
                  audienceId: rsvpTarget.memberId,
                  viaCallable: true,
                ),
            child: tile,
          )
        : tile;
    final shown = event.id != focusEventId
        ? trackedTile
        : PlanningFocusedEventHighlight(
            color: clubColor ?? palette.accent,
            child: trackedTile,
          );
    // Guide de lancement : l'exemple est montré dans le planning avant de
    // l'annuler.
    if (!event.isGuideExample) return shown;
    return ViroGuideTarget(
      anchorId: ClubGuideAnchors.planningExampleEvent,
      child: shown,
    );
  }
}
