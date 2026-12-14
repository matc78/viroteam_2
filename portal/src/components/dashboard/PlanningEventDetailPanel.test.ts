import { readFileSync } from "node:fs";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { createElement } from "react";
import { renderToStaticMarkup } from "react-dom/server";
import { describe, expect, it } from "vitest";
import { ToastProvider } from "@/components/ToastProvider";
import type { ClubEventView } from "@/lib/firebase/eventService";
import { PlanningEventDetailPanel } from "./PlanningEventDetailPanel";

const DIR = fileURLToPath(new URL(".", import.meta.url));

describe("PlanningEventDetailPanel — lieu FFR", () => {
  it("affiche venueToFill en style atténué, pas comme une vraie valeur de lieu", () => {
    const tsx = readFileSync(join(DIR, "PlanningEventDetailPanel.tsx"), "utf8");
    const css = readFileSync(
      join(DIR, "PlanningEventDetailPanel.module.css"),
      "utf8",
    );
    const venueParagraph = tsx.match(
      /<p className=\{styles\.(\w+)\}>\s*\{federationCopy\.venueToFill/,
    );
    expect(venueParagraph?.[1]).toBe("metaHint");
    const className = venueParagraph![1];
    expect(className).not.toBe("metaValue");
    expect(className).not.toBe("when");
    const rule = new RegExp(
      `\\.${className}\\s*\\{[\\s\\S]*?color:\\s*var\\(--text-secondary\\)`,
    );
    expect(css).toMatch(rule);
  });
});

/** Match d'une équipe, minimal, pour un rendu statique du panneau. */
function matchEvent(): ClubEventView {
  return {
    id: "e1",
    title: "Match contre Lyon",
    type: "match",
    startsAt: "2026-12-20T14:00:00.000Z",
    endsAt: "2026-12-20T15:30:00.000Z",
    dateId: "2026-12-20",
    location: "Gymnase",
    teamIds: ["t1"],
    teamLabels: ["Seniors"],
    teamMemberIds: [],
    excludedMemberIds: [],
    seriesId: null,
    allTeams: false,
    source: null,
    isFederationSynced: false,
    rsvpByMemberId: {},
    rsvpYes: 0,
    rsvpNo: 0,
    rsvpPending: 0,
    rsvpTotal: 0,
  };
}

function renderPanel(lineupHref: string | null): string {
  return renderToStaticMarkup(
    createElement(ToastProvider, null,
      createElement(PlanningEventDetailPanel, {
        event: matchEvent(),
        onClose: () => undefined,
        lineupHref,
      }),
    ),
  );
}

describe("PlanningEventDetailPanel — bouton Compos", () => {
  it("affiche « Compos » vers la compo quand lineupHref est fourni", () => {
    const html = renderPanel("/lineup?event=e1&team=t1");
    expect(html).toContain(">Compos<");
    expect(html).toContain('href="/lineup?event=e1&amp;team=t1"');
  });

  it("ne l'affiche pas sans lineupHref", () => {
    expect(renderPanel(null)).not.toContain(">Compos<");
  });
});

describe("DashboardShell — compo de match", () => {
  it("n'a pas d'entrée de sidebar pour /lineup", () => {
    const shell = readFileSync(join(DIR, "DashboardShell.tsx"), "utf8");
    expect(shell).not.toContain('"/lineup"');
  });
});
