import type {
  CopyPickOptions,
  EventPushContext,
  PushCopy,
  RsvpStatus,
} from "./core";
import {
  capitalize,
  comingQuestion,
  eventSubject,
  eventTypeCountLabel,
  eventTypePushLabel,
  eventTypeWithArticle,
  fitPushTitle,
  joinParts,
  normalizeEventType,
  pickRandom,
  rng,
  truncatePushBody,
  typeDay,
  typeDayTime,
} from "./core";

// Pools de titres (joueurs). Parents : variantes soft à part.
// ---------------------------------------------------------------------------

/** Relance manuelle — joueurs (none / maybe). */
export const MANUAL_PLAYER_TITLES = [
  "Réponds Batard !!",
  "Bismillah les ténèbres ?",
  "Abuse frérot, réponds !",
  "T ki pour me faire attendre ?",
  "Tu viens ou tu fuis ?",
  "Wesh t’es AFK ?",
  "Réponds, tête de neuille",
  "Silence = 30 burpees !",
  "Pas de rép ? 10 tours",
  "Hésite surtout pas",
] as const;

/** Relance manuelle — parents (sans insultes). */
export function manualParentTitles(childFirstName: string): string[] {
  const child = childFirstName.trim() || "ton enfant";
  return [
    `Réponds pour ${child}`,
    `${child} · toujours rien ?`,
    `Dispo de ${child} ?`,
    `Hésite pas pour ${child}`,
  ];
}

/** Nouvelle convocation — titres joueurs (hors match-only). */
export const CREATED_PLAYER_TITLES = [
  "Titulaire ?",
  "Tu kiffes le banc ou pas ?",
  "SIUUU, t’es convoqué",
  "Convoqué : Aura +1000",
  "T’es pas content ? convoqué",
] as const;

/** Titre réservé aux matchs dans la pool « nouvelle convocation ». */
export const CREATED_MATCH_ONLY_TITLE = "Ce soir c’est match !" as const;


/** Nouvelle convocation (event créé à 7 jours ou moins). */
export function eventCreatedCopy(
  ctx: EventPushContext,
  options?: CopyPickOptions,
): PushCopy {
  const child = ctx.childFirstName?.trim();
  const details = joinParts([
    typeDay(ctx),
    eventSubject(ctx),
    ctx.startTime,
    ctx.location,
  ]);
  const bodyBase = details
    ? `${details}. ${comingQuestion(ctx)}`
    : comingQuestion(ctx);

  if (child) {
    return {
      title: fitPushTitle(`Convocation · ${child}`, "Nouvelle convocation"),
      body: bodyBase,
    };
  }

  const titles: string[] = [...CREATED_PLAYER_TITLES];
  if (normalizeEventType(ctx.type) === "match") {
    titles.push(CREATED_MATCH_ONLY_TITLE);
  }
  const title = pickRandom(titles, rng(options));
  const body =
    title === CREATED_MATCH_ONLY_TITLE
      ? `${bodyBase} Confirme vite.`
      : bodyBase;
  return { title, body };
}

/** Push annulation. */
export function eventCanceledCopy(ctx: EventPushContext): PushCopy {
  const child = ctx.childFirstName?.trim();
  const typeLabel = eventTypePushLabel(ctx.type);
  const time = ctx.startTime ? ` de ${ctx.startTime}` : "";
  const sentence = `${capitalize(eventTypeWithArticle(ctx.type))}${time} n’aura pas lieu.`;
  const subject = joinParts([eventSubject(ctx), ctx.dayLabel]);
  return {
    title: child
      ? fitPushTitle(`${child} · Annulé`, `Annulé · ${typeLabel}`)
      : fitPushTitle(`Annulé · ${typeLabel}`),
    body: subject ? `${subject} — ${sentence}` : sentence,
  };
}

/** Push rétablissement d’un événement annulé (`canceled` repasse à false). */
export function eventRestoredCopy(ctx: EventPushContext): PushCopy {
  const child = ctx.childFirstName?.trim();
  const typeLabel = eventTypePushLabel(ctx.type);
  const time = ctx.startTime ? ` de ${ctx.startTime}` : "";
  const sentence = `${capitalize(eventTypeWithArticle(ctx.type))}${time} aura bien lieu.`;
  const subject = joinParts([eventSubject(ctx), ctx.dayLabel]);
  return {
    title: child
      ? fitPushTitle(`${child} · Rétabli`, `Rétabli · ${typeLabel}`)
      : fitPushTitle(`Rétabli · ${typeLabel}`),
    body: subject ? `${subject} — ${sentence}` : sentence,
  };
}

