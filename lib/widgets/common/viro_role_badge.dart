import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_colors.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/project_config.dart';
import 'package:viro_team_v2/models/club_member.dart';
import 'package:viro_team_v2/models/club_permission.dart';
import 'package:viro_team_v2/copy/app_copy.dart';

/// Badges affichables en UI.
///
/// Admin / Entraîneur / Joueur / Membre se dérivent de la fiche (droit
/// `admin`, équipes entraînées, effectif : voir [MemberBadge]).
/// [ViroRole.parent] = relation parent↔enfant
/// ([ProjectConfig.parentLinksField]), pas un droit.
/// [ViroRole.sparring] = joueur sparring d'une équipe (`teams.sparringIds`),
/// affiché seulement quand une équipe est en contexte (jamais dérivé de la fiche).
enum ViroRole { player, coach, parent, admin, member, sparring }

/// Badge UI d'un [MemberBadge].
ViroRole viroRoleFromBadge(MemberBadge badge) => switch (badge) {
      MemberBadge.admin => ViroRole.admin,
      MemberBadge.coach => ViroRole.coach,
      MemberBadge.player => ViroRole.player,
      MemberBadge.member => ViroRole.member,
    };

/// Badge principal d'une fiche (ou de son profil de conversation), ou
/// `null` si l'identifiant de profil est inconnu.
ViroRole? viroRoleForMember(ClubMember member) =>
    viroRoleFromChatSenderRole(member.chatBadgeId);

/// Badge affiché pour un club en session (listes de clubs).
///
/// [memberBadge] = badge principal de `members/{uid}` (`null` sans fiche) ;
/// [hasFamilyLinks] = liens parent actifs. Une fiche au seul badge Membre qui
/// suit un enfant affiche Parent, plus parlant.
ViroRole? viroRoleForClubSession({
  MemberBadge? memberBadge,
  bool hasFamilyLinks = false,
}) {
  if (memberBadge != null && memberBadge != MemberBadge.member) {
    return viroRoleFromBadge(memberBadge);
  }
  if (hasFamilyLinks) return ViroRole.parent;
  if (memberBadge != null) return ViroRole.member;
  return null;
}

/// Badge d'un identifiant de chat ([ChatBadgeIds]), ou `null` si inconnu.
ViroRole? viroRoleFromChatSenderRole(String role) => switch (role) {
      'admin' => ViroRole.admin,
      'coach' => ViroRole.coach,
      'player' => ViroRole.player,
      ChatBadgeIds.member => ViroRole.member,
      ChatBadgeIds.parent => ViroRole.parent,
      _ => null,
    };

/// Couleur de bordure des bulles de discussion selon le rôle de l’expéditeur
/// (aucune pour un simple membre).
Color? chatBubbleBorderForRole(String role) {
  final viroRole = viroRoleFromChatSenderRole(role);
  if (viroRole == null || viroRole == ViroRole.member) return null;
  return RoleBadgeVisual.forRole(viroRole).color;
}

/// Badge de rôle doux (même style que `RoleBadge` du portail) : fond teinté
/// de la couleur du rôle, texte et icône de la même couleur, sans dégradé ni
/// halo. Sparring ajoute un liseré pour se distinguer de Membre.
///
/// Une ligne de liste n'affiche qu'un badge de rôle (le principal).
class ViroRoleBadge extends StatelessWidget {
  const ViroRoleBadge({
    super.key,
    required this.role,
    this.compact = false,
    this.iconOnly = false,
    this.detail,
  });

  final ViroRole role;

  /// Précision accolée au rôle (« Joueur · Seniors M ») : équipe en contexte.
  final String? detail;

  /// Taille réduite (méta d'une tuile).
  final bool compact;

  /// Affiche uniquement l’icône (libellé du rôle lu par les lecteurs d'écran).
  final bool iconOnly;

  /// Hauteur d'un badge standard.
  static const double height = 26;

  /// Hauteur d'un badge [compact].
  static const double compactHeight = 22;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final style = RoleBadgeVisual.forRole(role);
    final roleLabel = RoleBadgeVisual.labelFor(role);
    final label = detail == null
        ? roleLabel
        : AppCopy.common.roleWithDetail(roleLabel, detail!);
    final foreground = style.foreground(palette);
    final iconCircle = compact ? 16.0 : 18.0;
    final glyph = compact ? 10.0 : 11.0;

