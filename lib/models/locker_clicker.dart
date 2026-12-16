import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:viro_team_v2/constants/firestore_fields.dart';
import 'package:viro_team_v2/models/locker_stats.dart';
import 'package:viro_team_v2/utils/paris_time.dart';

/// Clicker « Le doigt d'or » (miroir de `functions/src/locker/lockerClicker.ts`
/// et `lockerClickerCallables.ts`). Documents écrits par les Functions
/// seulement ; `fromMap` tolérants : champ absent → valeur vide.

DateTime? _dateOf(Object? raw) => raw is Timestamp ? raw.toDate() : null;

int _intOf(Object? raw) => raw is num ? raw.toInt() : 0;

/// Clé de saison du clicker : date Europe/Paris (`yyyy-mm-dd`) de
/// `clubs/{clubId}.seasonEndDate`, ou `none` sans fin de saison.
String lockerClickerSeasonKey(DateTime? seasonEndDate) =>
    seasonEndDate == null ? 'none' : parisIsoDate(seasonEndDate);

/// Une ligne des records d'équipe, avec son rang « compétition » (1, 1, 3).
class LockerClickerRecordEntry {
  const LockerClickerRecordEntry({
    required this.memberId,
    required this.best,
    required this.person,
    required this.rank,
    this.at,
  });

  final String memberId;

  /// Meilleur score de la saison (taps en 10 s).
  final int best;
  final LockerPerson person;
  final int rank;

  /// Date du record.
  final DateTime? at;
}

/// `lockerStats/{teamId}/clicker/records` : records de saison de l'équipe,
/// lus en direct.
class LockerClickerRecords {
  const LockerClickerRecords({this.seasonKey, this.entries = const []});

  /// Saison des records ; ceux d'une autre clé ne sont plus affichés.
  final String? seasonKey;

  /// Records triés par meilleur score décroissant (puis nom), rangés.
  final List<LockerClickerRecordEntry> entries;

  /// Records de la saison [currentSeasonKey] (voir [lockerClickerSeasonKey]) ;
  /// vide si le document porte une autre saison.
  List<LockerClickerRecordEntry> entriesForSeason(String currentSeasonKey) =>
      seasonKey == currentSeasonKey ? entries : const [];

  /// Lit le document ; `null` si [data] est absent. Les entrées sans meilleur
  /// score positif sont ignorées.
  static LockerClickerRecords? fromMap(Map<String, dynamic>? data) {
    if (data == null) return null;
    final rawEntries = data[FirestoreFields.clickerEntries];
    final scored = <({String id, int best, Map<String, dynamic> raw})>[];
    if (rawEntries is Map) {
      for (final entry in rawEntries.entries) {
        final raw = entry.value;
        if (entry.key is! String || raw is! Map) continue;
        final map = Map<String, dynamic>.from(raw);
        final best = _intOf(map[FirestoreFields.clickerBest]);
        if (best > 0)
          scored.add((id: entry.key as String, best: best, raw: map));
      }
    }
    scored.sort((a, b) {
      final byBest = b.best.compareTo(a.best);
      if (byBest != 0) return byBest;
      final nameA = a.raw[FirestoreFields.name] as String? ?? '';
      final nameB = b.raw[FirestoreFields.name] as String? ?? '';
      return nameA.compareTo(nameB);
    });
    final ranked = <LockerClickerRecordEntry>[];
    for (var index = 0; index < scored.length; index++) {
      final item = scored[index];
      final tied = index > 0 && scored[index - 1].best == item.best;
      ranked.add(
        LockerClickerRecordEntry(
          memberId: item.id,
          best: item.best,
          person: LockerPerson.fromMap(item.raw)!,
          rank: tied ? ranked[index - 1].rank : index + 1,
          at: _dateOf(item.raw[FirestoreFields.clickerAt]),
        ),
      );
    }
    final seasonKey = data[FirestoreFields.clickerSeasonKey];
    return LockerClickerRecords(
      seasonKey: seasonKey is String ? seasonKey : null,
      entries: ranked,
    );
  }
}

