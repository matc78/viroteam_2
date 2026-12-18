import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_audience_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_detail_providers.dart';
import 'package:viro_team_v2/features/teams/providers/team_providers.dart';
import 'package:viro_team_v2/models/locker_clicker.dart';
import 'package:viro_team_v2/providers/service_providers.dart';

/// Durée d'une partie du doigt d'or, en secondes.
const int lockerClickerGameSeconds = 10;

/// Durée d'une partie du doigt d'or.
const Duration lockerClickerGameDuration = Duration(
  seconds: lockerClickerGameSeconds,
);

/// Secondes du compte à rebours avant la partie (3-2-1).
const int lockerClickerCountdownSeconds = 3;

/// Pas du chrono (affichage du compte à rebours et du temps restant).
const Duration lockerClickerTickInterval = Duration(milliseconds: 50);

/// Chrono d'une partie : temps écoulé monotone ([Stopwatch], insensible aux
/// changements d'heure) et battement régulier pour l'affichage. Remplacé
/// par un chrono factice dans les tests.
class LockerClickerTicker {
  final Stopwatch _stopwatch = Stopwatch();
  Timer? _timer;

  /// Temps écoulé depuis le dernier [restart].
  Duration get elapsed => _stopwatch.elapsed;

  /// Remet le temps écoulé à zéro et le fait courir.
  void restart() {
    _stopwatch
      ..reset()
      ..start();
  }

  /// Appelle [onTick] à chaque [lockerClickerTickInterval] jusqu'à [stop].
  void listen(void Function() onTick) {
    _timer?.cancel();
    _timer = Timer.periodic(lockerClickerTickInterval, (_) => onTick());
  }

  /// Arrête le battement et le temps écoulé.
  void stop() {
    _timer?.cancel();
    _timer = null;
    _stopwatch.stop();
  }
}

/// Fabrique du chrono d'une partie (surchargée dans les tests).
final lockerClickerTickerFactoryProvider =
    Provider<LockerClickerTicker Function()>((ref) => LockerClickerTicker.new);

/// Étapes d'une partie.
enum LockerClickerPhase {
  /// Avant la partie (ou partie fermée sans être lancée).
  ready,

  /// `startLockerClicker` en cours (la semaine se consomme ici).
  starting,

  /// La semaine est déjà consommée : « Prochaine partie lundi ».
  alreadyPlayed,

  /// Le serveur refuse : le compte n'est joueur d'aucune équipe du club.
  notAPlayer,

  /// Lancement impossible (réseau) : on peut réessayer.
  startError,

  /// Compte à rebours 3-2-1.
  countdown,

  /// 10 s de taps.
  playing,

  /// `submitLockerClicker` en cours.
  submitting,

  /// Score retenu : score, record, rang.
  result,

  /// Score hors bornes : « Score non retenu ».
  refused,

  /// Score non envoyé (réseau, refus) ; la semaine reste consommée.
  submitError,
}

/// État d'une partie, rendu tel quel par la feuille du jeu.
class LockerClickerGame {
  const LockerClickerGame({
    this.phase = LockerClickerPhase.ready,
    this.countdown = lockerClickerCountdownSeconds,
    this.secondsLeft = lockerClickerGameSeconds,
    this.taps = 0,
    this.result,
    this.newRecord = false,
  });

  final LockerClickerPhase phase;

  /// Chiffre affiché pendant le compte à rebours (3, 2, 1).
  final int countdown;

  /// Secondes restantes (arrondi supérieur) pendant la partie.
  final int secondsLeft;

  /// Taps comptés pendant la partie.
  final int taps;

  /// Réponse du serveur (phases [LockerClickerPhase.result] et `refused`).
  final LockerClickerSubmitResult? result;

  /// Le record perso de la saison progresse avec cette partie.
  final bool newRecord;

  /// `true` pendant le compte à rebours, la partie ou l'envoi du score.
  bool get inProgress =>
      phase == LockerClickerPhase.starting ||
      phase == LockerClickerPhase.countdown ||
      phase == LockerClickerPhase.playing ||
      phase == LockerClickerPhase.submitting;

