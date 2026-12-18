import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:viro_team_v2/constants/firestore_fields.dart';

/// Stats de vestiaire, calculées chaque nuit par les Functions (miroir de
/// `functions/src/locker/lockerTypes.ts`). Lecture seule côté app ; tous les
/// `fromMap` sont tolérants : champ absent → valeur vide, document absent → `null`.

DateTime? _dateOf(Object? raw) => raw is Timestamp ? raw.toDate() : null;

Map<String, dynamic>? _mapOf(Object? raw) =>
    raw is Map ? Map<String, dynamic>.from(raw) : null;

int _intOf(Object? raw) => raw is num ? raw.toInt() : 0;

int? _optionalIntOf(Object? raw) => raw is num ? raw.toInt() : null;

List<LockerRankEntry> _rankList(Object? raw) => raw is List
    ? [for (final item in raw) ?LockerRankEntry.fromMap(_mapOf(item))]
    : const [];

/// Une ligne de classement. [memberId] porte l'id d'équipe dans les
/// classements d'équipes du club ; [rank] est `null` hors classement.
class LockerRankEntry {
  const LockerRankEntry({
    required this.memberId,
    required this.value,
    this.rank,
  });

  final String memberId;
  final num value;
  final int? rank;

  /// Lit une ligne ; `null` si [data] est absent ou sans identifiant.
  static LockerRankEntry? fromMap(Map<String, dynamic>? data) {
    final memberId = data?[FirestoreFields.memberId];
    if (data == null || memberId is! String) return null;
    final value = data[FirestoreFields.value];
    final rank = data[FirestoreFields.rank];
    return LockerRankEntry(
      memberId: memberId,
      value: value is num ? value : 0,
      rank: rank is num ? rank.toInt() : null,
    );
  }
}

/// Nom et photo d'un joueur, copiés sur le document de stats.
class LockerPerson {
  const LockerPerson({required this.name, this.photoUrl});

  final String name;
  final String? photoUrl;

  /// Lit une personne ; `null` si [data] est absent.
  static LockerPerson? fromMap(Map<String, dynamic>? data) {
    if (data == null) return null;
    return LockerPerson(
      name: data[FirestoreFields.name] as String? ?? '',
      photoUrl: data[FirestoreFields.photoUrl] as String?,
    );
  }
}

/// Réactivité d'un joueur aux convocations (`players.<id>.reactivity`).
class LockerReactivity {
  const LockerReactivity({
    this.medianDelaySec,
    this.avgLeadSec,
    this.unanswered,
  });

  /// Délai médian convocation → première réponse (s) ; absent quand les
  /// trophées piquants sont coupés.
  final int? medianDelaySec;

  /// Avance moyenne de la réponse avant l'événement (s) ; `null` sans réponse.
  final int? avgLeadSec;

  /// Convocations restées sans réponse ; absent quand le piquant est coupé.
  final int? unanswered;

  /// Lit la réactivité ; `null` si [data] est absent.
  static LockerReactivity? fromMap(Map<String, dynamic>? data) {
    if (data == null) return null;
    return LockerReactivity(
      medianDelaySec: _optionalIntOf(data[FirestoreFields.medianDelaySec]),
      avgLeadSec: _optionalIntOf(data[FirestoreFields.avgLeadSec]),
      unanswered: _optionalIntOf(data[FirestoreFields.unanswered]),
    );
  }
}

/// Usage de l'app cumulé sur la fenêtre (`players.<id>.usage`, opt-in seulement).
class LockerUsage {
  const LockerUsage({required this.seconds, required this.opens});

  final int seconds;
  final int opens;

  /// Lit l'usage ; `null` si [data] est absent.
  static LockerUsage? fromMap(Map<String, dynamic>? data) {
    if (data == null) return null;
    return LockerUsage(
      seconds: _intOf(data[FirestoreFields.usageSeconds]),
      opens: _intOf(data[FirestoreFields.usageOpens]),
    );
  }
}

/// Stats individuelles d'un joueur sur la fenêtre glissante.
class LockerPlayerStats {
  const LockerPlayerStats({
    required this.person,
    required this.convoked,
    required this.yes,
    required this.streak,
    required this.bestStreak,
    this.absences,
    this.reactivity,
    this.usage,
  });

  final LockerPerson person;
  final int convoked;
  final int yes;
  final int streak;
  final int bestStreak;

