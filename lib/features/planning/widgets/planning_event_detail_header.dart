import 'package:flutter/material.dart';

import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';

/// En-tête standard du détail d'événement : heure de début (suivie de l'heure
/// de fin, ou du RDV pour un match), titre avec pastille RSVP, date et lieu
/// (ou rappel « lieu à renseigner »).
class PlanningEventDetailHeader extends StatelessWidget {
  const PlanningEventDetailHeader({
    super.key,
    required this.typeIcon,
    required this.headline,
    required this.subtitle,
    required this.dateStr,
    required this.startStr,
    required this.endStr,
    required this.rdvStr,
    required this.isMatch,
    required this.location,
    required this.venueNotice,
    required this.accent,
    required this.rsvpRow,
  });

  final IconData typeIcon;
  final String headline;
  final String? subtitle;
  final String dateStr;
  final String startStr;
  final String endStr;
  final String rdvStr;

  /// Vrai pour un match : le RDV remplace l'heure de fin.
  final bool isMatch;
  final String? location;

  /// Rappel fédération « lieu à renseigner », affiché faute d'adresse.
  final String? venueNotice;
  final Color accent;
  final Widget rsvpRow;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final palette = context.viroPalette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (startStr.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(right: ViroSpacing.sm),
            child: Column(
              children: [
                Text(
                  startStr,
                  style: theme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: palette.brandText,
                    height: 1.1,
                  ),
                ),
                if (isMatch && rdvStr.isNotEmpty)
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        ViroIcon(typeIcon, size: 18, color: accent),
                        const SizedBox(width: ViroSpacing.xs),
                        Expanded(
                          child: Text(
                            subtitle != null
                                ? '$headline · $subtitle'
                                : headline,
                            style: theme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: palette.brandText,
                              height: 1.2,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: ViroSpacing.sm),
                  rsvpRow,
                ],
              ),
              const SizedBox(height: 2),
              Text(
                dateStr,
                style: theme.bodySmall?.copyWith(
                  color: palette.textSecondary,
                  height: 1.3,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (location != null || venueNotice != null) ...[
                const SizedBox(height: 2),
                Text.rich(
                  TextSpan(
                    style: theme.bodySmall?.copyWith(
                      color: palette.textSecondary,
                      height: 1.3,
                    ),
                    children: [
                      WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: Padding(
                          padding: const EdgeInsets.only(right: 2),
                          child: ViroIcon(
                            location != null ? ViroIcons.place : ViroIcons.info,
                            size: 13,
                            color: palette.textMuted,
                          ),
                        ),
                      ),
                      TextSpan(text: location ?? venueNotice!),
                    ],
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
