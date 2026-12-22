import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/features/planning/utils/planning_event_display.dart';
import 'package:viro_team_v2/features/planning/widgets/planning_rsvp_badge.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/utils/date_format_fr.dart';
import 'package:viro_team_v2/widgets/common/viro_card.dart';
import 'package:viro_team_v2/widgets/common/viro_status_badge.dart';
import 'package:viro_team_v2/copy/app_copy.dart';

class PlanningEventTile extends StatelessWidget {
  const PlanningEventTile({
    super.key,
    required this.event,
    this.teamLabel,
    this.excludeCoachUids = const {},
    this.teamRsvpCounts,
    this.clubColor,
    this.clubColorSecondary,
    this.onTap,
    this.rsvpStatus,
    this.onRsvpSelected,
  });

  final ClubEvent event;
  final String? teamLabel;
  final Set<String> excludeCoachUids;

  /// Compteurs précalculés (joueurs + coachs) ; sinon dérivés de [excludeCoachUids].
  final ({int yes, int no, int none})? teamRsvpCounts;
  final Color? clubColor;
  final Color? clubColorSecondary;
  final VoidCallback? onTap;

  /// Statut RSVP de l'utilisateur courant (null = résumé non interactif).
  final RsvpStatus? rsvpStatus;

  /// Callback de sélection RSVP ; si non null, affiche les pastilles cliquables.
  final ValueChanged<RsvpStatus>? onRsvpSelected;

  IconData get _typeIcon => switch (event.type) {
        EventTypes.training => ViroIcons.whistle,
        EventTypes.match => ViroIcons.ball,
        EventTypes.tournament => ViroIcons.trophy,
        EventTypes.meeting => ViroIcons.groups,
        _ => ViroIcons.calendar,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final counts =
        teamRsvpCounts ?? event.rsvpCountsExcluding(excludeCoachUids);
    final startStr = formatEventTime(event.startTime);
    final endStr = formatEventTime(event.endTime);
    final rdvStr = formatEventTime(event.meetingTime);
    final headline = PlanningEventDisplay.headline(event);
    final subtitle = PlanningEventDisplay.subtitle(event, teamLabel);
    final location = PlanningEventDisplay.locationLine(event);

    final palette = context.viroPalette;
    final accent = palette.readableAccent(clubColor ?? palette.accent);

    return ViroCard(
      onTap: onTap,
      accentColor: clubColor,
      accentColorSecondary: clubColorSecondary,
      semanticLabel: [
        headline,
        if (startStr.isNotEmpty) startStr,
        if (subtitle != null && subtitle.isNotEmpty) subtitle,
      ].join(', '),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (startStr.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(right: ViroSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        startStr,
                        style: theme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: accent,
                          height: 1.1,
                        ),
                      ),
                      if (event.type == EventTypes.match && rdvStr.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            AppCopy.planning.rdvPrefix(rdvStr),
                            style: theme.labelSmall?.copyWith(
                              color: palette.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        )
                      else if (endStr.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            endStr,
                            style: theme.labelSmall?.copyWith(
                              color: palette.textMuted,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ViroIcon(
                          _typeIcon,
                          size: 18,
                          color: accent,
                        ),
                        const SizedBox(width: ViroSpacing.xs),
                        Expanded(
                          child: Text(
                            headline,
                            style: theme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: accent,
                            ),
                          ),
                        ),
                        // Seul l'exemple du guide reste au planning annulé.
                        if (event.canceled)
                          ViroStatusBadge(
                            label: AppCopy.planning.canceledBadge,
                            tone: ViroStatusTone.danger,
                            compact: true,
                          ),
                      ],
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: theme.bodyMedium?.copyWith(
                          color: palette.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    if (location != null) ...[
                      const SizedBox(height: ViroSpacing.xs),
                      Text(
                        location,
                        style: theme.bodySmall?.copyWith(
                          color: palette.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (!event.canceled) ...[
            const SizedBox(height: ViroSpacing.sm),
            Center(
              child: onRsvpSelected != null
                  ? PlanningRsvpCountChoiceRow(
                      counts: counts,
                      status: rsvpStatus ?? RsvpStatus.none,
                      onSelected: onRsvpSelected!,
                    )
                  : PlanningRsvpSummaryRow(counts: counts),
            ),
          ],
        ],
      ),
    );
  }
}