  /// Absent quand les trophées piquants de l'équipe sont désactivés.
  final int? absences;

  /// Absent sans convocation mesurable.
  final LockerReactivity? reactivity;

  /// Absent si le compte n'a pas opté pour les stats d'usage.
  final LockerUsage? usage;

  /// Lit les stats d'un joueur ; `null` si [data] est absent.
  static LockerPlayerStats? fromMap(Map<String, dynamic>? data) {
    if (data == null) return null;
    final absences = data[FirestoreFields.absences];
    return LockerPlayerStats(
      person: LockerPerson.fromMap(data)!,
      convoked: _intOf(data[FirestoreFields.convoked]),
      yes: _intOf(data[FirestoreFields.yes]),
      streak: _intOf(data[FirestoreFields.streak]),
      bestStreak: _intOf(data[FirestoreFields.bestStreak]),
      absences: absences is num ? absences.toInt() : null,
      reactivity: LockerReactivity.fromMap(
        _mapOf(data[FirestoreFields.reactivity]),
      ),
      usage: LockerUsage.fromMap(_mapOf(data[FirestoreFields.usage])),
    );
  }
}

/// `lockerStats/{teamId}` : stats publiques d'une équipe (lisibles par ses membres).
class TeamLockerStats {
  const TeamLockerStats({
    required this.teamId,
    this.windowStart,
    this.windowEnd,
    this.computedAt,
    this.players = const {},
    this.presence = const [],
    this.convocations = const [],
    this.streak = const [],
    this.absences,
    this.quickest = const [],
    this.slowest,
    this.mostTime = const [],
    this.mostOpens = const [],
    this.usageOptedCount = 0,
    this.winStreak,
  });

  final String teamId;
  final DateTime? windowStart;
  final DateTime? windowEnd;

  /// Horodatage serveur du calcul.
  final DateTime? computedAt;

  /// Joueurs par id de fiche.
  final Map<String, LockerPlayerStats> players;
  final List<LockerRankEntry> presence;
  final List<LockerRankEntry> convocations;
  final List<LockerRankEntry> streak;

  /// `null` quand les trophées piquants sont désactivés.
  final List<LockerRankEntry>? absences;

  /// L'éclair : délai médian croissant (podium seul quand le piquant est coupé).
  final List<LockerRankEntry> quickest;

  /// Le retardataire : `null` quand les trophées piquants sont coupés.
  final List<LockerRankEntry>? slowest;

  /// Le plus accro (secondes cumulées) ; comptes ayant opté seulement.
  final List<LockerRankEntry> mostTime;

  /// Le plus fidèle (ouvertures cumulées) ; comptes ayant opté seulement.
  final List<LockerRankEntry> mostOpens;

  /// Membres classables de l'équipe ayant opté pour l'usage.
  final int usageOptedCount;

  /// Série de victoires en cours sur la saison (`summary.winStreak`) ;
  /// `null` sans match noté ou avant le premier calcul qui l'écrit.
  final int? winStreak;

  /// Lit le document d'équipe ; `null` si [data] est absent.
  static TeamLockerStats? fromMap(Map<String, dynamic>? data) {
    if (data == null) return null;
    final trophies = _mapOf(data[FirestoreFields.trophies]) ?? const {};
    final rawPlayers = _mapOf(data[FirestoreFields.players]) ?? const {};
    return TeamLockerStats(
      teamId: data[FirestoreFields.teamId] as String? ?? '',
      windowStart: _dateOf(data[FirestoreFields.windowStart]),
      windowEnd: _dateOf(data[FirestoreFields.windowEnd]),
      computedAt: _dateOf(data[FirestoreFields.computedAt]),
      players: {
        for (final entry in rawPlayers.entries)
          entry.key: ?LockerPlayerStats.fromMap(_mapOf(entry.value)),
      },
      presence: _rankList(trophies[FirestoreFields.presence]),
      convocations: _rankList(trophies[FirestoreFields.convocations]),
      streak: _rankList(trophies[FirestoreFields.streak]),
      absences: trophies[FirestoreFields.absences] == null
          ? null
          : _rankList(trophies[FirestoreFields.absences]),
      quickest: _rankList(trophies[FirestoreFields.quickest]),
      slowest: trophies[FirestoreFields.slowest] == null
          ? null
          : _rankList(trophies[FirestoreFields.slowest]),
      mostTime: _rankList(trophies[FirestoreFields.mostTime]),
      mostOpens: _rankList(trophies[FirestoreFields.mostOpens]),
      usageOptedCount: _intOf(data[FirestoreFields.usageOptedCount]),
      winStreak: switch (_mapOf(data[FirestoreFields.summary])
          ?[FirestoreFields.winStreak]) {
        final num value => value.toInt(),
        _ => null,
      },
    );
  }
}

