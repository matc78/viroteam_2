import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/navigation_fallback.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_motion.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/widgets/common/viro_scaffold.dart';

/// AppBar légère — fond transparent (décor du body visible derrière).
///
/// Mode repliable (fiche club) : avec [collapsed], la barre prend le fond
/// opaque du scaffold ([ViroScaffold.backgroundOf]) et un filet bas, et
/// [collapsedTitle] apparaît en fondu en glissant vers le haut. Sans
/// [collapsed], rendu inchangé.
class ViroAppBar extends StatelessWidget implements PreferredSizeWidget {
  const ViroAppBar({
    super.key,
    this.title,
    this.actions,
    this.leading,
    this.onTitleTap,
    this.bottom,
    this.fallbackRoute,
    this.centerTitle,
    this.collapsedTitle,
    this.collapsed = false,
  });

  /// Fond animé de la barre (transparent dépliée, opaque repliée).
  static const collapseBackgroundKey = ValueKey('viro-app-bar-collapse-bg');

  final Widget? title;

  /// Centre le titre (sinon comportement par défaut de la plateforme).
  final bool? centerTitle;
  final List<Widget>? actions;
  final Widget? leading;

  /// Affiche un chevron retour qui dépile, ou va sur cette route si la pile
  /// est vide (ouverture par deep link). Ignoré si [leading] est fourni.
  final String? fallbackRoute;
  final PreferredSizeWidget? bottom;

  /// Tap sur le titre (ex. « ViroTeam » → retour à la home globale).
  final VoidCallback? onTitleTap;

  /// Titre montré seulement quand la barre est repliée ; ignoré si [title]
  /// est fourni.
  final Widget? collapsedTitle;

  /// Barre repliée : fond opaque, filet bas et [collapsedTitle] visible.
  final bool collapsed;

  @override
  Size get preferredSize {
    var height = ViroSpacing.topBarHeight;
    if (bottom != null) {
      height += bottom!.preferredSize.height;
    }
    return Size.fromHeight(height);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final textTheme = Theme.of(context).textTheme;
    final appBarTheme = Theme.of(context).appBarTheme;
    final titleColor =
        appBarTheme.titleTextStyle?.color ??
        appBarTheme.foregroundColor ??
        palette.brandText;
    final iconColor =
        appBarTheme.iconTheme?.color ??
        appBarTheme.foregroundColor ??
        palette.brandText;
    final titleStyle = textTheme.titleMedium!.copyWith(
      color: titleColor,
      fontWeight: FontWeight.w700,
    );

    return AppBar(
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      foregroundColor: iconColor,
      forceMaterialTransparency: true,
      flexibleSpace: AnimatedContainer(
        key: collapseBackgroundKey,
        duration: ViroMotion.standard,
        curve: ViroMotion.enter,
        decoration: BoxDecoration(
          color: collapsed
              ? ViroScaffold.backgroundOf(context)
              : Colors.transparent,
          border: Border(
            bottom: BorderSide(
              color: collapsed ? palette.border : Colors.transparent,
            ),
          ),
        ),
      ),
      leading: leading ?? _fallbackBackButton(context),
      actions: actions,
      centerTitle: centerTitle,
      title: _titleWidget(titleStyle),
      titleTextStyle: titleStyle,
      bottom: bottom,
    );
  }

  Widget? _titleWidget(TextStyle style) {
    final shown = title ?? _collapsingTitle();
    if (shown == null || onTitleTap == null) return shown;
    return InkWell(
      // Titre replié encore caché : pas de tap fantôme.
      onTap: title == null && !collapsed ? null : onTitleTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: DefaultTextStyle(style: style, child: shown),
      ),
    );
  }

  Widget? _collapsingTitle() {
    final collapsing = collapsedTitle;
    if (collapsing == null) return null;
    return AnimatedSlide(
      offset: collapsed
          ? Offset.zero
          : const Offset(0, ViroMotion.barCollapseOffsetFraction),
      duration: ViroMotion.standard,
      curve: ViroMotion.enter,
      child: AnimatedOpacity(
        opacity: collapsed ? 1 : 0,
        duration: ViroMotion.standard,
        curve: ViroMotion.enter,
        child: IgnorePointer(ignoring: !collapsed, child: collapsing),
      ),
    );
  }

  Widget? _fallbackBackButton(BuildContext context) {
    final fallback = fallbackRoute;
    if (fallback == null) return null;
    return IconButton(
      tooltip: AppCopy.common.back,
      icon: ViroIcon(ViroIcons.chevronLeft),
      onPressed: () => popOrGo(context, fallback),
    );
  }
}
