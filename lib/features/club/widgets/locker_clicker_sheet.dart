import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/config/viro_club_showcase.dart';
import 'package:viro_team_v2/config/viro_haptics.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/providers/club_locker_providers.dart';
import 'package:viro_team_v2/features/club/providers/locker_clicker_providers.dart';
import 'package:viro_team_v2/features/club/utils/locker_trophy_display.dart';
import 'package:viro_team_v2/features/club/utils/locker_view.dart';
import 'package:viro_team_v2/features/club/widgets/locker_clicker_game_panel.dart';
import 'package:viro_team_v2/models/locker_clicker.dart';
import 'package:viro_team_v2/widgets/common/viro_pressable.dart';
import 'package:viro_team_v2/widgets/lists/locker_clicker_record_list_tile.dart';

/// Feuille du doigt d'or : titre, zone de jeu (si [canPlay]) puis les
/// records de la saison de l'équipe, en direct. Sans [canPlay] (pas joueur,
/// vue enfant, équipe coachée) : les records seuls. Fermer la feuille en
/// pleine partie la perd (semaine consommée côté serveur, rien n'est soumis).
class LockerClickerSheet extends ConsumerWidget {
  const LockerClickerSheet({
    super.key,
    required this.clubId,
    required this.trophy,
    required this.scopeLabel,
    required this.canPlay,
    this.teamId,
    this.scrollController,
  });

  final String clubId;

  /// Trophée du doigt d'or à l'ouverture (remplacé par sa version en direct).
  final LockerTrophy trophy;

  /// Périmètre affiché sous le titre (« Seniors M »).
  final String scopeLabel;

  /// Joueur de l'équipe en vue « Moi » : la zone de jeu est proposée.
  final bool canPlay;

  /// Équipe de la feuille ; le rang renvoyé après une partie y est calculé.
  final String? teamId;
  final ScrollController? scrollController;

  /// Ouvre la feuille du doigt d'or pour [trophy].
  static Future<void> show(
    BuildContext context, {
    required String clubId,
    required LockerTrophy trophy,
    required String scopeLabel,
    required bool canPlay,
    String? teamId,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      // Pas de glisser par la poignée ni par le cadre : il ferme la feuille
      // sans passer par PopScope. Le contenu glisse via la feuille
      // déroulante, bloquée pendant une partie.
      enableDrag: false,
      showDragHandle: false,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: canPlay ? 0.85 : 0.75,
        minChildSize: 0.4,
        maxChildSize: 0.92,
        builder: (_, scrollController) => LockerClickerSheet(
          clubId: clubId,
          trophy: trophy,
          scopeLabel: scopeLabel,
          canPlay: canPlay,
          teamId: teamId,
          scrollController: scrollController,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final copy = AppCopy.clubLocker;
    final liveTrophy =
        ref
            .watch(lockerViewProvider(clubId))
            .value
            ?.trophies
            .where((item) => item.key == LockerTrophyKey.goldenFinger)
            .firstOrNull ??
        trophy;
    final rows = liveTrophy.rows;
    final myBest = canPlay
        ? ref.watch(lockerClickerMyBestProvider(clubId))
        : 0;
    final game = canPlay
        ? ref.watch(lockerClickerControllerProvider(clubId))
        : const LockerClickerGame();
    final entry = lockerClickerEntry(
      canPlay: canPlay,
      myState: canPlay
          ? ref.watch(lockerClickerMyStateProvider(clubId))
          : const AsyncValue<LockerClickerState?>.data(null),
      now: DateTime.now(),
    );
    LockerClickerController controller() =>
        ref.read(lockerClickerControllerProvider(clubId).notifier);

    // Partie en cours : ni défilement ni glisser (la feuille ne se ferme pas
    // par accident), ni fermeture par le voile ou le retour ; le bouton de
    // fermeture reste possible (partie perdue).
    final list = ListView(
      controller: scrollController,
      physics: game.inProgress
          ? const NeverScrollableScrollPhysics()
          : null,
      padding: const EdgeInsets.fromLTRB(
        ViroSpacing.screenHorizontal,
        0,
        ViroSpacing.screenHorizontal,
        ViroSpacing.xl,
      ),
      children: [
        _handle(context),
        _header(context),
        if (canPlay)
          LockerClickerGamePanel(
            game: game,
            entry: entry,
            myBest: myBest,
            onPlay: () =>
                controller().play(previousBest: myBest, teamId: teamId),
            onTargetTap: () {
              ViroHaptics.selection();
              controller().tap();
            },
          ),
        if (!game.inProgress) ...[
          const SizedBox(height: ViroSpacing.md),
          Text(
            copy.gameRecordsTitle,
            style: theme.titleMedium?.copyWith(
              color: palette.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: ViroSpacing.xs),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: ViroSpacing.md),
              child: Text(
                canPlay ? copy.gameNoRecord : copy.goldenFingerNoRecord,
                textAlign: TextAlign.center,
                style: theme.bodyMedium?.copyWith(
                  color: palette.textSecondary,
                ),
              ),
            ),
          for (final row in rows)
            LockerClickerRecordListTile(
              rank: row.rank ?? rows.indexOf(row) + 1,
              name: row.name,
              photoUrl: row.photoUrl,
              isMe: row.isMe,
              best: row.value,
            ),
        ],
      ],
    );
    return PopScope(canPop: !game.inProgress, child: list);
  }

  /// Poignée décorative : la feuille se glisse par son contenu (hors partie),
  /// jamais par une poignée qui fermerait la feuille en pleine partie.
  Widget _handle(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: ViroSpacing.md),
      child: Center(
        child: Container(
          width: ViroClubShowcase.clickerHandleWidth,
          height: ViroClubShowcase.clickerHandleHeight,
          decoration: BoxDecoration(
            color: context.viroPalette.borderStrong,
            borderRadius: BorderRadius.circular(
              ViroClubShowcase.clickerHandleHeight,
            ),
          ),
        ),
      ),
    );
  }

  /// Titre, ce que mesure le trophée et le périmètre, bouton de fermeture.
  Widget _header(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    const key = LockerTrophyKey.goldenFinger;
    return Padding(
      padding: const EdgeInsets.only(bottom: ViroSpacing.sm),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  LockerTrophyDisplay.title(key),
                  style: theme.titleLarge?.copyWith(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  AppCopy.clubLocker.rankingSubtitle(
                    LockerTrophyDisplay.subtitle(key),
                    scopeLabel,
                  ),
                  style: theme.bodyMedium?.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          ViroPressable(
            onTap: () => Navigator.of(context).pop(),
            floating: false,
            label: AppCopy.common.close,
            borderRadius: BorderRadius.circular(ViroSpacing.minTouchTarget),
            child: Container(
              width: ViroSpacing.minTouchTarget,
              height: ViroSpacing.minTouchTarget,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: palette.surfaceSubtle,
                shape: BoxShape.circle,
              ),
              child: ViroIcon(
                ViroIcons.close,
                size: ViroSpacing.buttonIconSize,
                color: palette.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
