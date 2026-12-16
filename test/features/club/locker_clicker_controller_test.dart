import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/providers/locker_clicker_providers.dart';
import 'package:viro_team_v2/features/club/widgets/locker_clicker_game_panel.dart';
import 'package:viro_team_v2/models/locker_clicker.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/services/locker/locker_clicker_service.dart';
import 'package:viro_team_v2/utils/paris_time.dart';

/// Service factice : enregistre les appels, réponses réglables.
class _FakeClickerService implements LockerClickerService {
  final List<String> calls = [];
  Completer<String>? startCompleter;
  Object? startError;
  Object? submitError;
  LockerClickerSubmitResult submitResult = const LockerClickerSubmitResult(
    accepted: true,
    best: 42,
    rank: 2,
  );
  ({String gameId, int taps, int durationMs, String? teamId})? submitted;

  @override
  Future<String> start(String clubId) async {
    calls.add('start');
    final error = startError;
    if (error != null) throw error;
    return startCompleter?.future ?? 'g1';
  }

  @override
  Future<LockerClickerSubmitResult> submit({
    required String clubId,
    required String gameId,
    required int taps,
    required int durationMs,
    String? teamId,
  }) async {
    calls.add('submit');
    submitted = (
      gameId: gameId,
      taps: taps,
      durationMs: durationMs,
      teamId: teamId,
    );
    final error = submitError;
    if (error != null) throw error;
    return submitResult;
  }

  @override
  Stream<LockerClickerRecords?> watchRecords({
    required String clubId,
    required String teamId,
  }) => const Stream.empty();

  @override
  Stream<LockerClickerState?> watchMyState({
    required String clubId,
    required String memberId,
  }) => const Stream.empty();
}

/// Chrono factice : le test fait avancer le temps et déclenche le battement.
class _FakeTicker implements LockerClickerTicker {
  Duration _elapsed = Duration.zero;
  void Function()? _onTick;
  bool listening = false;

  @override
  Duration get elapsed => _elapsed;

  @override
  void restart() => _elapsed = Duration.zero;

  @override
  void listen(void Function() onTick) {
    _onTick = onTick;
    listening = true;
  }

  @override
  void stop() {
    _onTick = null;
    listening = false;
  }

  /// Avance de [step] puis bat une fois.
  void advance(Duration step) {
    _elapsed += step;
    _onTick?.call();
  }

  /// Avance sans battement (un tap peut arriver avant le prochain battement).
  void skip(Duration step) => _elapsed += step;
}

