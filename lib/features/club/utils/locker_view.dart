import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/utils/locker_scopes.dart';
import 'package:viro_team_v2/models/locker_clicker.dart';
import 'package:viro_team_v2/models/locker_stats.dart';

/// Les 16 trophées du vestiaire.
enum LockerTrophyKey {
  presence,
  absences,
  convocations,
  streak,
  starts,
  bench,
  teamPresence,
  teamAbsence,
  teamWinStreak,
  tribe,
  pillar,

  /// L'éclair : délai médian de réponse croissant.
  quickest,

  /// Le retardataire : délai médian décroissant (piquant seulement).
  slowest,

  /// Le plus accro : temps passé sur l'app (opt-in).
  mostTime,

  /// Le plus fidèle : ouvertures de l'app (opt-in).
  mostOpens,

  /// Le doigt d'or : record du clicker de la saison (lu en direct).
  goldenFinger,
}

/// Trophées d'usage de l'app (opt-in, « Rejoins la course »).
const lockerUsageTrophyKeys = {
  LockerTrophyKey.mostTime,
  LockerTrophyKey.mostOpens,
};

/// Nombre minimal de comptes ayant opté pour classer l'usage (miroir des Functions).
const lockerMinUsageOpted = 2;

/// Convocations minimales sur la période pour être classé (miroir de
/// `LOCKER_MIN_CONVOCATIONS` des Functions).
const lockerMinConvocations = 3;

/// Lignes de l'éclair quand les trophées piquants sont coupés (podium).
const lockerQuickestUnspicyLimit = 3;

/// Une ligne de classement prête à afficher.
class LockerRow {
  const LockerRow({
    required this.id,
    required this.name,
    required this.value,
    required this.isMe,
    this.photoUrl,
    this.rank,
    this.leadSec,
    this.unanswered,
  });

  /// Id de fiche (trophées de joueurs) ou d'équipe (trophées d'équipes).
  final String id;
  final String name;
  final String? photoUrl;
  final int value;

  /// `null` : hors classement (pas assez de convocations).
  final int? rank;
  final bool isMe;

  /// Réactivité seulement : avance moyenne de la réponse avant l'événement (s).
  final int? leadSec;

  /// Retardataire seulement : convocations sans réponse (piquant activé).
  final int? unanswered;
}

/// Un trophée : sa clé et ses lignes, classés d'abord puis non classés.
class LockerTrophy {
  const LockerTrophy({
    required this.key,
    required this.rows,
    this.joinRace = false,
  });

  final LockerTrophyKey key;

  /// Vide pour [joinRace] et pour un doigt d'or encore sans record.
  final List<LockerRow> rows;

  /// Trophée d'usage sans assez de comptes ayant opté : état « Rejoins la
  /// course », entrée vers l'opt-in (aucune ligne).
  final bool joinRace;
}

/// Chiffres de la carte perso du joueur.
class LockerCardData {
  const LockerCardData({
    required this.presencePercent,
    required this.convoked,
    required this.streak,
    required this.bestStreak,
    required this.rank,
    required this.rankedCount,
    this.avgLeadSec,
    this.medianDelaySec,
  });

  final int presencePercent;
  final int convoked;
  final int streak;
  final int bestStreak;

  /// Rang au métronome ; `null` si non classé.
  final int? rank;

  /// Nombre de joueurs classés au métronome.
  final int rankedCount;

  /// Avance moyenne de mes réponses avant l'événement (s) ; `null` sans
  /// réponse mesurée (« Tu réponds en moyenne 2 j 4 h avant »).
  final int? avgLeadSec;

  /// Délai médian de mes réponses après la convocation (s) ; `null` si non
  /// publié (piquant coupé hors podium de l’éclair).
  final int? medianDelaySec;
}

/// Contenu du vestiaire pour un périmètre.
class LockerView {
  const LockerView({
    this.podium,
    this.trophies = const [],
    this.card,
    this.computedAt,
  });

  /// Métronome (équipe) ou équipe la plus assidue (club).
  final LockerTrophy? podium;
  final List<LockerTrophy> trophies;
  final LockerCardData? card;
  final DateTime? computedAt;

  /// Rien à montrer : ni podium, ni trophée, ni carte.
  bool get isEmpty => podium == null && trophies.isEmpty && card == null;
}

