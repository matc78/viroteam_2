/// Calendrier Europe/Paris sans base de fuseaux : règle de l'heure d'été de
/// l'UE (du dernier dimanche de mars, 1 h UTC, au dernier dimanche d'octobre,
/// 1 h UTC). Même découpage que `functions/src/locker/lockerSeason.ts` et
/// `lockerClicker.ts` (`parisIsoDate`, `parisDayId`, `parisIsoWeekKey`).
library;

/// Dernier dimanche du mois [month] de [year], à 1 h UTC.
DateTime _lastSundayAtOneUtc(int year, int month) {
  // Jour 0 du mois suivant = dernier jour de [month].
  final lastDay = DateTime.utc(year, month + 1, 0, 1);
  return lastDay.subtract(
    Duration(days: lastDay.weekday % DateTime.daysPerWeek),
  );
}

/// Décalage de Paris par rapport à UTC à l'instant [instant] (1 h ou 2 h).
Duration parisUtcOffset(DateTime instant) {
  final utc = instant.toUtc();
  final summerStart = _lastSundayAtOneUtc(utc.year, DateTime.march);
  final summerEnd = _lastSundayAtOneUtc(utc.year, DateTime.october);
  final summer = !utc.isBefore(summerStart) && utc.isBefore(summerEnd);
  return Duration(hours: summer ? 2 : 1);
}

/// Heure murale de Paris à l'instant [instant], portée par un `DateTime` UTC
/// (seuls ses champs année… seconde ont un sens).
DateTime parisWallClock(DateTime instant) =>
    instant.toUtc().add(parisUtcOffset(instant));

String _two(int value) => value.toString().padLeft(2, '0');

/// Date calendaire Europe/Paris de [instant] au format `yyyy-mm-dd`.
String parisIsoDate(DateTime instant) {
  final wall = parisWallClock(instant);
  return '${wall.year.toString().padLeft(4, '0')}-${_two(wall.month)}-'
      '${_two(wall.day)}';
}

/// Identifiant de jour d'usage `yyyymmdd` (jour Europe/Paris de [instant]).
String parisDayId(DateTime instant) =>
    parisIsoDate(instant).replaceAll('-', '');

/// Semaine ISO de [instant] en heure de Paris, au format `YYYY-Www`
/// (« 2026-W51 ») : la semaine commence le lundi à 0 h (Paris).
String parisIsoWeekKey(DateTime instant) {
  final wall = parisWallClock(instant);
  final day = DateTime.utc(wall.year, wall.month, wall.day);
  // Le jeudi de la semaine porte l'année ISO.
  final thursday = day.add(Duration(days: DateTime.thursday - day.weekday));
  final firstJanuary = DateTime.utc(thursday.year);
  final week =
      thursday.difference(firstJanuary).inDays ~/ DateTime.daysPerWeek + 1;
  return '${thursday.year}-W${_two(week)}';
}
