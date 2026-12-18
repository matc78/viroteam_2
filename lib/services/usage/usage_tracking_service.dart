import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/widgets.dart';
import 'package:viro_team_v2/config/project_config.dart';
import 'package:viro_team_v2/constants/firestore_fields.dart';
import 'package:viro_team_v2/services/usage/usage_session_tracker.dart';
import 'package:viro_team_v2/utils/firestore_instance.dart';
import 'package:viro_team_v2/utils/viro_debug_log.dart';

/// Stockage des compteurs `users/{uid}/usageDays/{yyyymmdd}`.
abstract interface class UsageDayStore {
  /// Compteurs déjà enregistrés pour le jour [dayId] du compte [uid].
  Future<UsageDayCounts> read(String uid, String dayId);

  /// Ajoute [delta] au jour [dayId] (incrément serveur, sans attendre
  /// l'accusé : la file hors ligne de Firestore garde l'écriture).
  void increment(String uid, String dayId, UsageDayCounts delta);
}

/// [UsageDayStore] Firestore (`appFirestore`) : `set` fusionné avec
/// `FieldValue.increment` sur `seconds` et `opens`, seules clés autorisées.
class FirestoreUsageDayStore implements UsageDayStore {
  FirestoreUsageDayStore({FirebaseFirestore? firestore})
    : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  DocumentReference<Map<String, dynamic>> _day(String uid, String dayId) =>
      (_firestore ?? appFirestore)
          .collection(ProjectConfig.usersCollection)
          .doc(uid)
          .collection(ProjectConfig.usageDaysSubcollection)
          .doc(dayId);

  @override
  Future<UsageDayCounts> read(String uid, String dayId) async {
    final data = (await _day(uid, dayId).get()).data();
    final seconds = data?[FirestoreFields.usageSeconds];
    final opens = data?[FirestoreFields.usageOpens];
    return UsageDayCounts(
      seconds: seconds is num ? seconds.toInt() : 0,
      opens: opens is num ? opens.toInt() : 0,
    );
  }

  @override
  void increment(String uid, String dayId, UsageDayCounts delta) {
    unawaited(
      _day(uid, dayId)
          .set({
            FirestoreFields.usageSeconds: FieldValue.increment(delta.seconds),
            FirestoreFields.usageOpens: FieldValue.increment(delta.opens),
          }, SetOptions(merge: true))
          .catchError((Object error) {
            ViroDebugLog.warn('usageDays $dayId non écrit : $error');
          }),
    );
  }
}

/// Mesure de l'usage de l'app pour les stats du vestiaire, **seulement** si le
/// compte connecté a opté (`users/{uid}.usageStatsOptIn`) : sans compte ou
/// sans opt-in, rien n'est compté ni écrit. Suit le cycle de vie de l'app
/// ([handleLifecycle]) et le compte ([updateAccount]) ; écrit au passage en
/// arrière-plan et toutes les [checkpointInterval] au premier plan, sans
/// jamais pousser un jour au-delà de [maxDaySeconds] / [maxDayOpens] (bornes
/// des règles).
class UsageTrackingService {
  UsageTrackingService({
    UsageDayStore? store,
    DateTime Function()? clock,
    this.checkpointInterval = const Duration(minutes: 15),
    bool initiallyForeground = true,
  }) : _store = store ?? FirestoreUsageDayStore(),
       _clock = clock ?? DateTime.now,
       _foreground = initiallyForeground;

  /// Plafond d'un jour en secondes (règle `usageDays`).
  static const int maxDaySeconds = 86400;

  /// Plafond d'un jour en ouvertures (règle `usageDays`).
  static const int maxDayOpens = 500;

  /// Écriture périodique au premier plan ; `null` : seulement en arrière-plan.
  final Duration? checkpointInterval;

  final UsageDayStore _store;
  final DateTime Function() _clock;
  final UsageSessionTracker _tracker = UsageSessionTracker();