/**
 * Push récap d'une série annulée / supprimée d'un coup (une seule push au
 * lieu d'une par occurrence). [ctx] : première occurrence à venir ;
 * [upcomingCount] : occurrences à venir touchées. Une seule → copy unitaire.
 */
export function eventSeriesLifecycleCopy(
  ctx: EventPushContext,
  params: { action: "cancel" | "delete"; upcomingCount: number },
): PushCopy {
  if (params.upcomingCount <= 1) {
    return params.action === "cancel" ? eventCanceledCopy(ctx) : eventDeletedCopy(ctx);
  }
  const child = ctx.childFirstName?.trim();
  const typeLabel = eventTypePushLabel(ctx.type);
  const status = params.action === "cancel" ? "Annulé" : "Supprimé";
  const lead =
    params.action === "cancel" ? "Série annulée" : "Série retirée du planning";
  const time = ctx.startTime ? ` de ${ctx.startTime}` : "";
  const sentence = `${lead} : ${eventTypeCountLabel(ctx.type, params.upcomingCount)}${time} à venir, à partir du ${ctx.dayLabel}.`;
  const subject = eventSubject(ctx);
  return {
    title: child
      ? fitPushTitle(`${child} · ${status}`, `${status} · ${typeLabel}`)
      : fitPushTitle(`${status} · ${typeLabel}`),
    body: subject ? `${subject} — ${sentence}` : sentence,
  };
}

/** Push suppression définitive d’un événement manuel. */
export function eventDeletedCopy(ctx: EventPushContext): PushCopy {
  const child = ctx.childFirstName?.trim();
  const typeLabel = eventTypePushLabel(ctx.type);
  const time = ctx.startTime ? ` de ${ctx.startTime}` : "";
  const sentence = `${capitalize(eventTypeWithArticle(ctx.type))}${time} a été retiré du planning.`;
  const subject = joinParts([eventSubject(ctx), ctx.dayLabel]);
  return {
    title: child
      ? fitPushTitle(`${child} · Supprimé`, `Supprimé · ${typeLabel}`)
      : fitPushTitle(`Supprimé · ${typeLabel}`),
    body: subject ? `${subject} — ${sentence}` : sentence,
  };
}

/**
 * Diff de planning pour la push « report » : date et / ou heure, avec les
 * anciennes valeurs déjà formatées (jour « jeu. 23/10 », heure « 18h00 »).
 */
export type EventPostponedDiff = {
  dateChanged: boolean;
  timeChanged: boolean;
  previousDayLabel?: string;
  previousStartTime?: string;
};

/** « jeu. 23/10 » ou « jeu. 23/10 à 18h00 ». */
function dayTimeLabel(dayLabel: string, startTime?: string): string {
  return startTime ? `${dayLabel} à ${startTime}` : dayLabel;
}

/**
 * Phrase du report selon ce qui a bougé :
 * - heure seule → « jeu. 23/10 — passe à 19h00 (au lieu de 18h00). »
 * - date (± heure) → « Reporté au lun. 27/10 à 18h00 (au lieu de …). »
 */
function postponedMovedSentence(
  ctx: EventPushContext & EventPostponedDiff,
): string {
  const next = dayTimeLabel(ctx.dayLabel, ctx.startTime);
  if (ctx.dateChanged) {
    const previous = ctx.previousDayLabel
      ? dayTimeLabel(
          ctx.previousDayLabel,
          ctx.timeChanged ? ctx.previousStartTime : undefined,
        )
      : undefined;
    const instead = previous ? ` (au lieu de ${previous})` : "";
    return `Reporté au ${next}${instead}.`;
  }
  if (ctx.startTime && ctx.previousStartTime) {
    return `${ctx.dayLabel} — passe à ${ctx.startTime} (au lieu de ${ctx.previousStartTime}).`;
  }
  if (ctx.startTime) {
    return `${ctx.dayLabel} — passe à ${ctx.startTime}.`;
  }
  return `Maintenant ${next}.`;
}

