/**
 * Catalogue FR — annulation / suppression d'événement (bureau coach / admin).
 */

/** Textes des actions de cycle de vie planning. */
export const eventLifecycleCopy = {
  cancelAction: "Annuler l’événement",
  cancelTitle: "Annuler l’événement ?",
  cancelBody:
    "Les membres ne verront plus cet événement dans leur planning.",
  cancelSeriesTitle: "Annuler l’événement",
  cancelSeriesBody:
    "Cet événement fait partie d’une série récurrente. Que souhaitez-vous annuler ?",
  cancelSuccess: "Événement annulé",
  cancelSeriesSuccess: (count: number) =>
    count > 1 ? `${count} événements annulés` : "Événement annulé",
  cancelFailed: "Impossible d’annuler l’événement.",

  deleteAction: "Supprimer l’événement",
  deleteTitle: "Supprimer l’événement ?",
  deleteBody:
    "Suppression définitive. Les membres ne le verront plus dans leur planning.",
  deleteSeriesTitle: "Supprimer l’événement",
  deleteSeriesBody:
    "Cet événement fait partie d’une série récurrente. Que souhaitez-vous supprimer ? Les dates passées restent dans l’historique.",
  deleteSuccess: "Événement supprimé",
  deleteSeriesSuccess: (count: number) =>
    count > 1 ? `${count} événements supprimés` : "Événement supprimé",
  deleteFailed: "Impossible de supprimer l’événement.",

  thisEventOnly: "Cet événement seulement",
  wholeSeries: "Toute la série",
  back: "Retour",
  confirmCancel: "Annuler",
  confirmDelete: "Supprimer",
  working: "En cours…",
} as const;
