import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_club_showcase.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_motion.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/providers/locker_clicker_providers.dart';
import 'package:viro_team_v2/widgets/common/viro_status_badge.dart';

/// Zone de jeu du doigt d'or : rend l'étape de [game] telle quelle (avant la
/// partie selon [entry], compte à rebours, cible, envoi, fin). Aucune
/// logique : le chrono et le comptage vivent dans
/// [LockerClickerController].
class LockerClickerGamePanel extends StatelessWidget {
  const LockerClickerGamePanel({
    super.key,
    required this.game,
    required this.entry,
    required this.myBest,
    required this.onPlay,
    required this.onTargetTap,
  });

  /// Clé du bouton « Jouer ».
  static const playButtonKey = ValueKey('locker-clicker-play');

  /// Clé de la cible à taper.
  static const targetKey = ValueKey('locker-clicker-target');

  final LockerClickerGame game;
  final LockerClickerEntry entry;

  /// Record perso de la saison avant la partie (0 sans record).
  final int myBest;
  final VoidCallback onPlay;
  final VoidCallback onTargetTap;

  @override
  Widget build(BuildContext context) {
    final copy = AppCopy.clubLocker;
    final child = switch (game.phase) {
      LockerClickerPhase.ready => _beforeGame(context),
      LockerClickerPhase.starting => _intro(context, playing: true),
      LockerClickerPhase.alreadyPlayed => _message(
        context,
        title: copy.gameAlreadyPlayed,
        body: copy.gameNextMonday,
      ),
      LockerClickerPhase.notAPlayer => _message(
        context,
        title: copy.gamePlayersOnly,
      ),
      LockerClickerPhase.startError => _message(
        context,
        title: copy.gameError,
        action: _button(copy.gameRetry, onPlay),
      ),
      LockerClickerPhase.countdown => _countdown(context),
      LockerClickerPhase.playing => _playing(context),
      LockerClickerPhase.submitting => _score(context, loading: true),
      LockerClickerPhase.result => _result(context),
      LockerClickerPhase.refused => _message(
        context,
        title: copy.gameScoreRefused,
        body: copy.gameScoreRefusedBody,
      ),
      LockerClickerPhase.submitError => _message(
        context,
        title: copy.gameSubmitError,
        body: copy.gameSubmitErrorBody,
      ),
    };
    return AnimatedSwitcher(
      duration: ViroMotion.standard,
      switchInCurve: ViroMotion.enter,
      switchOutCurve: ViroMotion.exit,
      child: KeyedSubtree(key: ValueKey(game.phase), child: child),
    );
  }

  /// Avant la partie : bouton « Jouer », semaine déjà jouée ou classement seul.
  Widget _beforeGame(BuildContext context) {
    final copy = AppCopy.clubLocker;
    return switch (entry) {
      LockerClickerEntry.play => _intro(context),
      LockerClickerEntry.loading => _intro(context, playing: true),
      LockerClickerEntry.alreadyPlayed => _message(
        context,
        title: copy.gameAlreadyPlayed,
        body: copy.gameNextMonday,
        best: myBest,
      ),
      LockerClickerEntry.recordsOnly => _message(
        context,
        title: copy.gamePlayersOnly,
      ),
    };
  }

  /// Consigne, record perso et bouton « Jouer » ([playing] : bouton inactif
  /// pendant le lancement).
  Widget _intro(BuildContext context, {bool playing = false}) {
    final copy = AppCopy.clubLocker;
    return _message(
      context,
      title: copy.gameIntro,
      best: myBest,
      action: _button(copy.gamePlay, playing ? null : onPlay, loading: playing),
    );
  }

  Widget _message(
    BuildContext context, {
    required String title,
    String? body,
    int best = 0,
    Widget? action,
  }) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final copy = AppCopy.clubLocker;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: ViroSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.titleMedium?.copyWith(
              color: palette.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (body != null) ...[
            const SizedBox(height: ViroSpacing.xs + 2),
            Text(
              body,
              textAlign: TextAlign.center,
              style: theme.bodyMedium?.copyWith(color: palette.textSecondary),
            ),
          ],
          if (best > 0) ...[
            const SizedBox(height: ViroSpacing.sm),
            Text(
              copy.gameRecord(best),
              textAlign: TextAlign.center,
              style: theme.bodyMedium?.copyWith(
                color: palette.readableAccent(palette.accent),
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          if (action != null) ...[
            const SizedBox(height: ViroSpacing.md),
            action,
          ],
        ],
      ),
    );
  }

