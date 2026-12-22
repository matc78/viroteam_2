import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/features/chat/providers/chat_providers.dart';
import 'package:viro_team_v2/features/clubs/providers/club_session_badge_provider.dart';
import 'package:viro_team_v2/features/clubs/providers/user_clubs_provider.dart';
import 'package:viro_team_v2/features/home/widgets/club_selector_bar_background.dart';
import 'package:viro_team_v2/features/home/widgets/club_selector_bar_chat_button.dart';
import 'package:viro_team_v2/features/home/widgets/club_selector_bar_items.dart';
import 'package:viro_team_v2/features/home/widgets/club_selector_bar_single_club.dart';
import 'package:viro_team_v2/utils/club_color.dart';
import 'package:viro_team_v2/features/guide/providers/club_guide_controller.dart';
import 'package:viro_team_v2/widgets/guide/viro_guide_target.dart';

/// Sélecteur de clubs flottant en bas (logos + ajout + chat) sur un fond
/// flouté qui détache les boutons du contenu.
class ClubSelectorBar extends ConsumerWidget {
  const ClubSelectorBar({
    super.key,
    required this.clubs,
    required this.pendingByClub,
    this.onAddClub,
    this.onOpenChat,
  });

  final List<UserClubEntry> clubs;
  final Map<String, int> pendingByClub;
  final VoidCallback? onAddClub;

  /// Ouverture chat — reçoit le centre global de la bulle pour l’anim d’expand.
  final void Function(Offset bubbleOrigin)? onOpenChat;

  /// Hauteur utile des logos (hors safe area bas).
  static const double barHeight = 80;
  static const double logoSize = 44;
  static const double addButtonSize = 28;
  static const double chatButtonSize = 48;

  /// Espace à laisser en bas du body pour que le contenu ne passe pas sous les boutons.
  static double bottomClearance(BuildContext context) =>
      barHeight + _bottomPad(context);

  /// Inset système bas ([MediaQuery.viewPadding]) + petite marge si une barre
  /// de navigation (ex. 3 boutons Android) est présente ; 0 sinon.
  static double _bottomPad(BuildContext context) {
    final systemInset = MediaQuery.viewPaddingOf(context).bottom;
    if (systemInset <= 0) return 0;
    return systemInset + ViroSpacing.sm;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chatUnread = onOpenChat != null
        ? ref.watch(chatTotalUnreadProvider)
        : 0;
    // Guide de lancement : seule la puce du club du guide est visée.
    final guideClubId = ref.watch(
      clubGuideControllerProvider.select((session) => session?.clubId),
    );
    final items = clubs.map((entry) {
      final club = entry.club;
      final pending = pendingByClub[club.id] ?? 0;
      // Identité club (emoji / logo + bordure) même en mode parent-only :
      // l’avatar enfant ne remplace pas le sélecteur de clubs.
      return ClubSelectorBarItem(
        label: _shortName(club.name),
        club: club,
        role: ref.watch(clubSessionBadgeProvider(club.id)),
        accentColor: clubAccentColor(
          brandColorHex: club.brandColorHex,
          clubId: club.id,
        ),
        badgeCount: pending > 0 ? pending : null,
        onTap: () => context.push(AppRoutes.clubDetailPath(club.id)),
      );
    }).toList();

    final bottomInset = _bottomPad(context);
    final chatButton = onOpenChat != null
        ? ClubSelectorBarChatButton(
            badgeCount: chatUnread > 0 ? chatUnread : null,
            onTap: onOpenChat!,
          )
        : null;

    // Un seul club : le logo seul passe inaperçu à côté du +, on affiche
    // une pastille large (logo + nom) pour rendre l’accès au club évident.
    if (items.length == 1) {
      return ClubSelectorBarBackground(
        child: ClubSelectorBarSingleClub(
          clubItem: items.single,
          guideTarget: items.single.club.id == guideClubId,
          bottomInset: bottomInset,
          onAddClub: onAddClub,
          chatButton: chatButton,
        ),
      );
    }

    return ClubSelectorBarBackground(
      child: SizedBox(
        height: barHeight + bottomInset,
        child: Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: Stack(
            children: [
              Positioned.fill(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    // Padding symétrique : le centrage ignore l’icône chat
                    // (superposée à droite via Positioned).
                    const horizontalPad = ViroSpacing.screenHorizontal;
                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: horizontalPad,
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minWidth: constraints.maxWidth - 2 * horizontalPad,
                          minHeight: constraints.maxHeight,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            for (final item in items)
                              ViroGuideTarget(
                                anchorId: ClubGuideAnchors.homeClub,
                                enabled: item.club.id == guideClubId,
                                child: item,
                              ),
                            if (onAddClub != null)
                              ClubSelectorBarAddItem(onTap: onAddClub!),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (chatButton != null)
                Positioned(
                  right: ViroSpacing.screenHorizontal,
                  top: 0,
                  bottom: 0,
                  child: Center(child: chatButton),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _shortName(String name) {
    if (name.length <= 12) return name;
    return '${name.substring(0, 10)}…';
  }
}
