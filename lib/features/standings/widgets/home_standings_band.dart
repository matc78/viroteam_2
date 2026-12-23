import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/config/viro_motion.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/config/viro_standings.dart';
import 'package:viro_team_v2/config/viro_standings_band.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/standings/providers/standings_providers.dart';
import 'package:viro_team_v2/features/standings/widgets/home_standings_band_block.dart';
import 'package:viro_team_v2/services/standings/home_standings_summary.dart';

/// Pose la bande de classement, fixe, au-dessus du contenu de la home
/// ([child]). Sans classement suivi, [child] occupe toute la place.
class HomeStandingsFrame extends ConsumerWidget {
  const HomeStandingsFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final standings = ref.watch(homeStandingsProvider);
    final contentTop = ViroStandings.bandTopGap + _bandHeight(context);
    // Toujours le même arbre : l'arrivée du classement ne recrée pas la home.
    return Stack(
      children: [
        Positioned.fill(top: standings == null ? 0 : contentTop, child: child),
        if (standings != null)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: _touchHeight(context),
            child: HomeStandingsBand(
              standings: standings,
              onOpened: () => ref
                  .read(standingsSeenRanksProvider.notifier)
                  .recordAll(standings.items),
            ),
          ),
      ],
    );
  }
}

/// Hauteur visible de la bande, à l'échelle du texte.
double _bandHeight(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(ViroStandings.bandHeight);

/// Hauteur de la zone tactile : au moins la cible minimale, elle déborde sous
/// la bande, sur la marge haute du contenu.
double _touchHeight(BuildContext context) => math.max(
  ViroSpacing.minTouchTarget,
  ViroStandings.bandTopGap + _bandHeight(context),
);

/// Bande qui défile en boucle : « Classement », puis chaque équipe suivie avec
/// son rang. Rouge, rapide et clignotante tant qu'un changement de rang n'a
/// pas été vu, bleue, lente et de couleurs fixes sinon. Un tap sur un bloc
/// ouvre le classement de son équipe et calme toute la bande ([onOpened]).
/// Animations réduites : bande immobile, à faire glisser au doigt.
class HomeStandingsBand extends StatefulWidget {
  const HomeStandingsBand({
    super.key,
    required this.standings,
    required this.onOpened,
  });

  final HomeStandings standings;

  /// Appelé au tap, avant d'ouvrir le classement.
  final VoidCallback onOpened;

  @override
  State<HomeStandingsBand> createState() => _HomeStandingsBandState();
}

class _HomeStandingsBandState extends State<HomeStandingsBand>
    with SingleTickerProviderStateMixin {
  /// Durée max prise en compte entre deux images : pas de saut au retour sur
  /// la home.
  static const double _maxFrameSeconds = 0.1;

  final ScrollController _controller = ScrollController(
    initialScrollOffset: ViroStandings.bandScrollStart,
  );
  late final Ticker _ticker = createTicker(_onTick);
  Duration _lastTick = Duration.zero;
  double _sinceColorStep = 0;

  /// Décalage des couleurs, avancé d'un cran à chaque changement.
  int _colorShift = 0;

  bool get _hasNews => widget.standings.items.any((item) => item.changed);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.disableAnimationsOf(context);
    if (still && _ticker.isActive) _ticker.stop();
    if (!still && !_ticker.isActive) {
      _lastTick = Duration.zero;
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    final seconds = math.min(
      (elapsed - _lastTick).inMicroseconds / Duration.microsecondsPerSecond,
      _maxFrameSeconds,
    );
    _lastTick = elapsed;
    if (!_controller.hasClients) return;
    final speed = _hasNews
        ? ViroMotion.standingsBandSpeedNews
        : ViroMotion.standingsBandSpeedCalm;
    _controller.jumpTo(_controller.offset + speed * seconds);
    if (!_hasNews) return;
    _sinceColorStep += seconds;
    final step =
        ViroMotion.standingsBandColorStep.inMilliseconds /
        Duration.millisecondsPerSecond;
    if (_sinceColorStep < step) return;
    setState(() {
      _sinceColorStep = 0;
      _colorShift++;
    });
  }

  void _open(HomeStandingsSummary summary) {
    widget.onOpened();
    context.push(
      AppRoutes.clubTeamStandingsPath(summary.clubId, summary.teamId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.standings.items;
    final current = items[widget.standings.current];
    final palette = StandingsBandPalette.of(
      isDark: context.viroPalette.isDark,
      hasNews: _hasNews,
    );
    final tones = palette.tones;
    final border = BorderSide(
      color: palette.edge,
      width: ViroStandings.bandBorderWidth,
    );
    final inset = EdgeInsets.only(
      top: ViroStandings.bandTopGap,
      bottom:
          _touchHeight(context) -
          _bandHeight(context) -
          ViroStandings.bandTopGap,
    );

    return Semantics(
      container: true,
      button: true,
      label: [
        for (final item in items)
          AppCopy.standings.homeBandSemantics(
            team: item.label,
            rank: item.rank,
            movement: item.movement,
            changed: item.changed,
          ),
      ].join('. '),
      onTap: () => _open(current),
      excludeSemantics: true,
      child: RepaintBoundary(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              top: inset.top,
              bottom: inset.bottom,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: tones.first.background,
                  boxShadow: context.viroPalette.neonBoxGlow(
                    palette.edge,
                    blur: ViroStandings.bandGlowBlur,
                  ),
                ),
              ),
            ),
            // Le défilement reste interne : rien pour l'app bar ni le
            // « tirer pour actualiser » de la home.
            NotificationListener<Notification>(
              onNotification: (_) => true,
              child: ListView.builder(
                controller: _controller,
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.zero,
                physics: MediaQuery.disableAnimationsOf(context)
                    ? const ClampingScrollPhysics()
                    : const NeverScrollableScrollPhysics(),
                itemBuilder: (_, index) {
                  final position = index % (items.length + 1);
                  final summary = position == 0 ? null : items[position - 1];
                  return HomeStandingsBandBlock(
                    summary: summary,
                    tone: tones[(index + _colorShift) % tones.length],
                    touchInset: inset,
                    onTap: () => _open(summary ?? current),
                  );
                },
              ),
            ),
            Positioned.fill(
              top: inset.top,
              bottom: inset.bottom,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(top: border, bottom: border),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