  /// Compteurs connus par jour pour [_uid] (lus une fois, puis tenus à jour).
  final Map<String, UsageDayCounts> _knownDays = {};

  String? _uid;
  bool _optedIn = false;
  bool _foreground;
  bool _coldStartCounted = false;
  Timer? _timer;
  Future<void> _flushQueue = Future.value();

  /// `true` si l'usage est mesuré (compte connecté ayant opté).
  bool get isTracking => _uid != null && _optedIn;

  /// Suit le compte connecté [uid] (`null` : déconnecté) et son opt-in.
  /// Tout changement arrête la mesure en cours sans écrire l'en-attente (au
  /// plus une tranche périodique perdue) ; la reprise au premier plan compte
  /// l'ouverture du démarrage à froid une seule fois par lancement.
  void updateAccount({required String? uid, required bool optedIn}) {
    if (uid == _uid && optedIn == _optedIn) return;
    _stopSession();
    if (uid != _uid) _knownDays.clear();
    _uid = uid;
    _optedIn = optedIn;
    if (isTracking && _foreground) {
      _tracker.start(_clock(), countOpen: !_coldStartCounted);
      _coldStartCounted = true;
      _startTimer();
    }
  }

  /// Applique un changement d'état du cycle de vie : `resumed` = premier
  /// plan ; `hidden` / `paused` / `detached` = arrière-plan (écriture) ;
  /// `inactive` (centre de contrôle, appel entrant…) ne change rien.
  void handleLifecycle(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        if (_foreground) return;
        _foreground = true;
        if (!isTracking) return;
        _tracker.foreground(_clock());
        _coldStartCounted = true;
        _startTimer();
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        if (!_foreground) return;
        _foreground = false;
        if (!isTracking) return;
        _tracker.background(_clock());
        _stopTimer();
        unawaited(flush());
      case AppLifecycleState.inactive:
        return;
    }
  }

  /// Écrit les compteurs en attente (bornés par jour). Les écritures sont
  /// sérialisées ; sans opt-in, l'en-attente est jetée.
  Future<void> flush() {
    _flushQueue = _flushQueue.then((_) => _flushPending()).catchError((
      Object error,
    ) {
      ViroDebugLog.warn('Usage non écrit : $error');
    });
    return _flushQueue;
  }

  /// Arrête la minuterie d'écriture périodique.
  void dispose() => _stopTimer();

  Future<void> _flushPending() async {
    final uid = _uid;
    final pending = _tracker.takePending();
    if (uid == null || !isTracking || pending.isEmpty) return;
    for (final MapEntry(key: dayId, value: counts) in pending.entries) {
      final known = _knownDays[dayId] ?? await _readKnown(uid, dayId);
      // Compte ou opt-in changé pendant la lecture : rien n'est écrit.
      if (_uid != uid || !isTracking) return;
      final delta = UsageDayCounts(
        seconds: _room(counts.seconds, known.seconds, maxDaySeconds),
        opens: _room(counts.opens, known.opens, maxDayOpens),
      );
      _knownDays[dayId] = known + delta;
      if (!delta.isEmpty) _store.increment(uid, dayId, delta);
    }
  }

  Future<UsageDayCounts> _readKnown(String uid, String dayId) async {
    try {
      return await _store.read(uid, dayId);
    } catch (error) {
      // Lecture impossible : on part de zéro (au pire, la règle refuse).
      ViroDebugLog.warn('usageDays $dayId illisible : $error');
      return const UsageDayCounts();
    }
  }

  static int _room(int wanted, int known, int cap) {
    final room = cap - known;
    if (room <= 0) return 0;
    return wanted < room ? wanted : room;
  }

  void _stopSession() {
    _stopTimer();
    _tracker.reset();
  }

  void _startTimer() {
    final interval = checkpointInterval;
    if (interval == null || _timer != null) return;
    _timer = Timer.periodic(interval, (_) {
      if (!isTracking || !_foreground) return;
      _tracker.checkpoint(_clock());
      unawaited(flush());
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }
}