  LockerClickerGame _copyWith({
    LockerClickerPhase? phase,
    int? countdown,
    int? secondsLeft,
    int? taps,
    LockerClickerSubmitResult? result,
    bool? newRecord,
  }) => LockerClickerGame(
    phase: phase ?? this.phase,
    countdown: countdown ?? this.countdown,
    secondsLeft: secondsLeft ?? this.secondsLeft,
    taps: taps ?? this.taps,
    result: result ?? this.result,
    newRecord: newRecord ?? this.newRecord,
  );
}

/// Contrôleur d'une partie du doigt d'or dans le club [clubId] : `start`
/// avant le compte à rebours (la semaine est consommée côté serveur même si
/// la partie est abandonnée), compte à rebours, 10 s de taps mesurées au
/// chrono monotone, puis `submit`. Fermer la feuille détruit le contrôleur :
/// la partie est perdue, rien n'est soumis.
class LockerClickerController extends Notifier<LockerClickerGame> {
  LockerClickerController(this.clubId);

  final String clubId;

  LockerClickerTicker? _ticker;
  String? _gameId;
  String? _teamId;
  int _previousBest = 0;

  @override
  LockerClickerGame build() {
    ref.onDispose(() => _ticker?.stop());
    return const LockerClickerGame();
  }

  /// Lance la partie ; [previousBest] = record perso de la saison avant la
  /// partie (pour « Nouveau record ! ») ; [teamId] = équipe de la feuille,
  /// où le serveur calcule le rang renvoyé. Sans effet si une partie tourne.
  Future<void> play({required int previousBest, String? teamId}) async {
    if (state.inProgress) return;
    _previousBest = previousBest;
    _teamId = teamId;
    state = const LockerClickerGame(phase: LockerClickerPhase.starting);
    try {
      _gameId = await ref.read(lockerClickerServiceProvider).start(clubId);
    } on LockerClickerRefusedException catch (error) {
      if (!ref.mounted) return;
      state = LockerClickerGame(
        phase: error.refusal == LockerClickerRefusal.notAPlayer
            ? LockerClickerPhase.notAPlayer
            : LockerClickerPhase.alreadyPlayed,
      );
      return;
    } catch (_) {
      if (!ref.mounted) return;
      state = const LockerClickerGame(phase: LockerClickerPhase.startError);
      return;
    }
    if (!ref.mounted) return;
    final ticker = _ticker ??= ref.read(lockerClickerTickerFactoryProvider)();
    state = const LockerClickerGame(phase: LockerClickerPhase.countdown);
    ticker
      ..restart()
      ..listen(_onTick);
  }

  /// Un tap sur la cible : compté seulement pendant les 10 s de partie.
  void tap() {
    final ticker = _ticker;
    if (state.phase != LockerClickerPhase.playing || ticker == null) return;
    if (ticker.elapsed >= lockerClickerGameDuration) {
      unawaited(_finish());
      return;
    }
    state = state._copyWith(taps: state.taps + 1);
  }

  void _onTick() {
    final ticker = _ticker;
    if (ticker == null) return;
    final elapsed = ticker.elapsed;
    switch (state.phase) {
      case LockerClickerPhase.countdown:
        const countdown = Duration(seconds: lockerClickerCountdownSeconds);
        if (elapsed >= countdown) {
          ticker.restart();
          state = state._copyWith(
            phase: LockerClickerPhase.playing,
            secondsLeft: lockerClickerGameSeconds,
          );
        } else {
          final left = lockerClickerCountdownSeconds - elapsed.inSeconds;
          if (left != state.countdown) state = state._copyWith(countdown: left);
        }
      case LockerClickerPhase.playing:
        if (elapsed >= lockerClickerGameDuration) {
          unawaited(_finish());
        } else {
          final left = _ceilSeconds(lockerClickerGameDuration - elapsed);
          if (left != state.secondsLeft) {
            state = state._copyWith(secondsLeft: left);
          }
        }
      default:
        break;
    }
  }