/// Assemble la vue du vestiaire de [scope] à partir des documents lus.
///
/// Équipe : [team] (+ [staff] pour titulaires / banc quand le périmètre les
/// montre). Club : [club]. [meId] surligne ma ligne et alimente la carte
/// (seulement si [LockerScope.showsCard] et que je figure dans les joueurs).
/// Un trophée sans ligne classée est omis. Nom absent : repli
/// `AppCopy.clubLocker.unknownPerson` / `unknownTeam`, la ligne est conservée.
///
/// [spicy] `false` (trophées piquants coupés pour l'équipe) masque le fantôme,
/// le retardataire et le roi du banc, réduit l'éclair à son podium et retire
/// les « sans réponse », même si le document de la nuit les contient encore.
///
/// Usage (le plus accro, le plus fidèle) : classés dès [lockerMinUsageOpted]
/// comptes ayant opté ; en dessous, état [LockerTrophy.joinRace] si
/// [canJoinUsageRace] (je peux opter depuis ce périmètre : équipe jouée, pas
/// de vue enfant, pas de compte moins de 15 ans), sinon omis.
///
/// [clickerRecords] : records de la saison en cours (déjà filtrés) ; non
/// `null` → le doigt d'or est présent, même sans record (lignes vides).
LockerView buildLockerView({
  required LockerScope scope,
  TeamLockerStats? team,
  TeamLockerStaffStats? staff,
  ClubLockerStats? club,
  required String? meId,
  bool spicy = true,
  bool canJoinUsageRace = false,
  List<LockerClickerRecordEntry>? clickerRecords,
}) {
  if (scope.kind == LockerScopeKind.club) {
    return _clubView(club, meId);
  }
  return _teamView(
    scope,
    team,
    staff,
    meId,
    spicy: spicy,
    canJoinUsageRace: canJoinUsageRace,
    clickerRecords: clickerRecords,
  );
}

LockerView _teamView(
  LockerScope scope,
  TeamLockerStats? team,
  TeamLockerStaffStats? staff,
  String? meId, {
  required bool spicy,
  required bool canJoinUsageRace,
  required List<LockerClickerRecordEntry>? clickerRecords,
}) {
  if (team == null) return const LockerView();

  LockerTrophy? build(LockerTrophyKey key, List<LockerRankEntry>? entries) =>
      _trophy(key, entries, meId, (id) {
        final player = team.players[id]?.person;
        return (player?.name, player?.photoUrl);
      });

  final podium = build(LockerTrophyKey.presence, team.presence);
  final showLineups = scope.showsLineupTrophies && staff != null;
  final quickest = spicy
      ? team.quickest
      : team.quickest
            .where((entry) => entry.rank != null)
            .take(lockerQuickestUnspicyLimit)
            .toList();
  final usageRanked = team.usageOptedCount >= lockerMinUsageOpted;
  final trophies = [
    if (spicy) build(LockerTrophyKey.absences, team.absences),
    if (spicy)
      _withReactivity(build(LockerTrophyKey.slowest, team.slowest), team, true),
    if (showLineups) build(LockerTrophyKey.starts, staff.starts),
    // Roi du banc : piquant, comme le fantôme et le retardataire.
    if (showLineups && spicy) build(LockerTrophyKey.bench, staff.bench),
    _withReactivity(build(LockerTrophyKey.quickest, quickest), team, spicy),
    build(LockerTrophyKey.convocations, team.convocations),
    build(LockerTrophyKey.streak, team.streak),
    for (final (key, entries) in [
      (LockerTrophyKey.mostTime, team.mostTime),
      (LockerTrophyKey.mostOpens, team.mostOpens),
    ])
      if (usageRanked)
        build(key, entries)
      else if (canJoinUsageRace)
        LockerTrophy(key: key, rows: const [], joinRace: true),
    if (clickerRecords != null) _goldenFinger(clickerRecords, meId),
  ].nonNulls.toList();

  return LockerView(
    podium: podium,
    trophies: trophies,
    card: scope.showsCard ? _card(team, podium, meId) : null,
    computedAt: team.computedAt,
  );
}

/// Complète les lignes d'un trophée de réactivité avec l'avance moyenne et,
/// si [withUnanswered], les « sans réponse » du joueur.
LockerTrophy? _withReactivity(
  LockerTrophy? trophy,
  TeamLockerStats team,
  bool withUnanswered,
) {
  if (trophy == null) return null;
  return LockerTrophy(
    key: trophy.key,
    rows: [
      for (final row in trophy.rows)
        LockerRow(
          id: row.id,
          name: row.name,
          photoUrl: row.photoUrl,
          value: row.value,
          rank: row.rank,
          isMe: row.isMe,
          leadSec: team.players[row.id]?.reactivity?.avgLeadSec,
          unanswered: withUnanswered
              ? team.players[row.id]?.reactivity?.unanswered
              : null,
        ),
    ],
  );
}

