import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/match_lineup.dart';

/// Statut d'un joueur pour l'affichage / le tri d'une compo de match.
enum LineupPlayerStatus {
  /// RSVP oui.
  present,

  /// RSVP peut-être.
  maybe,

  /// Convoqué sans réponse.
  unanswered,

  /// RSVP non.
  absent,

  /// Hors convocation (absent de [ClubEvent.teamMemberIds] ou exclu).
  notConvoked,
}

/// Destination d'un placement : zone, libéro ou banc.
sealed class LineupSpot {
  const LineupSpot();
}

/// Une case du terrain : zone 1..6 au volley, poste 1..N de la formation
/// ailleurs.
final class ZoneSpot extends LineupSpot {
  const ZoneSpot(this.zone);

  /// Numéro de case.
  final int zone;
}

/// Case libéro.
final class LiberoSpot extends LineupSpot {
  const LiberoSpot();
}

/// Retrait vers le banc (hors terrain).
final class BenchSpot extends LineupSpot {
  const BenchSpot();
}

/// Statut de [memberId] pour [event] : non convoqué, sinon selon le RSVP.
LineupPlayerStatus lineupPlayerStatus(ClubEvent event, String memberId) {
  if (!event.teamMemberIds.contains(memberId) ||
      event.excludedMemberIds.contains(memberId)) {
    return LineupPlayerStatus.notConvoked;
  }
  return switch (event.rsvpStatusForUser(memberId)) {
    RsvpStatus.yes => LineupPlayerStatus.present,
    RsvpStatus.maybe => LineupPlayerStatus.maybe,
    RsvpStatus.none => LineupPlayerStatus.unanswered,
    RsvpStatus.no => LineupPlayerStatus.absent,
  };
}

int _benchSortRank(LineupPlayerStatus status) => switch (status) {
  LineupPlayerStatus.present => 0,
  LineupPlayerStatus.maybe => 1,
  LineupPlayerStatus.unanswered => 2,
  LineupPlayerStatus.absent => 3,
  LineupPlayerStatus.notConvoked => 4,
};

/// Ids des convoqués non placés dans [placed], triés present → maybe →
/// unanswered → absent (ordre stable de [ClubEvent.teamMemberIds] dans un groupe).
List<String> lineupBenchIds(ClubEvent event, LineupSlots placed) {
  final placedIds = placed.memberIds;
  final bench = event.teamMemberIds
      .where(
        (id) =>
            !event.excludedMemberIds.contains(id) && !placedIds.contains(id),
      )
      .toList();
  bench.sort((left, right) {
    final rankCompare = _benchSortRank(
      lineupPlayerStatus(event, left),
    ).compareTo(_benchSortRank(lineupPlayerStatus(event, right)));
    if (rankCompare != 0) return rankCompare;
    return event.teamMemberIds
        .indexOf(left)
        .compareTo(event.teamMemberIds.indexOf(right));
  });
  return bench;
}

/// Place actuelle de [memberId] dans [slots], ou `null` s'il est au banc.
LineupSpot? lineupSpotOf(LineupSlots slots, String memberId) {
  for (final entry in slots.zones.entries) {
    if (entry.value == memberId) return ZoneSpot(entry.key);
  }
  if (slots.liberoId == memberId) return const LiberoSpot();
  return null;
}

/// Retire [memberId] de sa place actuelle dans [slots] (zones et libéro).
LineupSlots _removeMember(LineupSlots slots, String memberId) {
  final zones = Map<int, String>.from(slots.zones)
    ..removeWhere((_, id) => id == memberId);
  final clearLibero = slots.liberoId == memberId;
  return LineupSlots(
    zones: zones,
    liberoId: clearLibero ? null : slots.liberoId,
    formationId: slots.formationId,
  );
}

/// Occupant actuel de [spot] dans [slots], ou `null` si libre / banc.
String? _occupant(LineupSlots slots, LineupSpot spot) => switch (spot) {
  ZoneSpot(:final zone) => slots.zones[zone],
  LiberoSpot() => slots.liberoId,
  BenchSpot() => null,
};

/// Pose [memberId] sur [spot] dans [slots] (sans gérer l'échange).
LineupSlots _setOnSpot(LineupSlots slots, String memberId, LineupSpot spot) {
  return switch (spot) {
    ZoneSpot(:final zone) => slots.copyWith(
      zones: {...slots.zones, zone: memberId},
    ),
    LiberoSpot() => slots.copyWith(liberoId: memberId),
    BenchSpot() => slots,
  };
}

/// Place [memberId] sur [to] : retire sa place actuelle ; si [to] est occupé
/// et que [memberId] venait d'une case, échange ; s'il venait du banc,
/// l'occupant retourne au banc ; [BenchSpot] = retrait.
LineupSlots placePlayer(LineupSlots slots, String memberId, LineupSpot to) {
  final from = lineupSpotOf(slots, memberId);
  final other = _occupant(slots, to);

  var next = _removeMember(slots, memberId);

  if (to is BenchSpot) return next;

  if (other != null && other != memberId) {
    next = _removeMember(next, other);
    if (from != null) {
      next = _setOnSpot(next, other, from);
    }
  }

  return _setOnSpot(next, memberId, to);
}

