import type {
  CopyPickOptions,
  EventPushContext,
  PushCopy,
  RsvpStatus,
} from "./core";
import {
  comingQuestion,
  eventContextLine,
  eventHeadline,
  eventSubject,
  eventTypePushLabel,
  eventTypeWithArticle,
  fitPushTitle,
  joinParts,
  pickRandom,
  rng,
  truncatePushBody,
  typeDay,
} from "./core";
import { formatRsvpTally, type RsvpTally } from "./rsvp";

/** Rappel J-7 sans réponse : titre + fin de corps. */
export const J7_NONE_VARIANTS: ReadonlyArray<{
  title?: string;
  titleMode?: "typeDay";
  ending: string;
}> = [
  {
    titleMode: "typeDay",
    ending: "Tu viens ? Le coach s’organise.",
  },
  {
    title: "Dans 7 jours",
    ending: "Un oui ou un non, ça change tout.",
  },
  {
    title: "J-7, réfléchis-y !",
    ending: "Marque ta dispo.",
  },
  {
    title: "Organise toi !",
    ending: "Réponds quand t’as 2 sec.",
  },
];

/** Questions J-7 « peut-être ». */
export const J7_MAYBE_ASKS = [
  "Encore en peut-être ?",
  "Tu confirmes ?",
  "On sort du flou ?",
] as const;

/** Titres J-2 sans réponse. */
export const J2_NONE_TITLES = [
  "Hésite pas frérot",
  "Fais un choix poulet",
  "Chaud ? pas chaud ?",
  "Le coach check",
  "Fais pas ton dark sasuke",
] as const;

/** Corps ancre J-2. */
export const J2_NONE_BODY_ACTION = "Hésite pas à répondre.";

/** Questions J-2 « peut-être ». */
export const J2_MAYBE_ASKS = [
  "Encore en peut-être — tu confirmes ?",
  "On fige ta place ?",
  "Oui ou non, on sort du flou.",
] as const;

/** Marqueur : titre structurel « Aujourd’hui/Demain · {type} ». */
const DAY_TITLE_STRUCTURAL = "__structural__";

/** Titres jour J (aujourd’hui), sans réponse. */
export const DAY_TODAY_NONE_TITLES = [
  DAY_TITLE_STRUCTURAL,
  "C’est aujourd’hui",
  "Fais pas le ministre !",
  "Gros tu forces là",
] as const;

/** Titres jour J (demain), sans réponse. */
export const DAY_TOMORROW_NONE_TITLES = [
  DAY_TITLE_STRUCTURAL,
  "C’est demain",
  "Fais pas le ministre !",
  "Gros tu forces là",
] as const;

/** Action jour J si pas de réponse. */
export const DAY_NONE_ACTION = "Hésite surtout pas à faire un choix.";

/** Marqueur : titre bilan = type + jour. */
const COACH_TITLE_TYPE_DAY = "__typeDay__";

/** Titres bilan coach. */
export const COACH_SUMMARY_TITLES = [
  COACH_TITLE_TYPE_DAY,
  "Point réponses",
  "Effectif",
  "Y’a du monde ?",
] as const;

/** Rappel J-7 (events importants), pour ceux qui n'ont pas répondu. */
export function eventReminderJ7Copy(
  ctx: EventPushContext,
  options?: CopyPickOptions,
): PushCopy {
  const child = ctx.childFirstName?.trim();
  const context = joinParts([eventSubject(ctx), ctx.location]);
  const where = context ? ` · ${context}` : "";
  const variant = pickRandom(J7_NONE_VARIANTS, rng(options));
  const title = child
    ? eventHeadline(ctx)
    : variant.titleMode === "typeDay"
      ? typeDay(ctx)
      : variant.title!;
  const ask = child ? comingQuestion(ctx) : variant.ending;
  return {
    title,
    body: `Dans une semaine${where}. ${ask}`,
  };
}

/** Rappel J-7 pour un « peut-être » encore en suspens. */
export function eventReminderJ7MaybeCopy(
  ctx: EventPushContext,
  options?: CopyPickOptions,
): PushCopy {
  const context = joinParts([eventSubject(ctx), ctx.location]);
  const where = context ? ` · ${context}` : "";
  const child = ctx.childFirstName?.trim();
  const ask = child
    ? `${child} est encore en peut-être. Tu confirmes ?`
    : pickRandom(J7_MAYBE_ASKS, rng(options));
  return {
    title: child ? eventHeadline(ctx) : pickRandom(
      ["Encore en peut-être ?", "Tu confirmes ?", "On sort du flou ?", typeDay(ctx)],
      rng(options),
    ),
    body: `Dans une semaine${where}. ${ask}`,
  };
}

