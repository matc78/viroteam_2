import 'package:viro_team_v2/features/club/utils/locker_view.dart';

/// Trophées « piquants » : jamais en tête d'affiche avant un trophée de
/// fierté (ils n'arrivent dans la vue que si le coach les a activés).
const lockerSpicyTrophyKeys = {
  LockerTrophyKey.absences,
  LockerTrophyKey.slowest,
  LockerTrophyKey.bench,
  LockerTrophyKey.teamAbsence,
};

/// Trophées du périmètre Club tenus par une équipe (pas une personne).
const lockerTeamTrophyKeys = {
  LockerTrophyKey.teamPresence,
  LockerTrophyKey.teamAbsence,
  LockerTrophyKey.teamWinStreak,
  LockerTrophyKey.tribe,
};

/// Une tête d'affiche de la fiche club : un trophée et son détenteur (ou
/// ses détenteurs, en cas d'égalité en tête).
class LockerHeadliner {
  const LockerHeadliner({
    required this.key,
    required this.row,
    required this.isTeam,
    this.coHolders = const [],
  });

  final LockerTrophyKey key;

  /// Détenteur : première ligne classée du trophée.
  final LockerRow row;

  /// Détenteur = une équipe (périmètre Club), pas une personne.
  final bool isTeam;

  /// Ex aequo de [row] (même rang), dans l'ordre du classement.
  final List<LockerRow> coHolders;

  /// Tous les détenteurs : [row] puis ses ex aequo.
  List<LockerRow> get holders => [row, ...coHolders];

  /// Plusieurs détenteurs à égalité en tête.
  bool get isTie => coHolders.isNotEmpty;
}

/// Têtes d'affiche de [view] : le podium puis les trophées dans leur ordre,
/// les piquants après tous les autres ; tous, ou au plus [max]. Un trophée
/// sans ligne classée (dont « Rejoins la course ») est sauté ; les lignes
/// au même rang que le détenteur deviennent ses ex aequo.
List<LockerHeadliner> selectHeadliners(LockerView view, {int? max}) {
  final ordered = [?view.podium, ...view.trophies];
  final proud = <LockerHeadliner>[];
  final spicy = <LockerHeadliner>[];
  for (final trophy in ordered) {
    if (trophy.joinRace) continue;
    final holder = trophy.rows.where((row) => row.rank != null).firstOrNull;
    if (holder == null) continue;
    final headliner = LockerHeadliner(
      key: trophy.key,
      row: holder,
      isTeam: lockerTeamTrophyKeys.contains(trophy.key),
      coHolders: [
        for (final row in trophy.rows)
          if (!identical(row, holder) && row.rank == holder.rank) row,
      ],
    );
    (lockerSpicyTrophyKeys.contains(trophy.key) ? spicy : proud).add(headliner);
  }
  final all = [...proud, ...spicy];
  return max == null ? all : all.take(max).toList();
}
