import { parisLocalToDate } from "./lockerParse";
import { parisIsoDate } from "./lockerSeason";
import { LockerEvent } from "./lockerTypes";

const DAY_MS = 24 * 60 * 60 * 1000;
const SEASON_FALLBACK_DAYS = 365;

/** Victoire = score favorable ou forfait adverse (un nul ou une défaite n'en est pas une). */
export function isWin(score: NonNullable<LockerEvent["score"]>): boolean {
  return score.forfeitByThem || score.us > score.them;
}

/**
 * Début de la saison en cours : lendemain de la fin de saison, un an plus
 * tôt, à minuit (Europe/Paris). Sans fin de saison : 365 jours avant [now].
 */
export function seasonStartOf(seasonEnd: Date | null, now: Date): Date {
  if (seasonEnd === null || Number.isNaN(seasonEnd.getTime())) {
    return new Date(now.getTime() - SEASON_FALLBACK_DAYS * DAY_MS);
  }
  const [year, month, day] = parisIsoDate(seasonEnd).split("-").map(Number);
  return parisLocalToDate(year - 1, month, day + 1, 0, 0);
}

/**
 * Série de victoires en cours d'une équipe sur la saison : victoires
 * consécutives depuis le match noté le plus récent (non annulé, commencé
 * entre [seasonStart] et [now]). `null` si aucun match de la saison n'est noté.
 */
export function seasonWinStreak(matches: LockerEvent[], seasonStart: Date, now: Date): number | null {
  const scored = matches
    .filter(
      (e) =>
        e.score !== null &&
        !e.canceled &&
        e.start.getTime() >= seasonStart.getTime() &&
        e.start.getTime() < now.getTime()
    )
    .sort((a, b) => b.start.getTime() - a.start.getTime());
  if (scored.length === 0) return null;
  let streak = 0;
  for (const event of scored) {
    if (!isWin(event.score!)) break;
    streak += 1;
  }
  return streak;
}