  /// Fin des 10 s : durée mesurée au chrono monotone, puis envoi du score.
  Future<void> _finish() async {
    final ticker = _ticker;
    final gameId = _gameId;
    if (state.phase != LockerClickerPhase.playing) return;
    if (ticker == null || gameId == null) return;
    final durationMs = ticker.elapsed.inMilliseconds;
    ticker.stop();
    final taps = state.taps;
    state = state._copyWith(
      phase: LockerClickerPhase.submitting,
      secondsLeft: 0,
    );
    try {
      final result = await ref
          .read(lockerClickerServiceProvider)
          .submit(
            clubId: clubId,
            gameId: gameId,
            taps: taps,
            durationMs: durationMs,
            teamId: _teamId,
          );
      if (!ref.mounted) return;
      if (!result.accepted) {
        state = state._copyWith(
          phase: LockerClickerPhase.refused,
          result: result,
        );
        return;
      }
      final newRecord = result.best > _previousBest;
      ref
          .read(clubAnalyticsProvider)
          .trackLockerClickerPlayed(score: taps, personalBest: newRecord);
      state = state._copyWith(
        phase: LockerClickerPhase.result,
        result: result,
        newRecord: newRecord,
      );
    } catch (_) {
      if (!ref.mounted) return;
      state = state._copyWith(phase: LockerClickerPhase.submitError);
    }
  }

  static int _ceilSeconds(Duration duration) =>
      (duration.inMilliseconds + Duration.millisecondsPerSecond - 1) ~/
      Duration.millisecondsPerSecond;
}

/// Partie en cours dans le club (détruite à la fermeture de la feuille).
final lockerClickerControllerProvider = NotifierProvider.autoDispose
    .family<LockerClickerController, LockerClickerGame, String>(
      LockerClickerController.new,
    );

/// Mon état du clicker dans le club (`lockerClicker/{monUid}`) ; `null` si
/// jamais joué ou sans compte.
final lockerClickerMyStateProvider = StreamProvider.autoDispose
    .family<LockerClickerState?, String>((ref, clubId) {
      final uid = ref.watch(firestoreAuthReadyProvider).value?.uid;
      if (uid == null) return Stream.value(null);
      return ref
          .watch(lockerClickerServiceProvider)
          .watchMyState(clubId: clubId, memberId: uid);
    });

/// Mon record de la saison en cours dans le club (clé de saison du club) ;
/// 0 sans record, d'une autre saison, ou tant que le club ou l'état charge.
final lockerClickerMyBestProvider = Provider.autoDispose.family<int, String>((
  ref,
  clubId,
) {
  final club = ref.watch(clubProvider(clubId));
  final myState = ref.watch(lockerClickerMyStateProvider(clubId)).value;
  if (!club.hasValue || myState == null) return 0;
  return myState.bestForSeason(
    lockerClickerSeasonKey(club.value?.seasonEndDate),
  );
});

/// Le compte connecté peut jouer dans le club [clubId] (le serveur revérifie) :
/// vue « Moi » et joueur (sparrings compris) d'au moins une équipe du club.
final lockerClickerCanPlayProvider = Provider.autoDispose.family<bool, String>((
  ref,
  clubId,
) {
  final uid = ref.watch(firestoreAuthReadyProvider).value?.uid;
  if (uid == null) return false;
  if (ref.watch(selectedClubAudienceProvider(clubId))?.isChild ?? false) {
    return false;
  }
  final teams = ref.watch(clubTeamsProvider(clubId)).value ?? const [];
  return teams.any((team) => team.playerIds.contains(uid));
});

/// Ce que la feuille du jeu propose avant une partie.
enum LockerClickerEntry {
  /// Bouton « Jouer ».
  play,

  /// Partie de la semaine déjà consommée : « Prochaine partie lundi ».
  alreadyPlayed,

  /// Classement seul (pas joueur, vue enfant, équipe coachée).
  recordsOnly,

  /// Mon état charge encore.
  loading,
}

/// Entrée de la feuille : [canPlay] (joueur en vue « Moi » sur une équipe
/// jouée), [myState] (`AsyncValue` de mon état) et [now] (semaine ISO Paris).
LockerClickerEntry lockerClickerEntry({
  required bool canPlay,
  required AsyncValue<LockerClickerState?> myState,
  required DateTime now,
}) {
  if (!canPlay) return LockerClickerEntry.recordsOnly;
  if (!myState.hasValue) {
    // Erreur de lecture : le serveur tranchera au lancement.
    return myState.hasError
        ? LockerClickerEntry.play
        : LockerClickerEntry.loading;
  }
  return (myState.value?.playedThisWeek(now) ?? false)
      ? LockerClickerEntry.alreadyPlayed
      : LockerClickerEntry.play;
}
