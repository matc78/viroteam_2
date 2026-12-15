import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_club_showcase.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/utils/locker_trophy_display.dart';
import 'package:viro_team_v2/features/club/widgets/locker_avatar.dart';
import 'package:viro_team_v2/widgets/common/viro_pressable.dart';

/// Ligne d'un trophée du vestiaire : grosse icône teintée, titre, ce qu'il
/// mesure, puis le détenteur et sa valeur (« Hugo · 12 matchs ») sous le
/// titre, avatar du détenteur à droite. Ma ligne (ou celle de l'enfant
/// suivi) a le détenteur en accent. Un tap ouvre le classement complet ;
/// un seul libellé accessible pour toute la ligne.
class LockerTrophyListTile extends StatelessWidget {
  const LockerTrophyListTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.holderName,
    required this.valueLabel,
    required this.icon,
    required this.toneColor,
    required this.onTap,
    this.holderPhotoUrl,
    this.holderIsMe = false,
  });

  final String title;
  final String subtitle;
  final String holderName;

  /// Valeur du détenteur avec son unité (« 12 matchs »).
  final String valueLabel;
  final IconData icon;

  /// Couleur d'identité du trophée (`LockerTrophyDisplay.tone`).
  final Color toneColor;
  final VoidCallback onTap;
  final String? holderPhotoUrl;
  final bool holderIsMe;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final copy = AppCopy.clubLocker;

    return ViroPressable(
      onTap: onTap,
      floating: false,
      borderRadius: BorderRadius.circular(ViroClubShowcase.trophyIconRadius),
      label: copy.trophySemantics(title, subtitle, holderName, valueLabel),
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: ViroSpacing.sm + 4),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: palette.border)),
          ),
          child: Row(
            children: [
              Container(
                width: ViroClubShowcase.trophyIconTile,
                height: ViroClubShowcase.trophyIconTile,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: LockerTrophyDisplay.softBackground(toneColor, palette),
                  borderRadius: BorderRadius.circular(
                    ViroClubShowcase.trophyIconRadius,
                  ),
                ),
                child: ViroIcon(
                  icon,
                  size: ViroClubShowcase.trophyIconSize,
                  color: LockerTrophyDisplay.softForeground(toneColor, palette),
                ),
              ),
              const SizedBox(width: ViroSpacing.sm + 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.titleSmall?.copyWith(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.bodySmall?.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: ViroSpacing.xs),
                    Text(
                      copy.holderLine(holderName, valueLabel),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.bodySmall?.copyWith(
                        color: holderIsMe
                            ? palette.readableAccent(palette.accent)
                            : palette.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: ViroSpacing.sm + 4),
              LockerAvatar(
                name: holderName,
                photoUrl: holderPhotoUrl,
                isMe: holderIsMe,
                size: ViroClubShowcase.trophyAvatar,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
