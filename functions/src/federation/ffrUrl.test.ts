import { test } from "node:test";
import assert from "node:assert/strict";
import {
  ffrCalendarUrl,
  ffrPoolKey,
  ffrPoolUrl,
  ffrStandingsUrl,
  parseFfrUrl,
  type FfrPoolRef,
} from "./ffrUrl";

const REGIONALE =
  "https://monclubhouse.ffr.fr/regionales/occitanie/occitanie-regionale-2-championnat-territorial/qualification-50089/72886";
const NATIONALE = "https://monclubhouse.ffr.fr/nationales/federale-1/qualification-50112/72959";
const ELITE1F = "https://monclubhouse.ffr.fr/nationales/elite-1-feminine/qualification-50150";

test("parseFfrUrl accepte une poule régionale et ses variantes", () => {
  const ref: FfrPoolRef = {
    level: "regionales",
    league: "occitanie",
    competition: "occitanie-regionale-2-championnat-territorial",
    phaseSlug: "qualification",
    phaseId: "50089",
    pool: "72886",
  };
  assert.deepEqual(parseFfrUrl(REGIONALE), ref);
  assert.deepEqual(parseFfrUrl(`${REGIONALE}/classements`), ref);
  assert.deepEqual(parseFfrUrl(`${REGIONALE}/calendrier-resultats`), ref);
  assert.deepEqual(parseFfrUrl(`${REGIONALE}/`), ref);
  assert.deepEqual(
    parseFfrUrl(
      "http://monclubhouse.ffr.fr/regionales/occitanie/occitanie-regionale-2-championnat-territorial/qualification-50089/72886",
    ),
    ref,
  );
  assert.equal(ffrPoolUrl(ref), REGIONALE);
  assert.equal(ffrStandingsUrl(ref), `${REGIONALE}/classements`);
  assert.equal(ffrCalendarUrl(ref), `${REGIONALE}/calendrier-resultats`);
  assert.equal(ffrPoolKey(ref), "ffr|50089|72886");
});

test("parseFfrUrl accepte une poule nationale", () => {
  const ref: FfrPoolRef = {
    level: "nationales",
    league: null,
    competition: "federale-1",
    phaseSlug: "qualification",
    phaseId: "50112",
    pool: "72959",
  };
  assert.deepEqual(parseFfrUrl(NATIONALE), ref);
  assert.equal(ffrPoolUrl(ref), NATIONALE);
  assert.equal(ffrPoolKey(ref), "ffr|50112|72959");
});

test("parseFfrUrl accepte une phase nationale sans poule", () => {
  const ref: FfrPoolRef = {
    level: "nationales",
    league: null,
    competition: "elite-1-feminine",
    phaseSlug: "qualification",
    phaseId: "50150",
    pool: null,
  };
  assert.deepEqual(parseFfrUrl(`${ELITE1F}/classements`), ref);
  assert.equal(ffrPoolUrl(ref), ELITE1F);
  assert.equal(ffrPoolKey(ref), "ffr|50150|-");
});

test("parseFfrUrl refuse les liens hors poule", () => {
  assert.equal(
    parseFfrUrl(
      "https://monclubhouse.ffr.fr/regionales/occitanie/occitanie-regionale-2-championnat-territorial/match/1578072",
    ),
    null,
  );
  assert.equal(
    parseFfrUrl(
      "https://monclubhouse.ffr.fr/clubs/sidobre-montagne-xv/competitions/occitanie-regionale-2-championnat-territorial",
    ),
    null,
  );
  assert.equal(parseFfrUrl("https://competitions.ffr.fr/regionales/occitanie/x/qualification-1/1"), null);
  assert.equal(parseFfrUrl("https://evil.example/regionales/occitanie/x/qualification-1/1"), null);
  assert.equal(
    parseFfrUrl(
      "https://monclubhouse.ffr.fr/regionales/occitanie/../occitanie-regionale-2-championnat-territorial/qualification-50089/72886",
    ),
    null,
  );
  assert.equal(
    parseFfrUrl(
      "https://monclubhouse.ffr.fr/regionales/occitanie%2fx/occitanie-regionale-2-championnat-territorial/qualification-50089/72886",
    ),
    null,
  );
  assert.equal(parseFfrUrl("https://monclubhouse.ffr.fr/regionales/occitanie/x"), null);
  assert.equal(parseFfrUrl("pas un lien"), null);
  assert.equal(parseFfrUrl(42), null);
});

test("parseFfrUrl refuse tout segment qui commence par match", () => {
  assert.equal(
    parseFfrUrl("https://monclubhouse.ffr.fr/nationales/match/x-1578072"),
    null,
  );
  assert.equal(
    parseFfrUrl("https://monclubhouse.ffr.fr/regionales/matchs/comp/phase-1/2"),
    null,
  );
  assert.equal(
    parseFfrUrl("https://monclubhouse.ffr.fr/nationales/comp/match-123/456"),
    null,
  );
});

test("parseFfrUrl accepte un slug de phase à tirets (phase-finale)", () => {
  const ref: FfrPoolRef = {
    level: "nationales",
    league: null,
    competition: "federale-1",
    phaseSlug: "phase-finale",
    phaseId: "50200",
    pool: "72959",
  };
  assert.deepEqual(
    parseFfrUrl(
      "https://monclubhouse.ffr.fr/nationales/federale-1/phase-finale-50200/72959",
    ),
    ref,
  );
});

test("parseFfrUrl accepte l'hôte en majuscules", () => {
  assert.deepEqual(
    parseFfrUrl(
      "https://MONCLUBHOUSE.FFR.FR/nationales/federale-1/qualification-50112/72959",
    ),
    {
      level: "nationales",
      league: null,
      competition: "federale-1",
      phaseSlug: "qualification",
      phaseId: "50112",
      pool: "72959",
    },
  );
});