/// Charge [saved] en ne gardant que les membres encore convoqués
/// (statut ≠ [LineupPlayerStatus.notConvoked], absents inclus).
///
/// Retourne les slots filtrés et le nombre de cases retirées ([emptied]).
({LineupSlots slots, int emptied}) loadSavedLineup(
  SavedLineup saved,
  ClubEvent event,
) {
  final keptZones = <int, String>{};
  var emptied = 0;

  for (final entry in saved.slots.zones.entries) {
    if (lineupPlayerStatus(event, entry.value) ==
        LineupPlayerStatus.notConvoked) {
      emptied++;
    } else {
      keptZones[entry.key] = entry.value;
    }
  }

  String? keptLibero = saved.slots.liberoId;
  if (keptLibero != null) {
    if (lineupPlayerStatus(event, keptLibero) ==
        LineupPlayerStatus.notConvoked) {
      emptied++;
      keptLibero = null;
    }
  }

  return (
    slots: LineupSlots(
      zones: keptZones,
      liberoId: keptLibero,
      formationId: saved.slots.formationId,
    ),
    emptied: emptied,
  );
}

/// Compte les titulaires à risque : [unavailable] = absent + notConvoked,
/// [unconfirmed] = maybe + unanswered.
({int unavailable, int unconfirmed}) lineupWarnings(
  LineupSlots slots,
  ClubEvent event,
) {
  var unavailable = 0;
  var unconfirmed = 0;
  for (final memberId in slots.memberIds) {
    switch (lineupPlayerStatus(event, memberId)) {
      case LineupPlayerStatus.absent:
      case LineupPlayerStatus.notConvoked:
        unavailable++;
      case LineupPlayerStatus.maybe:
      case LineupPlayerStatus.unanswered:
        unconfirmed++;
      case LineupPlayerStatus.present:
        break;
    }
  }
  return (unavailable: unavailable, unconfirmed: unconfirmed);
}

/// Normalise un nom de compo : trim, minuscules, espaces multiples → un espace.
String lineupNameKey(String name) =>
    name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

/// `true` si [sport] désigne le volleyball (même normalisation que
/// [teamCategoriesForSport] : minuscules, trim, tirets retirés).
bool isVolleyballSport(String sport) {
  final normalized = sport.toLowerCase().trim().replaceAll('-', '');
  return normalized == 'volleyball';
}

/// Ordre d'affichage des zones sur le terrain et pour les initiales.
const List<int> lineupZoneDisplayOrder = [4, 3, 2, 5, 6, 1];

/// Découpe prénom / nom pour le libellé dense du banc.
///
/// Utilise [firstName]/[lastName] s'ils sont renseignés (sans retomber sur
/// le premier token de [displayName], qui doublerait un nom seul). Sinon
/// découpe [displayName] ; si tout est vide, [fallbackFirstName].
({String firstName, String lastName}) benchDisplayNameParts({
  String? firstName,
  String? lastName,
  String? displayName,
  required String fallbackFirstName,
}) {
  final first = firstName?.trim() ?? '';
  final last = lastName?.trim() ?? '';
  if (first.isNotEmpty || last.isNotEmpty) {
    return (firstName: first, lastName: last);
  }
  final display = displayName?.trim() ?? '';
  if (display.isEmpty) {
    return (firstName: fallbackFirstName, lastName: '');
  }
  final parts = display.split(RegExp(r'\s+'));
  if (parts.length == 1) {
    return (firstName: parts.first, lastName: '');
  }
  return (firstName: parts.first, lastName: parts.sublist(1).join(' '));
}

/// Libellé banc dense : « Prénom Nom » si ça tient, sinon « Prénom No. »
/// (autant de lettres du nom que possible + point). [measureWidth] mesure
/// la largeur d'une chaîne (ex. via `TextPainter`). Si même le prénom
/// déborde, ajoute une ellipsis.
String formatBenchDisplayName({
  required String firstName,
  required String lastName,
  required double maxWidth,
  required double Function(String text) measureWidth,
}) {
  final first = firstName.trim();
  final last = lastName.trim();
  if (first.isEmpty && last.isEmpty) return '';
  if (last.isEmpty) {
    return _ellipsisToFit(first, maxWidth, measureWidth);
  }
  if (first.isEmpty) {
    return _ellipsisToFit(last, maxWidth, measureWidth);
  }

  final full = '$first $last';
  if (measureWidth(full) <= maxWidth) return full;

  for (var keep = last.length - 1; keep >= 1; keep--) {
    final candidate = '$first ${last.substring(0, keep)}.';
    if (measureWidth(candidate) <= maxWidth) return candidate;
  }

  return _ellipsisToFit(first, maxWidth, measureWidth);
}

/// Tronque [text] avec « … » pour tenir dans [maxWidth].
String _ellipsisToFit(
  String text,
  double maxWidth,
  double Function(String text) measureWidth,
) {
  if (text.isEmpty) return '';
  if (measureWidth(text) <= maxWidth) return text;
  for (var keep = text.length - 1; keep >= 1; keep--) {
    final candidate = '${text.substring(0, keep)}…';
    if (measureWidth(candidate) <= maxWidth) return candidate;
  }
  return '…';
}

/// Applique [formationId] à [slots] : les joueurs gardent leur numéro de
/// case, ceux dont la case n'existe plus ([slotCount] plus petit) retournent
/// au banc. Retourne aussi le nombre de joueurs renvoyés au banc.
({LineupSlots slots, int benched}) applyLineupFormation(
  LineupSlots slots, {
  required String formationId,
  required int slotCount,
}) {
  final kept = <int, String>{};
  var benched = 0;
  for (final entry in slots.zones.entries) {
    if (entry.key <= slotCount) {
      kept[entry.key] = entry.value;
    } else {
      benched++;
    }
  }
  return (
    slots: LineupSlots(
      zones: kept,
      liberoId: slots.liberoId,
      formationId: formationId,
    ),
    benched: benched,
  );
}
