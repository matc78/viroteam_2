import { test, mock, afterEach } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import path from "node:path";
import { fetchFfhbSyncData } from "./ffhbFetch";
import { FederationFetchError } from "./ffvbFetch";
import { parseFfhbUrl } from "./ffhbUrl";

const FFHB_LINK =
  "https://www.ffhandball.fr/competitions/saison-2026-2027-22/regional/regionale-2-masculine-32418/poule-190525/";

function fixture(name: string): string {
  // Les tests compilés tournent depuis `lib/` : les fixtures restent dans `src/`.
  return readFileSync(path.join(__dirname, "..", "..", "src", "federation", "__fixtures__", name), "utf8");
}

function respond(body: string, status = 200): Response {
  return new Response(body, { status });
}

function mockFetch(handler: (url: string) => Response): void {
  mock.method(globalThis, "fetch", async (input: unknown) => handler(String(input)));
}

afterEach(() => mock.restoreAll());

function params(previousVenues = new Map<string, string | null>()) {
  const ref = parseFfhbUrl(FFHB_LINK);
  assert.ok(ref);
  return { ref, extTeamId: "1", extStructureId: "2", cache: new Map(), previousVenues };
}

test("fetchFfhbSyncData lit les salles depuis l'iCal", async () => {
  mockFetch((url) => {
    if (url.endsWith(".ics")) return respond(fixture("ffhb_r2m.ics"));
    if (url.includes("/equipe-")) return respond(fixture("ffhb_r2m_equipe.html"));
    return respond(fixture("ffhb_r2m_poule.html"));
  });
  const data = await fetchFfhbSyncData(params());
  const match = data.matches.find((m) => m.code === "2629220");
  assert.equal(match?.venue, "GERARD GALLAIS, RUE EMILE GUERRY 77500, CHELLES");
});

test("fetchFfhbSyncData garde previousVenues si l'iCal est en erreur HTTP", async () => {
  mockFetch((url) => {
    if (url.endsWith(".ics")) return respond("erreur", 500);
    if (url.includes("/equipe-")) return respond(fixture("ffhb_r2m_equipe.html"));
    return respond(fixture("ffhb_r2m_poule.html"));
  });
  const data = await fetchFfhbSyncData(params(new Map([["2629220", "Salle précédente"]])));
  assert.equal(data.matches.find((m) => m.code === "2629220")?.venue, "Salle précédente");
});

test("fetchFfhbSyncData lève FederationFetchError pour une poule sans classement ni équipes", async () => {
  mockFetch(() => respond("<html><body></body></html>"));
  await assert.rejects(fetchFfhbSyncData(params()), FederationFetchError);
});

test("fetchFfhbSyncData lève FederationFetchError si la page équipe n'a pas la liste des rencontres", async () => {
  mockFetch((url) => {
    if (url.endsWith(".ics")) return respond(fixture("ffhb_r2m.ics"));
    if (url.includes("/equipe-")) return respond("<html><body>maintenance</body></html>");
    return respond(fixture("ffhb_r2m_poule.html"));
  });
  await assert.rejects(fetchFfhbSyncData(params()), FederationFetchError);
});

test("fetchFfhbSyncData lève FederationFetchError si la page de poule n'a aucun classement", async () => {
  mockFetch((url) => {
    if (url.includes("/equipe-")) return respond(fixture("ffhb_r2m_equipe.html"));
    // Équipes présentes mais aucun composant de classement.
    const equipes = JSON.stringify({ equipes: [{ id: 1, libelle: "A", pouleId: "9" }] }).replace(/"/g, "&quot;");
    const selector = JSON.stringify({ selected_poule: { id: "9", libelle: "P" } }).replace(/"/g, "&quot;");
    return respond(
      `<smartfire-component name='competitions---calendar-button' attributes="${equipes}"></smartfire-component>` +
        `<smartfire-component name='competitions---poule-selector' attributes="${selector}"></smartfire-component>`,
    );
  });
  await assert.rejects(fetchFfhbSyncData(params()), FederationFetchError);
});
