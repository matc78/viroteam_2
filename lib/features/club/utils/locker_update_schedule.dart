/// Heure du recalcul quotidien du vestiaire (miroir de `computeLockerStats`
/// des Functions : chaque nuit à 4h, heure de Paris).
const lockerDailyUpdateHour = 4;

/// Prochain recalcul du vestiaire après [now] : aujourd'hui à
/// [lockerDailyUpdateHour] h s'il n'est pas encore passé, sinon demain. Calculé
/// en heure locale de l'appareil (l'app vise la France).
DateTime nextLockerUpdate(DateTime now) {
  final local = now.toLocal();
  final today = DateTime(
    local.year,
    local.month,
    local.day,
    lockerDailyUpdateHour,
  );
  return local.isBefore(today)
      ? today
      : DateTime(local.year, local.month, local.day + 1, lockerDailyUpdateHour);
}