/** Push report : [ctx] porte la nouvelle date / heure + le diff before→after. */
export function eventPostponedCopy(
  ctx: EventPushContext & EventPostponedDiff,
): PushCopy {
  const child = ctx.childFirstName?.trim();
  const typeLabel = eventTypePushLabel(ctx.type);
  const subject = eventSubject(ctx);
  const moved = postponedMovedSentence(ctx);
  const check = child ? `Vérifie la dispo de ${child}.` : "Vérifie ta dispo.";
  return {
    title: child
      ? fitPushTitle(`${child} · Report`, `Report · ${typeLabel}`)
      : fitPushTitle(`Report · ${typeLabel}`),
    body: `${subject ? `${subject} · ` : ""}${moved} ${check}`,
  };
}

/** Champ modifié d'un event, avec sa nouvelle valeur déjà formatée. */
export type EventFieldChange =
  | { field: "location"; value: string }
  | { field: "meetingLocation"; value: string }
  | { field: "meetingTime"; value: string }
  | { field: "endTime"; value: string }
  | { field: "title"; value: string }
  | { field: "type"; value: string }
  | { field: "matchVenue" };

function describeFieldChange(change: EventFieldChange): string {
  switch (change.field) {
    case "location":
      return change.value ? `Nouveau lieu : ${change.value}` : "Lieu mis à jour";
    case "meetingLocation":
      return change.value
        ? `Nouveau lieu de RDV : ${change.value}`
        : "Lieu de RDV mis à jour";
    case "meetingTime":
      return change.value ? `RDV à ${change.value}` : "Heure de RDV mise à jour";
    case "endTime":
      return change.value ? `Fin à ${change.value}` : "Heure de fin mise à jour";
    case "title":
      return change.value ? `Nouveau nom : ${change.value}` : "Nom mis à jour";
    case "type":
      return `C’est maintenant : ${eventTypePushLabel(change.value)}`;
    case "matchVenue":
      return "Domicile / extérieur mis à jour";
  }
}

/** Push modification : dit concrètement ce qui a changé. */
export function eventModifiedCopy(
  ctx: EventPushContext & { changes: EventFieldChange[] },
): PushCopy {
  const child = ctx.childFirstName?.trim();
  const typeLabel = eventTypePushLabel(ctx.type);
  const described = ctx.changes.map(describeFieldChange);
  const changeLine =
    described.length > 0 ? `${described.join(" · ")}.` : "Les infos ont changé, jette un œil.";
  const context = joinParts([eventSubject(ctx), typeDay(ctx)]);
  return {
    title: child
      ? fitPushTitle(`${child} · ${typeLabel} modifié`, `${typeLabel} modifié`)
      : fitPushTitle(`${typeLabel} modifié`),
    body: truncatePushBody(context ? `${context} · ${changeLine}` : changeLine),
  };
}

/**
 * Push manuelle coach → joueurs none / maybe.
 * Corps : « Signé coach {prénom} · {type} {date} ».
 */
export function eventManualPushCopy(
  ctx: EventPushContext & {
    rsvp: RsvpStatus;
    coachFirstName?: string;
  },
  options?: CopyPickOptions,
): PushCopy {
  const child = ctx.childFirstName?.trim();
  const coach = String(ctx.coachFirstName ?? "").trim();
  const signed = coach
    ? `Signé coach ${coach} · ${typeDay(ctx)}`
    : `Signé coach · ${typeDay(ctx)}`;
  const extras = joinParts([eventSubject(ctx), ctx.startTime, ctx.location]);
  const body = extras ? `${signed} · ${extras}` : signed;

  if (child) {
    return {
      title: pickRandom(manualParentTitles(child), rng(options)),
      body,
    };
  }
  return {
    title: pickRandom(MANUAL_PLAYER_TITLES, rng(options)),
    body,
  };
}

/**
 * Confirmation d’envoi au coach / admin qui a tapé le bouton (pas une
 * relance joueur).
 */
export function eventManualPushSentCopy(ctx: EventPushContext): PushCopy {
  return {
    title: "Notif envoyée",
    body: truncatePushBody(
      joinParts([typeDayTime(ctx), eventSubject(ctx), ctx.location]),
    ),
  };
}
