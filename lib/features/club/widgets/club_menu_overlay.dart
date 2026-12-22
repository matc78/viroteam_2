import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_club_showcase.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_motion.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/utils/club_menu_sections.dart';
import 'package:viro_team_v2/widgets/common/viro_floating_icon_button.dart';
import 'package:viro_team_v2/widgets/lists/club_menu_entry_list_tile.dart';
import 'package:viro_team_v2/features/guide/providers/club_guide_anchors.dart';
import 'package:viro_team_v2/widgets/guide/viro_guide_target.dart';

/// Menu du club en surimpression : bouton burger en bas à droite ; à
/// l'ouverture, voile flouté et panneau en verre ancré au bouton, qui défile
/// si trop haut.
///
/// À poser dans un `Stack` au-dessus de toute la page, Scaffold compris
/// (le voile couvre alors l'app bar) ; porte son propre `Material`
/// transparent. Fermé, seul le bouton capte les gestes. Fermeture : voile, bouton ou retour système.
/// [onSelect] reçoit l'entrée choisie (le menu se referme) ; [onOpened] est
/// appelé à chaque ouverture.
class ClubMenuOverlay extends StatefulWidget {
  const ClubMenuOverlay({
    super.key,
    required this.sections,
    required this.accentColor,
    required this.onSelect,
    this.onOpened,
  });

  final List<ClubMenuSection> sections;
  final Color accentColor;
  final ValueChanged<ClubMenuAction> onSelect;
  final VoidCallback? onOpened;

  @override
  State<ClubMenuOverlay> createState() => _ClubMenuOverlayState();
}

class _ClubMenuOverlayState extends State<ClubMenuOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _curve;
  bool _open = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: ViroMotion.standard,
      reverseDuration: ViroMotion.fast,
    );
    _curve = CurvedAnimation(
      parent: _controller,
      curve: ViroMotion.enter,
      reverseCurve: ViroMotion.exit,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _setOpen(bool open) {
    if (_open == open) return;
    setState(() => _open = open);
    open ? _controller.forward() : _controller.reverse();
    if (open) widget.onOpened?.call();
  }

  void _select(ClubMenuAction action) {
    _setOpen(false);
    widget.onSelect(action);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.sections.isEmpty) return const SizedBox.shrink();
    final palette = context.viroPalette;
    final media = MediaQuery.of(context);
    final bottomInset = media.padding.bottom + ViroSpacing.md;
    final panelBottom =
        bottomInset +
        ViroClubShowcase.menuButtonExtent +
        ViroClubShowcase.menuPanelGap;

    return PopScope(
      canPop: !_open,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _setOpen(false);
      },
      child: Material(
        type: MaterialType.transparency,
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedBuilder(
              animation: _curve,
              builder: (context, _) {
                if (_controller.isDismissed) return const SizedBox.shrink();
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    _Veil(
                      progress: _curve.value,
                      color: palette.textPrimary,
                      onTap: () => _setOpen(false),
                    ),
                    Positioned(
                      right: ViroSpacing.screenHorizontal,
                      bottom: panelBottom,
                      left: ViroSpacing.screenHorizontal,
                      top:
                          media.padding.top +
                          ViroClubShowcase.menuPanelTopMargin,
                      child: Align(
                        alignment: Alignment.bottomRight,
                        child: ScaleTransition(
                          scale: _curve,
                          alignment: Alignment.bottomRight,
                          child: FadeTransition(
                            opacity: _curve,
                            child: _Panel(
                              sections: widget.sections,
                              accentColor: widget.accentColor,
                              onSelect: _select,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
            Positioned(
              right: ViroSpacing.screenHorizontal,
              bottom: bottomInset,
              child: ViroGuideTarget(
                anchorId: ClubGuideAnchors.clubMenuButton,
                child: _MenuButton(
                  animation: _curve,
                  open: _open,
                  accentColor: widget.accentColor,
                  onPressed: () => _setOpen(!_open),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Passage du guide de lancement porté par l'entrée [action], s'il y en a.
String? _guideAnchor(ClubMenuAction action) => switch (action) {
  ClubMenuAction.myTeams => ClubGuideAnchors.clubMenuTeams,
  ClubMenuAction.planning => ClubGuideAnchors.clubMenuPlanning,
  _ => null,
};

/// Voile flouté qui capte le tap de fermeture.
class _Veil extends StatelessWidget {
  const _Veil({
    required this.progress,
    required this.color,
    required this.onTap,
  });

  final double progress;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final blur = ViroClubShowcase.menuVeilBlur * progress;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ExcludeSemantics(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: ColoredBox(
            color: color.withValues(
              alpha: ViroClubShowcase.menuVeilOpacity * progress,
            ),
          ),
        ),
      ),
    );
  }
}

/// Bouton flottant : le burger pivote d'un quart de tour et devient ×.
class _MenuButton extends StatelessWidget {
  const _MenuButton({
    required this.animation,
    required this.open,
    required this.accentColor,
    required this.onPressed,
  });

  final Animation<double> animation;
  final bool open;
  final Color accentColor;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) => Transform.rotate(
        angle: animation.value * ViroClubShowcase.menuButtonTurns * 2 * math.pi,
        child: ViroFloatingActionButton(
          icon: animation.value < 0.5 ? ViroIcons.menu : ViroIcons.close,
          semanticLabel: open
              ? AppCopy.club.menuCloseLabel
              : AppCopy.club.menuOpenLabel,
          accentColor: accentColor,
          onPressed: onPressed,
        ),
      ),
    );
  }
}

/// Panneau en verre : sections et entrées, défilant si trop haut.
class _Panel extends StatelessWidget {
  const _Panel({
    required this.sections,
    required this.accentColor,
    required this.onSelect,
  });

  final List<ClubMenuSection> sections;
  final Color accentColor;
  final ValueChanged<ClubMenuAction> onSelect;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final radius = BorderRadius.circular(ViroClubShowcase.menuPanelRadius);

    return ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: ViroClubShowcase.menuPanelMaxWidth,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: ViroClubShowcase.menuPanelBlur,
            sigmaY: ViroClubShowcase.menuPanelBlur,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: palette.surfaceCard.withValues(
                alpha: ViroClubShowcase.menuPanelOpacity,
              ),
              borderRadius: radius,
              border: Border.all(color: palette.border),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(ViroSpacing.sm),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final section in sections) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        ViroSpacing.sm,
                        ViroSpacing.sm,
                        ViroSpacing.sm,
                        ViroSpacing.xs,
                      ),
                      child: Text(
                        section.title.toUpperCase(),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: palette.textMuted,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    for (final entry in section.entries)
                      ViroGuideTarget(
                        anchorId: _guideAnchor(entry.action) ?? '',
                        enabled: _guideAnchor(entry.action) != null,
                        child: ClubMenuEntryListTile(
                          label: entry.action.label,
                          icon: entry.action.icon,
                          accentColor: accentColor,
                          badgeCount: entry.badgeCount,
                          onTap: () => onSelect(entry.action),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