/// `lockerStats/{teamId}/staff/lineups` : trophées de composition (coachs et admins).
class TeamLockerStaffStats {
  const TeamLockerStaffStats({
    required this.teamId,
    this.computedAt,
    this.starts = const [],
    this.bench = const [],
  });

  final String teamId;
  final DateTime? computedAt;

  /// Titularisations.
  final List<LockerRankEntry> starts;

  /// Passages sur le banc.
  final List<LockerRankEntry> bench;

  /// Lit le document staff ; `null` si [data] est absent.
  static TeamLockerStaffStats? fromMap(Map<String, dynamic>? data) {
    if (data == null) return null;
    return TeamLockerStaffStats(
      teamId: data[FirestoreFields.teamId] as String? ?? '',
      computedAt: _dateOf(data[FirestoreFields.computedAt]),
      starts: _rankList(data[FirestoreFields.starts]),
      bench: _rankList(data[FirestoreFields.bench]),
    );
  }
}

/// Personne du classement club : identité + nom de son équipe.
class ClubLockerPerson {
  const ClubLockerPerson({required this.person, required this.teamName});

  final LockerPerson person;
  final String teamName;
}

/// `lockerStats/_club` : trophées du club (lisibles par qui voit tout le club).
class ClubLockerStats {
  const ClubLockerStats({
    this.windowStart,
    this.windowEnd,
    this.computedAt,
    this.teamNames = const {},
    this.people = const {},
    this.teamPresence = const [],
    this.teamAbsence = const [],
    this.teamWinStreak = const [],
    this.tribe = const [],
    this.pillar = const [],
  });

  final DateTime? windowStart;
  final DateTime? windowEnd;
  final DateTime? computedAt;

  /// Nom de chaque équipe, par id d'équipe.
  final Map<String, String> teamNames;

  /// Personnes citées dans les classements, par id de fiche.
  final Map<String, ClubLockerPerson> people;

  /// Classements d'équipes : `memberId` porte l'id d'équipe.
  final List<LockerRankEntry> teamPresence;
  final List<LockerRankEntry> teamAbsence;
  final List<LockerRankEntry> teamWinStreak;

  /// Classements de personnes.
  final List<LockerRankEntry> tribe;
  final List<LockerRankEntry> pillar;

  /// Lit le document club ; `null` si [data] est absent.
  static ClubLockerStats? fromMap(Map<String, dynamic>? data) {
    if (data == null) return null;
    final trophies = _mapOf(data[FirestoreFields.trophies]) ?? const {};
    final rawTeams = _mapOf(data[FirestoreFields.lockerTeams]) ?? const {};
    final rawPeople = _mapOf(data[FirestoreFields.people]) ?? const {};
    return ClubLockerStats(
      windowStart: _dateOf(data[FirestoreFields.windowStart]),
      windowEnd: _dateOf(data[FirestoreFields.windowEnd]),
      computedAt: _dateOf(data[FirestoreFields.computedAt]),
      teamNames: {
        for (final entry in rawTeams.entries)
          entry.key:
              (_mapOf(entry.value)?[FirestoreFields.name] as String?) ?? '',
      },
      people: {
        for (final entry in rawPeople.entries)
          if (_mapOf(entry.value) case final raw?)
            entry.key: ClubLockerPerson(
              person: LockerPerson.fromMap(raw)!,
              teamName: raw[FirestoreFields.teamName] as String? ?? '',
            ),
      },
      teamPresence: _rankList(trophies[FirestoreFields.teamPresence]),
      teamAbsence: _rankList(trophies[FirestoreFields.teamAbsence]),
      teamWinStreak: _rankList(trophies[FirestoreFields.teamWinStreak]),
      tribe: _rankList(trophies[FirestoreFields.tribe]),
      pillar: _rankList(trophies[FirestoreFields.pillar]),
    );
  }
}
