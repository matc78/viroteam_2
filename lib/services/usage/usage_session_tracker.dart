import 'package:viro_team_v2/utils/paris_time.dart';

/// Compteurs d'usage d'un jour (`users/{uid}/usageDays/{yyyymmdd}`).
class UsageDayCounts {
  const UsageDayCounts({this.seconds = 0, this.opens = 0});

  final int seconds;
  final int opens;

  /// `true` si rien n'est compté.
  bool get isEmpty => seconds == 0 && opens == 0;

  /// Somme de deux compteurs.
  UsageDayCounts operator +(UsageDayCounts other) => UsageDayCounts(
    seconds: seconds + other.seconds,
    opens: opens + other.opens,
  );

  @override
  bool operator ==(Object other) =>
      other is UsageDayCounts &&
      other.seconds == seconds &&
      other.opens == opens;

  @override
  int get hashCode => Object.hash(seconds, opens);

  @override
  String toString() => 'UsageDayCounts($seconds s, $opens ouvertures)';
}

/// Logique pure des sessions d'usage (horloge fournie par l'appelant) :
/// une **ouverture** = démarrage, ou retour au premier plan après au moins
/// [openGap] en arrière-plan ; le **temps** = durée au premier plan, chaque
/// session (passage au premier plan → arrière-plan) comptée au plus
/// [maxSession]. Les compteurs s'accumulent par jour Europe/Paris (jour du
/// début de chaque tranche) jusqu'à [takePending].
class UsageSessionTracker {
  /// Arrière-plan minimal pour qu'un retour compte comme une ouverture.
  static const Duration openGap = Duration(seconds: 30);

  /// Plafond d'une session (un écran oublié ouvert ne compte pas des heures).
  static const Duration maxSession = Duration(hours: 2);

  /// Début de la tranche en cours (depuis le premier plan ou le dernier
  /// [checkpoint]) ; `null` en arrière-plan ou à l'arrêt.
  DateTime? _sliceStart;

  /// Secondes déjà comptées dans la session en cours (plafond).
  int _sessionSeconds = 0;

  /// Passage en arrière-plan ; `null` si jamais passé en arrière-plan.
  DateTime? _backgroundSince;

  final Map<String, UsageDayCounts> _pending = {};

  /// `true` si une session est en cours (premier plan).
  bool get inForeground => _sliceStart != null;

  /// Commence une session au premier plan à [now] ; [countOpen] compte une
  /// ouverture (démarrage à froid).
  void start(DateTime now, {required bool countOpen}) {
    _beginSession(now);
    if (countOpen) _add(now, const UsageDayCounts(opens: 1));
  }

  /// Retour au premier plan à [now] : ouverture si l'arrière-plan a duré au
  /// moins [openGap] (ou si l'app n'était pas suivie avant). Sans effet si
  /// une session est déjà en cours.
  void foreground(DateTime now) {
    if (inForeground) return;
    final since = _backgroundSince;
    final isOpen = since == null || now.difference(since) >= openGap;
    _beginSession(now);
    if (isOpen) _add(now, const UsageDayCounts(opens: 1));
  }

  /// Passage en arrière-plan à [now] : clôt la session en cours.
  void background(DateTime now) {
    if (!inForeground) return;
    _closeSlice(now);
    _sliceStart = null;
    _backgroundSince = now;
  }

  /// Compte la session en cours jusqu'à [now] sans la clore (écriture
  /// périodique) ; le plafond reste celui de la session entière.
  void checkpoint(DateTime now) {
    if (!inForeground) return;
    final sliceStart = _sliceStart!;
    // Le reste sous la seconde reste dans la tranche suivante.
    _sliceStart = sliceStart.add(Duration(seconds: _closeSlice(now)));
  }

  /// Arrête le suivi sans rien compter de plus et oublie l'en-attente.
  void reset() {
    _sliceStart = null;
    _sessionSeconds = 0;
    _backgroundSince = null;
    _pending.clear();
  }

  /// Compteurs accumulés depuis le dernier appel, par jour `yyyymmdd` ; vide
  /// l'en-attente.
  Map<String, UsageDayCounts> takePending() {
    final pending = Map<String, UsageDayCounts>.of(_pending);
    _pending.clear();
    return pending;
  }

  void _beginSession(DateTime now) {
    _sliceStart = now;
    _sessionSeconds = 0;
  }

  /// Compte la tranche en cours jusqu'à [now] ; retourne sa durée écoulée
  /// en secondes entières (avant plafond).
  int _closeSlice(DateTime now) {
    final sliceStart = _sliceStart!;
    final elapsed = now.difference(sliceStart).inSeconds;
    final room = maxSession.inSeconds - _sessionSeconds;
    final counted = elapsed.clamp(0, room < 0 ? 0 : room);
    _sessionSeconds += counted;
    if (counted > 0) _add(sliceStart, UsageDayCounts(seconds: counted));
    return elapsed < 0 ? 0 : elapsed;
  }

  void _add(DateTime at, UsageDayCounts counts) {
    final dayId = parisDayId(at);
    _pending[dayId] = (_pending[dayId] ?? const UsageDayCounts()) + counts;
  }
}