  Widget _button(
    String label,
    VoidCallback? onPressed, {
    bool loading = false,
  }) {
    return ElevatedButton(
      key: playButtonKey,
      onPressed: onPressed,
      child: loading
          ? const SizedBox.square(
              dimension: ViroSpacing.buttonIconSize,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Text(label),
    );
  }

  /// Compte à rebours 3-2-1, chiffre qui grossit à chaque seconde.
  Widget _countdown(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final copy = AppCopy.clubLocker;
    return SizedBox(
      height: ViroClubShowcase.clickerStageHeight,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            copy.gameStart,
            style: theme.titleMedium?.copyWith(color: palette.textSecondary),
          ),
          AnimatedSwitcher(
            duration: ViroMotion.standard,
            switchInCurve: ViroMotion.emphasis,
            transitionBuilder: (child, animation) =>
                ScaleTransition(scale: animation, child: child),
            child: Text(
              copy.gameCountdown(game.countdown),
              key: ValueKey(game.countdown),
              style: theme.displayLarge?.copyWith(
                fontSize: ViroClubShowcase.clickerCountdownSize,
                fontWeight: FontWeight.w900,
                color: palette.readableAccent(palette.accent),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Partie : temps restant, compteur animé et grosse cible.
  Widget _playing(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final copy = AppCopy.clubLocker;
    return SizedBox(
      height: ViroClubShowcase.clickerStageHeight,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                copy.gameTimeLeft(game.secondsLeft),
                style: theme.titleMedium?.copyWith(
                  color: palette.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              _tapCount(context),
            ],
          ),
          // Cible basse : sous le pouce, loin du chrono et du score.
          const Spacer(flex: 3),
          _ClickerTarget(
            key: targetKey,
            onTap: onTargetTap,
            label: copy.gameTargetSemantics(game.taps),
            child: Container(
              width: ViroClubShowcase.clickerTargetSize,
              height: ViroClubShowcase.clickerTargetSize,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: palette.accentFill,
                borderRadius: BorderRadius.circular(
                  ViroClubShowcase.clickerTargetRadius,
                ),
              ),
              child: ExcludeSemantics(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ViroIcon(
                      ViroIcons.lockerTap,
                      size: ViroSpacing.xl,
                      color: palette.onAccent,
                    ),
                    const SizedBox(height: ViroSpacing.xs),
                    Text(
                      copy.gameTap,
                      style: theme.titleLarge?.copyWith(
                        color: palette.onAccent,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }

  /// Compteur de taps : chaque nouveau chiffre apparaît d'un léger zoom,
  /// l'ancien disparaît aussitôt (pas d'empilement à 10 taps/s).
  Widget _tapCount(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    return AnimatedSwitcher(
      duration: ViroMotion.fast,
      switchInCurve: ViroMotion.enter,
      layoutBuilder: (current, _) => current ?? const SizedBox.shrink(),
      transitionBuilder: (child, animation) => ScaleTransition(
        scale: Tween<double>(
          begin: ViroClubShowcase.clickerCountPopScale,
          end: 1,
        ).animate(animation),
        child: child,
      ),
      child: Text(
        '${game.taps}',
        key: ValueKey(game.taps),
        style: theme.headlineMedium?.copyWith(
          fontSize: ViroClubShowcase.clickerScoreSize,
          fontWeight: FontWeight.w900,
          color: palette.textPrimary,
        ),
      ),
    );
  }

  /// Score final ([loading] : envoi en cours).
  Widget _score(BuildContext context, {bool loading = false}) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    return Column(
      children: [
        Text(
          AppCopy.clubLocker.gameScore(game.taps),
          style: theme.headlineMedium?.copyWith(
            fontSize: ViroClubShowcase.clickerScoreSize,
            fontWeight: FontWeight.w900,
            color: palette.textPrimary,
          ),
        ),
        if (loading) ...[
          const SizedBox(height: ViroSpacing.md),
          const CircularProgressIndicator(),
        ],
      ],
    );
  }

  /// Fin de partie : score, « Nouveau record ! », record et rang.
  Widget _result(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final copy = AppCopy.clubLocker;
    final result = game.result;
    final rank = result?.rank;
    final details = [
      if (result != null && result.best > 0) copy.gameRecord(result.best),
      if (rank != null) copy.gameRank(rank),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: ViroSpacing.md),
      child: Column(
        children: [
          Text(
            copy.gameResultTitle,
            style: theme.titleMedium?.copyWith(color: palette.textSecondary),
          ),
          const SizedBox(height: ViroSpacing.xs),
          _score(context),
          if (game.newRecord) ...[
            const SizedBox(height: ViroSpacing.sm),
            ViroStatusBadge(
              label: copy.gameNewRecord,
              tone: ViroStatusTone.success,
            ),
          ],
          for (final line in details) ...[
            const SizedBox(height: ViroSpacing.xs + 2),
            Text(
              line,
              style: theme.bodyLarge?.copyWith(
                color: palette.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: ViroSpacing.sm),
          Text(
            copy.gameNextMonday,
            style: theme.bodyMedium?.copyWith(color: palette.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// Cible du doigt d'or : chaque doigt compte dès qu'il touche
/// ([Listener.onPointerDown], plusieurs doigts en même temps, sans attendre
/// le relâchement ni céder le geste au défilement). Léger enfoncement tant
/// qu'un doigt est posé ; un seul libellé accessible, activable au lecteur
/// d'écran.
class _ClickerTarget extends StatefulWidget {
  const _ClickerTarget({
    super.key,
    required this.onTap,
    required this.label,
    required this.child,
  });

  final VoidCallback onTap;
  final String label;
  final Widget child;

  @override
  State<_ClickerTarget> createState() => _ClickerTargetState();
}

class _ClickerTargetState extends State<_ClickerTarget> {
  int _pointersDown = 0;

  void _down(PointerDownEvent _) {
    if (!mounted) return;
    setState(() => _pointersDown++);
    widget.onTap();
  }

  void _up(PointerEvent _) {
    // Doigt levé après la fin de partie (cible retirée) : rien à faire.
    if (!mounted || _pointersDown == 0) return;
    setState(() => _pointersDown--);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.label,
      onTap: widget.onTap,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _down,
        onPointerUp: _up,
        onPointerCancel: _up,
        child: AnimatedScale(
          scale: _pointersDown > 0 ? ViroMotion.pressScale : 1,
          duration: ViroMotion.fast,
          curve: ViroMotion.enter,
          child: widget.child,
        ),
      ),
    );
  }
}