/// Le doigt d'or : records de la saison, déjà classés par le modèle.
LockerTrophy _goldenFinger(
  List<LockerClickerRecordEntry> records,
  String? meId,
) {
  final fallback = AppCopy.clubLocker.unknownPerson;
  return LockerTrophy(
    key: LockerTrophyKey.goldenFinger,
    rows: [
      for (final record in records)
        LockerRow(
          id: record.memberId,
          name: record.person.name.trim().isEmpty
              ? fallback
              : record.person.name,
          photoUrl: record.person.photoUrl,
          value: record.best,
          rank: record.rank,
          isMe: record.memberId == meId,
        ),
    ],
  );
}

LockerView _clubView(ClubLockerStats? club, String? meId) {
  if (club == null) return const LockerView();

  LockerTrophy? teams(LockerTrophyKey key, List<LockerRankEntry> entries) =>
      _trophy(
        key,
        entries,
        meId,
        (id) => (club.teamNames[id], null),
        fallbackName: AppCopy.clubLocker.unknownTeam,
      );

  final pillar = _trophy(LockerTrophyKey.pillar, club.pillar, meId, (id) {
    final person = club.people[id]?.person;
    return (person?.name, person?.photoUrl);
  });
  return LockerView(
    podium: teams(LockerTrophyKey.teamPresence, club.teamPresence),
    trophies: [
      teams(LockerTrophyKey.teamWinStreak, club.teamWinStreak),
      teams(LockerTrophyKey.teamAbsence, club.teamAbsence),
      pillar,
      teams(LockerTrophyKey.tribe, club.tribe),
    ].nonNulls.toList(),
    computedAt: club.computedAt,
  );
}

/// Construit un trophée ; `null` si [entries] est absent ou sans ligne classée.
LockerTrophy? _trophy(
  LockerTrophyKey key,
  List<LockerRankEntry>? entries,
  String? meId,
  (String?, String?) Function(String id) identityOf, {
  String? fallbackName,
}) {
  if (entries == null || !entries.any((entry) => entry.rank != null)) {
    return null;
  }
  final fallback = fallbackName ?? AppCopy.clubLocker.unknownPerson;
  return LockerTrophy(
    key: key,
    rows: [
      for (final entry in entries)
        () {
          final (name, photoUrl) = identityOf(entry.memberId);
          return LockerRow(
            id: entry.memberId,
            name: (name == null || name.trim().isEmpty) ? fallback : name,
            photoUrl: photoUrl,
            value: entry.value.round(),
            rank: entry.rank,
            isMe: entry.memberId == meId,
          );
        }(),
    ],
  );
}

LockerCardData? _card(
  TeamLockerStats team,
  LockerTrophy? presence,
  String? meId,
) {
  final me = meId == null ? null : team.players[meId];
  if (me == null) return null;
  final rankedRows =
      presence?.rows.where((row) => row.rank != null) ?? const [];
  final myRow = rankedRows.where((row) => row.isMe).firstOrNull;
  return LockerCardData(
    presencePercent: me.convoked == 0
        ? 0
        : (me.yes * 100 / me.convoked).round(),
    convoked: me.convoked,
    streak: me.streak,
    bestStreak: me.bestStreak,
    rank: myRow?.rank,
    rankedCount: rankedRows.length,
    avgLeadSec: me.reactivity?.avgLeadSec,
    medianDelaySec: me.reactivity?.medianDelaySec,
  );
}

/// Phrase de défi de la carte perso, d'après le classement [presence].
///
/// Priorité : ex aequo, premier, dernier, sinon écart avec le joueur classé
/// juste devant. Chaîne vide si [meId] n'est pas classé.
String lockerChallengeLine({
  required LockerTrophy presence,
  required String meId,
}) {
  final copy = AppCopy.clubLocker;
  final ranked = presence.rows.where((row) => row.rank != null).toList();
  final me = ranked.where((row) => row.id == meId).firstOrNull;
  if (me == null) return '';
  final myRank = me.rank!;

  final tied = ranked
      .where((row) => row.id != meId && row.rank == myRank)
      .firstOrNull;
  if (tied != null) return copy.challengeTie(tied.name);

  final ahead = ranked.where((row) => row.rank! < myRank).toList()
    ..sort((a, b) => b.rank!.compareTo(a.rank!));
  if (ahead.isEmpty) return copy.challengeFirst;

  final closest = ahead.first;
  final isLast = ranked.every((row) => row.rank! <= myRank);
  if (isLast) return copy.challengeLast(closest.name);
  return copy.challengeGap(closest.name, closest.value - me.value);
}
