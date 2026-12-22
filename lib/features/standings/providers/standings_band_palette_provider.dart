import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/config/viro_standings_band.dart';

/// Tire au sort l'association de couleurs de la bande de classement (thème
/// sombre) : au lancement, puis à chaque retour dans l'app.
class StandingsBandPaletteIndexNotifier extends Notifier<int> {
  final Random _random = Random();

  @override
  int build() {
    final lifecycle = AppLifecycleListener(onRestart: _drawAnother);
    ref.onDispose(lifecycle.dispose);
    return _random.nextInt(StandingsBandPalette.dark.length);
  }

  /// Jamais deux fois de suite la même association.
  void _drawAnother() {
    final count = StandingsBandPalette.dark.length;
    state = (state + 1 + _random.nextInt(count - 1)) % count;
  }
}

/// Position dans [StandingsBandPalette.dark] de l'association du moment.
final standingsBandPaletteIndexProvider =
    NotifierProvider<StandingsBandPaletteIndexNotifier, int>(
      StandingsBandPaletteIndexNotifier.new,
    );