    final icon = Container(
      width: iconCircle,
      height: iconCircle,
      decoration: BoxDecoration(
        color: style.iconBackground(palette),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: ViroIcon(style.icon, size: glyph, color: foreground),
    );

    if (iconOnly) {
      return Semantics(
        label: label,
        excludeSemantics: true,
        child: Container(
          padding: const EdgeInsets.all(2),
          decoration: style.decoration(palette),
          child: icon,
        ),
      );
    }

    return Container(
      height: compact ? compactHeight : height,
      padding: EdgeInsets.only(left: 3, right: compact ? 8 : 10),
      decoration: style.decoration(palette),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          SizedBox(width: compact ? 4 : 5),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontSize: compact ? 11 : 12,
                  fontWeight: FontWeight.w600,
                  color: foreground,
                  height: 1.2,
                ),
          ),
        ],
      ),
    );
  }
}

/// Badge satellite (icône seule) — ancré sur un avatar / logo de club.
class ViroRoleSatelliteBadge extends StatelessWidget {
  const ViroRoleSatelliteBadge({super.key, required this.role});

  final ViroRole role;

  static const double size = 22;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final style = RoleBadgeVisual.forRole(role);

    return Semantics(
      label: RoleBadgeVisual.labelFor(role),
      excludeSemantics: true,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: style.background(palette),
          shape: BoxShape.circle,
          // Anneau de découpe : couleur de la carte sous l'avatar.
          border: Border.all(color: palette.surfaceCard, width: 2),
        ),
        alignment: Alignment.center,
        child: ViroIcon(style.icon, size: 11, color: style.foreground(palette)),
      ),
    );
  }
}

/// Libellés et styles des badges de rôle.
abstract final class RoleBadgeVisual {
  /// Libellé d'un rôle (via `AppCopy`).
  static String labelFor(ViroRole role) => switch (role) {
        ViroRole.player => AppCopy.common.rolePlayer,
        ViroRole.coach => AppCopy.common.roleCoach,
        ViroRole.parent => AppCopy.common.roleParent,
        ViroRole.admin => AppCopy.common.roleAdmin,
        ViroRole.member => AppCopy.common.roleMember,
        ViroRole.sparring => AppCopy.common.roleSparring,
      };

  /// Couleur d'identité et icône d'un rôle.
  static RoleBadgeStyle forRole(ViroRole role) => switch (role) {
        ViroRole.player => RoleBadgeStyle(
            color: ViroColors.rolePlayer,
            icon: ViroIcons.rolePlayer,
          ),
        ViroRole.coach => RoleBadgeStyle(
            color: ViroColors.roleCoach,
            icon: ViroIcons.roleCoach,
          ),
        ViroRole.parent => RoleBadgeStyle(
            color: ViroColors.roleParent,
            icon: ViroIcons.roleParent,
          ),
        ViroRole.admin => RoleBadgeStyle(
            color: ViroColors.roleAdmin,
            icon: ViroIcons.roleAdmin,
          ),
        ViroRole.member => RoleBadgeStyle(
            color: ViroColors.roleMember,
            icon: ViroIcons.roleMember,
          ),
        ViroRole.sparring => RoleBadgeStyle(
            color: ViroColors.roleSparring,
            icon: ViroIcons.roleSparring,
            outlined: true,
          ),
      };
}

/// Style d'un badge de rôle : couleur d'identité déclinée selon la palette.
class RoleBadgeStyle {
  const RoleBadgeStyle({
    required this.color,
    required this.icon,
    this.outlined = false,
  });

  /// Couleur d'identité du rôle (`ViroColors.role*`).
  final Color color;
  final IconData icon;

  /// Liseré de la couleur du rôle (Sparring, pour le distinguer de Membre).
  final bool outlined;

  /// Fond teinté : couleur du rôle mêlée à la surface de carte.
  Color background(ViroPalette palette) =>
      Color.lerp(palette.surfaceCard, color, palette.isDark ? 0.24 : 0.12)!;

  /// Texte et icône : couleur du rôle assombrie (clair) ou ravivée (sombre).
  Color foreground(ViroPalette palette) => palette.isDark
      ? palette.readableAccent(color)
      : Color.lerp(color, palette.textPrimary, 0.38)!;

  /// Rond derrière l'icône, un cran plus teinté que le fond.
  Color iconBackground(ViroPalette palette) =>
      color.withValues(alpha: palette.isDark ? 0.3 : 0.18);

  /// Pilule du badge (fond teinté, liseré éventuel).
  BoxDecoration decoration(ViroPalette palette) => BoxDecoration(
        color: background(palette),
        borderRadius: BorderRadius.circular(999),
        border: outlined
            ? Border.all(color: color.withValues(alpha: 0.45))
            : null,
      );
}