/** Rappel J-2, pour ceux qui n'ont pas répondu. */
export function eventReminderJ2Copy(
  ctx: EventPushContext,
  options?: CopyPickOptions,
): PushCopy {
  const child = ctx.childFirstName?.trim();
  const context = eventContextLine(ctx);
  const action = child
    ? `Toujours pas de réponse pour ${child}. Hésite pas à répondre.`
    : J2_NONE_BODY_ACTION;
  const title = child
    ? eventHeadline(ctx)
    : pickRandom(J2_NONE_TITLES, rng(options));
  return {
    title,
    body: context ? `${context}. ${action}` : action,
  };
}

/** Rappel J-2 pour un « peut-être » encore en suspens. */
export function eventReminderJ2MaybeCopy(
  ctx: EventPushContext,
  options?: CopyPickOptions,
): PushCopy {
  const child = ctx.childFirstName?.trim();
  const context = eventContextLine(ctx);
  const action = child
    ? `${child} est encore en peut-être — tu confirmes ?`
    : pickRandom(J2_MAYBE_ASKS, rng(options));
  return {
    title: child ? eventHeadline(ctx) : pickRandom(
      ["Encore en peut-être ?", "On fige ta place ?", "On sort du flou"],
      rng(options),
    ),
    body: context ? `${context}. ${action}` : action,
  };
}

/**
 * Bilan des réponses pour les coachs (J-2 ou la veille au soir, selon leur
 * réglage) : décompte avant l'event.
 */
export function eventCoachSummaryCopy(
  ctx: EventPushContext & { tally: RsvpTally; when: "j2" | "eve" },
  options?: CopyPickOptions,
): PushCopy {
  const lead = ctx.when === "j2" ? "Dans 2 jours" : "Demain";
  const picked = pickRandom(COACH_SUMMARY_TITLES, rng(options));
  const title = picked === COACH_TITLE_TYPE_DAY ? typeDay(ctx) : picked;
  return {
    title,
    body: truncatePushBody(
      joinParts([lead, ctx.startTime, formatRsvpTally(ctx.tally)]),
    ),
  };
}

/**
 * Rappel du jour J (le matin, ou la veille au soir pour un event matinal),
 * pour ceux qui viennent, hésitent ou n'ont pas répondu. [tally] (coach qui
 * a choisi ce moment pour son bilan) ajoute le décompte des réponses.
 */
export function eventDayOfReminderCopy(
  ctx: EventPushContext & {
    when: "today" | "tomorrow";
    rsvp: RsvpStatus;
    tally?: RsvpTally;
  },
  options?: CopyPickOptions,
): PushCopy {
  const child = ctx.childFirstName?.trim();
  const whenLabel = ctx.when === "today" ? "Aujourd’hui" : "Demain";
  const typeLabel = eventTypePushLabel(ctx.type);
  const structuralTitle = child
    ? fitPushTitle(
        joinParts([whenLabel, child, typeLabel]),
        `${child} · ${typeLabel}`,
      )
    : fitPushTitle(`${whenLabel} · ${typeLabel}`, typeLabel);

  const details = joinParts([
    eventSubject(ctx),
    ctx.startTime,
    ctx.meetingTime ? `RDV ${ctx.meetingTime}` : undefined,
    ctx.location,
  ]);

  if (ctx.tally) {
    return {
      title: structuralTitle,
      body: truncatePushBody(joinParts([formatRsvpTally(ctx.tally), details])),
    };
  }

  let title = structuralTitle;
  let action = "";
  if (ctx.rsvp === "none") {
    if (child) {
      action = `Hésite surtout pas à faire un choix pour ${child}.`;
    } else {
      const pool =
        ctx.when === "today" ? DAY_TODAY_NONE_TITLES : DAY_TOMORROW_NONE_TITLES;
      const picked = pickRandom(pool, rng(options));
      title = picked === DAY_TITLE_STRUCTURAL ? structuralTitle : picked;
      action =
        picked === "Fais pas le ministre !"
          ? ctx.when === "today"
            ? `Allez, un choix pour ${eventTypeWithArticle(ctx.type)} d’aujourd’hui.`
            : `Allez, un choix pour ${eventTypeWithArticle(ctx.type)} de demain.`
          : DAY_NONE_ACTION;
    }
  }
  const body = [details, action].filter(Boolean).join(". ");
  return {
    title,
    body: body || "Les détails sont dans le planning.",
  };
}
