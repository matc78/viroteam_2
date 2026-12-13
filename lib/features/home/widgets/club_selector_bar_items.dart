import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_motion.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/widgets/club_context_avatar.dart';
import 'package:viro_team_v2/features/home/widgets/club_selector_bar.dart';
import 'package:viro_team_v2/models/club.dart';
import 'package:viro_team_v2/widgets/common/viro_count_badge.dart';
import 'package:viro_team_v2/widgets/common/viro_role_badge.dart';

/// Une entrée de la barre multi-clubs : logo + libellé court, avec pastille
/// d’attente et badge de rôle.
class ClubSelectorBarItem extends StatelessWidget {
  const ClubSelectorBarItem({
    super.key,
    required this.label,
    required this.club,
    required this.onTap,
    this.role,
    this.accentColor,
    this.badgeCount,
  });

  final String label;
  final Club club;
  final VoidCallback onTap;
  final ViroRole? role;
  final Color? accentColor;
  final int? badgeCount;

  static const double _logoSize = ClubSelectorBar.logoSize;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final color = accentColor ?? palette.accentFill;

    final semanticParts = <String>[
      club.name,
      if (badgeCount != null && badgeCount! > 0)
        '$badgeCount ${AppCopy.common.pending}',
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: ViroSpacing.sm / 2),
      child: Semantics(
        button: true,
        label: semanticParts.join(', '),
        child: GestureDetector(
          onTap: onTap,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClubSelectorBarAvatar(
                club: club,
                accentColor: color,
                size: _logoSize,
                role: role,
                badgeCount: badgeCount,
              ),
              const SizedBox(height: 4),
              ExcludeSemantics(
                child: SizedBox(
                  width: 52,
                  height: 14,
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.labelSmall?.copyWith(
                      fontSize: 10,
                      height: 1.1,
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Logo club rond avec ombre, pastille d’attente et badge de rôle.
class ClubSelectorBarAvatar extends StatelessWidget {
  const ClubSelectorBarAvatar({
    super.key,
    required this.club,
    required this.accentColor,
    required this.size,
    this.role,
    this.badgeCount,
    this.neonGlow = true,
  });

  final Club club;
  final Color accentColor;
  final double size;
  final ViroRole? role;
  final int? badgeCount;

  /// Halo néon couleur club (barre multi-clubs). Désactivé dans la pastille
  /// mono-club, déjà bordée / glowée au niveau du conteneur.
  final bool neonGlow;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final readable = palette.readableAccent(accentColor);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              ...ViroMotion.floatingShadow(
                palette,
                opacity: 0.18,
                blur: 12,
                y: 4,
              ),
              if (neonGlow)
                ...palette.neonBoxGlow(readable, blur: 10, alpha: 0.28),
            ],
          ),
          child: ClubContextAvatar(
            club: club,
            accentColor: readable,
            size: size,
            borderRadius: size / 2,
            enableZoom: false,
          ),
        ),
        if (badgeCount != null)
          Positioned(
            top: -2,
            right: -2,
            child: ExcludeSemantics(
              child: ViroCountBadge(
                count: badgeCount!,
                outlineColor: context.viroPalette.surfaceCard,
              ),
            ),
          ),
        if (role != null)
          Positioned(
            bottom: -2,
            right: -2,
            child: ViroRoleSatelliteBadge(role: role!),
          ),
      ],
    );
  }
}

/// Bouton « + » d’ajout de club dans la barre.
class ClubSelectorBarAddItem extends StatelessWidget {
  const ClubSelectorBarAddItem({
    super.key,
    required this.onTap,
    this.showLabelSpace = true,
  });

  final VoidCallback onTap;

  /// Réserve la hauteur du libellé des logos (barre multi-clubs) pour
  /// aligner le + sur les avatars ; inutile à côté de la pastille mono-club.
  final bool showLabelSpace;

  static const double _size = ClubSelectorBar.addButtonSize;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    // Padding gauche réduit + emprise = taille du + : évite le trou
    // visuel dû à un petit cercle centré dans un slot logo.
    return Padding(
      padding: const EdgeInsets.only(
        left: ViroSpacing.xs,
        right: ViroSpacing.sm / 2,
      ),
      child: Semantics(
        button: true,
        label: AppCopy.home.addClub,
        child: GestureDetector(
          onTap: onTap,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: _size,
                height: ClubSelectorBar.logoSize,
                child: Center(
                  child: Container(
                    width: _size,
                    height: _size,
                    decoration: BoxDecoration(
                      color: palette.accentSofter,
                      shape: BoxShape.circle,
                      border: Border.all(color: palette.accentSoft, width: 1),
                      boxShadow: ViroMotion.floatingShadow(
                        palette,
                        opacity: 0.1,
                        blur: 8,
                        y: 2,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: ViroIcon(
                      ViroIcons.add,
                      size: 14,
                      color: palette.accent,
                    ),
                  ),
                ),
              ),
              if (showLabelSpace) ...[
                const SizedBox(height: 4),
                const SizedBox(width: _size, height: 14),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
