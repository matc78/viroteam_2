import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/utils/locker_scopes.dart';
import 'package:viro_team_v2/models/locker_stats.dart';

/// Les 11 trophées du vestiaire.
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
}

/// Une ligne de classement prête à afficher.
class LockerRow {
  const LockerRow({
    required this.id,
    required this.name,
    required this.value,
    required this.isMe,
    this.photoUrl,
    this.rank,
  });

  /// Id de fiche (trophées de joueurs) ou d'équipe (trophées d'équipes).
  final String id;
  final String name;
  final String? photoUrl;
  final int value;

  /// `null` : hors classement (pas assez de convocations).
  final int? rank;
  final bool isMe;
}

/// Un trophée : sa clé et ses lignes, classés d'abord puis non classés.
class LockerTrophy {
  const LockerTrophy({required this.key, required this.rows});

  final LockerTrophyKey key;
  final List<LockerRow> rows;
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
  });

  final int presencePercent;
  final int convoked;
  final int streak;
  final int bestStreak;

  /// Rang au métronome ; `null` si non classé.
  final int? rank;

  /// Nombre de joueurs classés au métronome.
  final int rankedCount;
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
/// [showsAbsences] `false` (fantôme coupé pour l'équipe) masque le trophée
/// des absences même si le document de la nuit le contient encore.
LockerView buildLockerView({
  required LockerScope scope,
  TeamLockerStats? team,
  TeamLockerStaffStats? staff,
  ClubLockerStats? club,
  required String? meId,
  bool showsAbsences = true,
}) {
  if (scope.kind == LockerScopeKind.club) {
    return _clubView(club, meId);
  }
  return _teamView(scope, team, staff, meId, showsAbsences: showsAbsences);
}

LockerView _teamView(
  LockerScope scope,
  TeamLockerStats? team,
  TeamLockerStaffStats? staff,
  String? meId, {
  required bool showsAbsences,
}) {
  if (team == null) return const LockerView();

  LockerTrophy? build(LockerTrophyKey key, List<LockerRankEntry>? entries) =>
      _trophy(key, entries, meId, (id) {
        final player = team.players[id]?.person;
        return (player?.name, player?.photoUrl);
      });

  final podium = build(LockerTrophyKey.presence, team.presence);
  final showLineups = scope.showsLineupTrophies && staff != null;
  final trophies = [
    if (showsAbsences) build(LockerTrophyKey.absences, team.absences),
    if (showLineups) build(LockerTrophyKey.starts, staff.starts),
    if (showLineups) build(LockerTrophyKey.bench, staff.bench),
    build(LockerTrophyKey.convocations, team.convocations),
    build(LockerTrophyKey.streak, team.streak),
  ].nonNulls.toList();

  return LockerView(
    podium: podium,
    trophies: trophies,
    card: scope.showsCard ? _card(team, podium, meId) : null,
    computedAt: team.computedAt,
  );
}

LockerView _clubView(ClubLockerStats? club, String? meId) {
  if (club == null) return const LockerView();

  LockerTrophy? teams(LockerTrophyKey key, List<LockerRankEntry> entries) =>
      _trophy(key, entries, meId, (id) => (club.teamNames[id], null),
          fallbackName: AppCopy.clubLocker.unknownTeam);

  final pillar = _trophy(
    LockerTrophyKey.pillar,
    club.pillar,
    meId,
    (id) {
      final person = club.people[id]?.person;
      return (person?.name, person?.photoUrl);
    },
  );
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
  final rankedRows = presence?.rows.where((row) => row.rank != null) ?? const [];
  final myRow = rankedRows.where((row) => row.isMe).firstOrNull;
  return LockerCardData(
    presencePercent:
        me.convoked == 0 ? 0 : (me.yes * 100 / me.convoked).round(),
    convoked: me.convoked,
    streak: me.streak,
    bestStreak: me.bestStreak,
    rank: myRow?.rank,
    rankedCount: rankedRows.length,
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
