/** Action de cycle de vie sur une série récurrente. */
export type SeriesLifecycleAction = "cancel" | "delete";

/** Occurrence d'une série (id + données Firestore). */
export type SeriesOccurrence = { id: string; data: Record<string, unknown> };

/**
 * Occurrences touchées par l'action (fonction pure) :
 * - `cancel` : toutes celles pas encore annulées (comportement historique) ;
 * - `delete` : les manuelles (sans `source`) du jour et à venir — les passées
 *   gardent leur historique (présences, réponses).
 * `upcoming` : cibles du jour et à venir encore actives, triées par date
 * (audience et contenu de la push récap).
 */
export function planSeriesLifecycle(params: {
  action: SeriesLifecycleAction;
  occurrences: SeriesOccurrence[];
  todayDateId: string;
}): { targets: SeriesOccurrence[]; upcoming: SeriesOccurrence[] } {
  const dateIdOf = (occurrence: SeriesOccurrence) =>
    String(occurrence.data.dateId ?? "").trim();
  const isUpcoming = (occurrence: SeriesOccurrence) => {
    const dateId = dateIdOf(occurrence);
    return !dateId || dateId >= params.todayDateId;
  };
  const targets = params.occurrences.filter((occurrence) => {
    if (params.action === "cancel") return occurrence.data.canceled !== true;
    const source = String(occurrence.data.source ?? "").trim();
    return !source && isUpcoming(occurrence);
  });
  const upcoming = targets
    .filter((occurrence) => isUpcoming(occurrence) && occurrence.data.canceled !== true)
    .sort((a, b) => dateIdOf(a).localeCompare(dateIdOf(b)));
  return { targets, upcoming };
}
