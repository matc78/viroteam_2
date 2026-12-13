import 'package:flutter/material.dart';

import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/widgets/common/open_address_sheet.dart';
import 'package:viro_team_v2/widgets/common/viro_card.dart';
import 'package:viro_team_v2/widgets/common/viro_pressable.dart';

/// En-tête dédié match extérieur : titre, puis RDV et match séparés.
class PlanningAwayMatchHeader extends StatelessWidget {
  const PlanningAwayMatchHeader({
    super.key,
    required this.typeIcon,
    required this.headline,
    required this.subtitle,
    required this.dateStr,
    required this.rdvStr,
    required this.meetingLocation,
    required this.matchTimeStr,
    required this.matchAddress,
    required this.matchAddressClickable,
    required this.accent,
    required this.rsvpRow,
  });

  final IconData typeIcon;
  final String headline;
  final String? subtitle;
  final String dateStr;
  final String rdvStr;
  final String? meetingLocation;
  final String matchTimeStr;
  final String? matchAddress;

  /// `false` pour un rappel « lieu à renseigner » (pas une adresse Maps).
  final bool matchAddressClickable;
  final Color accent;
  final Widget rsvpRow;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final palette = context.viroPalette;
    final trimmedMeeting = meetingLocation?.trim();
    final trimmedAddress = matchAddress?.trim();
    final hasMeetingPlace = trimmedMeeting != null && trimmedMeeting.isNotEmpty;
    final hasMatchAddress = trimmedAddress != null && trimmedAddress.isNotEmpty;
    final hasRdv = rdvStr.isNotEmpty || hasMeetingPlace;
    final hasMatch = matchTimeStr.isNotEmpty || hasMatchAddress;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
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
                      subtitle != null ? '$headline · $subtitle' : headline,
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
          AppCopy.planning.awayWithDate(dateStr),
          style: theme.bodySmall?.copyWith(
            color: palette.textSecondary,
            height: 1.3,
          ),
        ),
        if (hasRdv || hasMatch) ...[
          const SizedBox(height: ViroSpacing.sm),
          ViroCard(
            elevated: false,
            accentColor: accent,
            padding: const EdgeInsets.symmetric(
              horizontal: ViroSpacing.sm + 4,
              vertical: ViroSpacing.sm,
            ),
            margin: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (hasRdv)
                  _AwayScheduleBlock(
                    label: AppCopy.planning.labelRdv,
                    timeStr: rdvStr,
                    place: trimmedMeeting,
                    accent: accent,
                    placeIcon: ViroIcons.users,
                  ),
                if (hasRdv && hasMatch) ...[
                  const SizedBox(height: ViroSpacing.sm),
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: palette.accentSoft.withValues(alpha: 0.55),
                  ),
                  const SizedBox(height: ViroSpacing.sm),
                ],
                if (hasMatch)
                  _AwayScheduleBlock(
                    label: AppCopy.planning.labelMatch,
                    timeStr: matchTimeStr,
                    place: trimmedAddress,
                    accent: accent,
                    placeIcon: matchAddressClickable
                        ? ViroIcons.place
                        : ViroIcons.info,
                    placeClickable: matchAddressClickable && hasMatchAddress,
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Bloc heure + lieu (RDV ou match) dans le détail extérieur.
class _AwayScheduleBlock extends StatelessWidget {
  const _AwayScheduleBlock({
    required this.label,
    required this.timeStr,
    required this.place,
    required this.accent,
    required this.placeIcon,
    this.placeClickable = false,
  });

  final String label;
  final String timeStr;
  final String? place;
  final Color accent;
  final IconData placeIcon;
  final bool placeClickable;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final palette = context.viroPalette;
    final trimmedPlace = place?.trim();
    final hasPlace = trimmedPlace != null && trimmedPlace.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: theme.labelSmall?.copyWith(
                color: palette.textMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (timeStr.isNotEmpty) ...[
              const SizedBox(width: ViroSpacing.sm),
              Text(
                timeStr,
                style: theme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: palette.brandText,
                  height: 1.1,
                ),
              ),
            ],
          ],
        ),
        if (hasPlace) ...[
          const SizedBox(height: 2),
          if (placeClickable)
            _AwayAddressButton(address: trimmedPlace, accent: accent)
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: ViroIcon(
                    placeIcon,
                    size: 14,
                    color: palette.textMuted,
                  ),
                ),
                const SizedBox(width: ViroSpacing.xs),
                Expanded(
                  child: Text(
                    trimmedPlace,
                    style: theme.bodySmall?.copyWith(
                      color: palette.textSecondary,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ],
    );
  }
}

/// Adresse match extérieur — ouverture Maps / Waze / Plans.
class _AwayAddressButton extends StatelessWidget {
  const _AwayAddressButton({required this.address, required this.accent});

  final String address;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;

    return ViroPressable(
      floating: false,
      minSize: 0,
      borderRadius: BorderRadius.circular(ViroSpacing.buttonRadius),
      onTap: () => showOpenAddressSheet(context, address: address),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: ViroIcon(ViroIcons.place, size: 14, color: accent),
            ),
            const SizedBox(width: ViroSpacing.xs),
            Expanded(
              child: Text(
                address,
                style: theme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: accent,
                  height: 1.3,
                  decoration: TextDecoration.underline,
                  decorationColor: accent.withValues(alpha: 0.4),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 1, left: ViroSpacing.xs),
              child: ViroIcon(ViroIcons.chevronRight, size: 14, color: accent),
            ),
          ],
        ),
      ),
    );
  }
}