void main() {
  const clubId = 'club-1';
  late _FakeClickerService service;
  late _FakeTicker ticker;
  late ProviderContainer container;

  setUp(() {
    service = _FakeClickerService();
    ticker = _FakeTicker();
    container = ProviderContainer(
      overrides: [
        lockerClickerServiceProvider.overrideWithValue(service),
        lockerClickerTickerFactoryProvider.overrideWithValue(() => ticker),
      ],
    );
    container.listen(lockerClickerControllerProvider(clubId), (_, _) {});
  });

  tearDown(() => container.dispose());

  LockerClickerGame game() =>
      container.read(lockerClickerControllerProvider(clubId));
  LockerClickerController controller() =>
      container.read(lockerClickerControllerProvider(clubId).notifier);

  /// Lance la partie et passe le compte à rebours.
  Future<void> startPlaying({int previousBest = 0}) async {
    await controller().play(previousBest: previousBest);
    ticker.advance(const Duration(seconds: 3));
    expect(game().phase, LockerClickerPhase.playing);
  }

  test('taps comptés pendant 10 s seulement', () async {
    await controller().play(previousBest: 0);
    controller().tap(); // compte à rebours : ignoré
    expect(game().taps, 0);

    ticker.advance(const Duration(seconds: 3));
    for (var i = 0; i < 5; i++) {
      controller().tap();
    }
    ticker.advance(const Duration(milliseconds: 9900));
    expect(game().phase, LockerClickerPhase.playing);
    expect(game().secondsLeft, 1);
    controller().tap();
    expect(game().taps, 6);

    // 10 s passées avant le battement : le tap n'est pas compté, la partie finit.
    ticker.skip(const Duration(milliseconds: 150));
    controller().tap();
    await pumpEventQueue();
    controller().tap();
    expect(service.submitted?.taps, 6);
    expect(game().taps, 6);
  });

  test('start appelé avant le compte à rebours, submit à la fin avec '
      'durationMs et l\'équipe de la feuille (rang)', () async {
    service.startCompleter = Completer<String>();
    final playing = controller().play(previousBest: 30, teamId: 'teamB');
    expect(service.calls, ['start']);
    expect(game().phase, LockerClickerPhase.starting);
    expect(ticker.listening, isFalse);

    service.startCompleter!.complete('g1');
    await playing;
    expect(game().phase, LockerClickerPhase.countdown);
    expect(game().countdown, 3);
    ticker.advance(const Duration(milliseconds: 1200));
    expect(game().countdown, 2);
    ticker.advance(const Duration(milliseconds: 1800));
    expect(game().phase, LockerClickerPhase.playing);

    controller().tap();
    ticker.advance(const Duration(milliseconds: 10040));
    await pumpEventQueue();
    expect(service.calls, ['start', 'submit']);
    expect(service.submitted, (
      gameId: 'g1',
      taps: 1,
      durationMs: 10040,
      teamId: 'teamB',
    ));
    expect(game().phase, LockerClickerPhase.result);
    expect(game().result?.rank, 2);
    expect(game().newRecord, isTrue);
    expect(ticker.listening, isFalse);
  });

  test('record non battu : pas de nouveau record', () async {
    await startPlaying(previousBest: 42);
    ticker.advance(const Duration(seconds: 10));
    await pumpEventQueue();
    expect(game().phase, LockerClickerPhase.result);
    expect(game().newRecord, isFalse);
  });

  group('déjà joué cette semaine : pas de bouton jouer', () {
    final now = DateTime.utc(2026, 12, 16, 12);

    test('état de la semaine en cours : entrée alreadyPlayed', () {
      final played = LockerClickerState(lastWeek: parisIsoWeekKey(now));
      const lastWeek = LockerClickerState(lastWeek: '2026-W50');
      expect(
        lockerClickerEntry(
          canPlay: true,
          myState: AsyncValue.data(played),
          now: now,
        ),
        LockerClickerEntry.alreadyPlayed,
      );
      expect(
        lockerClickerEntry(
          canPlay: true,
          myState: const AsyncValue.data(lastWeek),
          now: now,
        ),
        LockerClickerEntry.play,
      );
      expect(
        lockerClickerEntry(
          canPlay: false,
          myState: const AsyncValue.data(null),
          now: now,
        ),
        LockerClickerEntry.recordsOnly,
      );
    });

    test('refus already_played au lancement', () async {
      service.startError = const LockerClickerRefusedException(
        LockerClickerRefusal.alreadyPlayed,
      );
      await controller().play(previousBest: 0);
      expect(game().phase, LockerClickerPhase.alreadyPlayed);
      expect(ticker.listening, isFalse);
    });

    testWidgets('panneau : Prochaine partie lundi, sans bouton', (
      tester,
    ) async {
      await _pumpPanel(
        tester,
        const LockerClickerGame(),
        entry: LockerClickerEntry.alreadyPlayed,
      );
      expect(find.byKey(LockerClickerGamePanel.playButtonKey), findsNothing);
      expect(find.text(AppCopy.clubLocker.gameNextMonday), findsOneWidget);
    });
  });

  test('réponse accepted false : Score non retenu', () async {
    service.submitResult = const LockerClickerSubmitResult(
      accepted: false,
      best: 0,
    );
    await startPlaying();
    ticker.advance(const Duration(seconds: 10));
    await pumpEventQueue();
    expect(game().phase, LockerClickerPhase.refused);
  });

  testWidgets('réponse accepted false : panneau Score non retenu', (
    tester,
  ) async {
    await _pumpPanel(
      tester,
      const LockerClickerGame(phase: LockerClickerPhase.refused, taps: 250),
      entry: LockerClickerEntry.play,
    );
    expect(find.text(AppCopy.clubLocker.gameScoreRefused), findsOneWidget);
    expect(find.text(AppCopy.clubLocker.gameNewRecord), findsNothing);
  });

  testWidgets('deux doigts qui se chevauchent : 2 taps, comptés au toucher', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: ViroTheme.light,
        home: Scaffold(
          body: LockerClickerGamePanel(
            game: const LockerClickerGame(phase: LockerClickerPhase.playing),
            entry: LockerClickerEntry.play,
            myBest: 0,
            onPlay: () {},
            onTargetTap: () => taps++,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final center = tester.getCenter(
      find.byKey(LockerClickerGamePanel.targetKey),
    );

    final fingerA = await tester.startGesture(center, pointer: 1);
    expect(taps, 1);
    final fingerB = await tester.startGesture(
      center + const Offset(20, 0),
      pointer: 2,
    );
    expect(taps, 2);
    await fingerA.up();
    await fingerB.up();
    await tester.pumpAndSettle();
    expect(taps, 2);
  });

  test('feuille fermée en pleine partie : rien n’est soumis', () async {
    await startPlaying();
    controller().tap();
    container.dispose();
    ticker.skip(const Duration(seconds: 10));
    await pumpEventQueue();
    expect(service.calls, ['start']);
    expect(ticker.listening, isFalse);
    container = ProviderContainer();
  });

  test('erreur réseau à l’envoi : score non envoyé', () async {
    service.submitError = StateError('réseau');
    await startPlaying();
    ticker.advance(const Duration(seconds: 10));
    await pumpEventQueue();
    expect(game().phase, LockerClickerPhase.submitError);
  });
}

Future<void> _pumpPanel(
  WidgetTester tester,
  LockerClickerGame game, {
  required LockerClickerEntry entry,
}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: ViroTheme.light,
      home: Scaffold(
        body: LockerClickerGamePanel(
          game: game,
          entry: entry,
          myBest: 12,
          onPlay: () {},
          onTargetTap: () {},
        ),
      ),
    ),
  );
}