/// `lockerClicker/{memberId}` : partie de la semaine et record perso
/// (lisible par son propriétaire seulement).
class LockerClickerState {
  const LockerClickerState({
    this.lastWeek,
    this.gameId,
    this.gameSubmitted = false,
    this.best = 0,
    this.bestAt,
    this.seasonKey,
    this.plays = 0,
  });

  /// Semaine ISO Paris (`YYYY-Www`) de la dernière partie lancée.
  final String? lastWeek;
  final String? gameId;
  final bool gameSubmitted;

  /// Record perso de la saison [seasonKey].
  final int best;
  final DateTime? bestAt;
  final String? seasonKey;

  /// Parties soumises.
  final int plays;

  /// `true` si la partie de la semaine de [now] (lundi 0 h Paris) est consommée.
  bool playedThisWeek(DateTime now) => lastWeek == parisIsoWeekKey(now);

  /// Record perso de la saison [currentSeasonKey] (0 si d'une autre saison).
  int bestForSeason(String currentSeasonKey) =>
      seasonKey == currentSeasonKey ? best : 0;

  /// Lit l'état ; `null` si [data] est absent (jamais joué).
  static LockerClickerState? fromMap(Map<String, dynamic>? data) {
    if (data == null) return null;
    final lastWeek = data[FirestoreFields.clickerLastWeek];
    final gameId = data[FirestoreFields.clickerGameId];
    final seasonKey = data[FirestoreFields.clickerSeasonKey];
    return LockerClickerState(
      lastWeek: lastWeek is String ? lastWeek : null,
      gameId: gameId is String ? gameId : null,
      gameSubmitted: data[FirestoreFields.clickerGameSubmitted] == true,
      best: _intOf(data[FirestoreFields.clickerBest]),
      bestAt: _dateOf(data[FirestoreFields.clickerBestAt]),
      seasonKey: seasonKey is String ? seasonKey : null,
      plays: _intOf(data[FirestoreFields.clickerPlays]),
    );
  }
}

/// Réponse de `submitLockerClicker`.
class LockerClickerSubmitResult {
  const LockerClickerSubmitResult({
    required this.accepted,
    required this.best,
    this.rank,
  });

  /// `false` : score hors bornes, non retenu (la semaine reste consommée).
  final bool accepted;

  /// Record perso de la saison après la partie.
  final int best;

  /// Rang dans la première équipe jouée ; `null` sans record.
  final int? rank;

  /// Lit la réponse de la callable.
  factory LockerClickerSubmitResult.fromMap(Map<String, dynamic> data) {
    final rank = data[FirestoreFields.rank];
    return LockerClickerSubmitResult(
      accepted: data[FirestoreFields.clickerAccepted] == true,
      best: _intOf(data[FirestoreFields.clickerBest]),
      rank: rank is num ? rank.toInt() : null,
    );
  }
}

/// Raisons de refus des callables du clicker (`details.reason`).
enum LockerClickerRefusal {
  notAPlayer('not_a_player'),
  alreadyPlayed('already_played'),
  unknownGame('unknown_game'),
  alreadySubmitted('already_submitted');

  const LockerClickerRefusal(this.code);

  /// Valeur de `details.reason` côté Functions.
  final String code;

  /// Refus correspondant à [code] ; `null` si inconnu.
  static LockerClickerRefusal? fromCode(Object? code) {
    for (final refusal in values) {
      if (refusal.code == code) return refusal;
    }
    return null;
  }
}

/// Refus métier d'une callable du clicker.
class LockerClickerRefusedException implements Exception {
  const LockerClickerRefusedException(this.refusal);

  final LockerClickerRefusal refusal;

  @override
  String toString() => 'LockerClickerRefusedException(${refusal.code})';
}
