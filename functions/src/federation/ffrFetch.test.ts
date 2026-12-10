import { test, mock, afterEach } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import path from "node:path";
import {
  assertSafeFfrFetchUrl,
  fetchFfrPoolCached,
  fetchFfrSyncData,
} from "./ffrFetch";
import { FederationFetchError } from "./ffvbFetch";
import { ffrCalendarUrl, ffrStandingsUrl, parseFfrUrl } from "./ffrUrl";

const FFR_LINK =
  "https://monclubhouse.ffr.fr/regionales/occitanie/occitanie-regionale-2-championnat-territorial/qualification-50089/72886";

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

function regionalRef() {
  const ref = parseFfrUrl(FFR_LINK);
  assert.ok(ref);
  return ref;
}

test("fetchFfrSyncData n'appelle que classements et calendrier-resultats", async () => {
  const urls: string[] = [];
  const ref = regionalRef();
  mockFetch((url) => {
    urls.push(url);
    if (url === ffrStandingsUrl(ref)) return respond(fixture("ffr_r2_occitanie_classements.html"));
    if (url === ffrCalendarUrl(ref)) return respond(fixture("ffr_r2_occitanie_calendrier.html"));
    throw new Error(`URL inattendue: ${url}`);
  });
  const data = await fetchFfrSyncData({ ref, cache: new Map() });
  assert.deepEqual(urls.sort(), [ffrCalendarUrl(ref), ffrStandingsUrl(ref)].sort());
  assert.ok(data.standings.length > 0);
  assert.ok(data.matches.length > 0);
  assert.ok(data.matches.every((match) => match.venue === null));
});

test("fetchFfrPoolCached ne relit le classement qu'une fois pour la même ref", async () => {
  const urls: string[] = [];
  const ref = regionalRef();
  mockFetch((url) => {
    urls.push(url);
    if (url === ffrStandingsUrl(ref)) return respond(fixture("ffr_r2_occitanie_classements.html"));
    throw new Error(`URL inattendue: ${url}`);
  });
  const cache = new Map();
  await fetchFfrPoolCached(cache, ref);
  await fetchFfrPoolCached(cache, ref);
  assert.deepEqual(urls, [ffrStandingsUrl(ref)]);
});

test("fetchFfrPoolCached lève FederationFetchError si rankingData est absent", async () => {
  mockFetch(() => respond("<html><body>page sans rankingData</body></html>"));
  await assert.rejects(fetchFfrPoolCached(new Map(), regionalRef()), FederationFetchError);
});

test("fetchFfrSyncData lève FederationFetchError si calendarResultsData est absent", async () => {
  const ref = regionalRef();
  mockFetch((url) => {
    if (url === ffrStandingsUrl(ref)) return respond(fixture("ffr_r2_occitanie_classements.html"));
    if (url === ffrCalendarUrl(ref)) return respond("<html><body>page sans calendarResultsData</body></html>");
    throw new Error(`URL inattendue: ${url}`);
  });
  await assert.rejects(fetchFfrSyncData({ ref, cache: new Map() }), FederationFetchError);
});

test("fetchFfrPoolCached lève FederationFetchError sur HTTP 503", async () => {
  mockFetch(() => respond("indisponible", 503));
  await assert.rejects(fetchFfrPoolCached(new Map(), regionalRef()), FederationFetchError);
});

test("assertSafeFfrFetchUrl refuse match*, /api/ et /clubs/", () => {
  assert.throws(
    () =>
      assertSafeFfrFetchUrl(
        "https://monclubhouse.ffr.fr/nationales/match/x-1578072",
      ),
    FederationFetchError,
  );
  assert.throws(
    () =>
      assertSafeFfrFetchUrl(
        "https://monclubhouse.ffr.fr/regionales/matchs/comp/phase-1/2",
      ),
    FederationFetchError,
  );
  assert.throws(
    () =>
      assertSafeFfrFetchUrl(
        "https://monclubhouse.ffr.fr/nationales/comp/match-123/456",
      ),
    FederationFetchError,
  );
  assert.throws(
    () => assertSafeFfrFetchUrl("https://monclubhouse.ffr.fr/api/foo"),
    FederationFetchError,
  );
  assert.throws(
    () => assertSafeFfrFetchUrl("https://monclubhouse.ffr.fr/clubs/sidobre"),
    FederationFetchError,
  );
  assert.doesNotThrow(() =>
    assertSafeFfrFetchUrl(
      "https://monclubhouse.ffr.fr/nationales/federale-1/phase-finale-50200/72959/classements",
    ),
  );
});
