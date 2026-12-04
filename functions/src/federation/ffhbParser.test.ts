import { test } from "node:test";
import assert from "node:assert/strict";
import {
  ffhbIcsUrl,
  ffhbPoolKey,
  ffhbPoolUrl,
  ffhbSeasonLabel,
  ffhbTeamUrl,
  parseFfhbUrl,
  type FfhbPoolRef,
} from "./ffhbUrl";

const BASE = "https://www.ffhandball.fr/competitions/saison-2026-2027-22/regional/regionale-2-masculine-32418";

test("parseFfhbUrl accepte une page de poule et ses variantes", () => {
  const ref: FfhbPoolRef = {
    seasonSlug: "saison-2026-2027-22",
    level: "regional",
    competition: "regionale-2-masculine-32418",
    competitionId: "32418",
    pool: "190525",
  };
  const url = `${BASE}/poule-190525/`;
  assert.deepEqual(parseFfhbUrl(url), ref);
  assert.equal(ffhbPoolUrl(ref), url);
  assert.deepEqual(parseFfhbUrl(`${BASE}/poule-190525/journee-3/`), ref);
  assert.deepEqual(parseFfhbUrl(`${BASE}/poule-190525/classements/`), ref);
  assert.deepEqual(parseFfhbUrl(`${BASE}/poule-190525`), ref);
  assert.deepEqual(
    parseFfhbUrl("http://ffhandball.fr/competitions/saison-2026-2027-22/regional/regionale-2-masculine-32418/poule-190525/"),
    ref,
  );
  const dep = parseFfhbUrl(
    "https://www.ffhandball.fr/competitions/saison-2025-2026-21/departemental/68-10-u13m-excellence-departementale-28665/poule-169444/",
  );
  assert.equal(dep?.competitionId, "28665");
  assert.equal(dep?.level, "departemental");

  assert.equal(parseFfhbUrl(`${BASE}/equipe-2119647/`), null);
  assert.equal(parseFfhbUrl("https://example.com/competitions/saison-2026-2027-22/regional/regionale-2-masculine-32418/poule-190525/"), null);
  assert.equal(parseFfhbUrl("https://www.ffhandball.fr/competitions/saison-2026-2027-22/pro/regionale-2-masculine-32418/poule-190525/"), null);
  assert.equal(parseFfhbUrl(`${BASE}/../poule-190525/`), null);
  assert.equal(parseFfhbUrl(`${BASE}%2Fx/poule-190525/`), null);
  assert.equal(parseFfhbUrl("pas un lien"), null);
  assert.equal(parseFfhbUrl(42), null);

  assert.equal(ffhbTeamUrl(ref, "2119647"), `${BASE}/equipe-2119647/`);
  assert.equal(ffhbIcsUrl(ref, "3103"), "https://competition-calendar.ffhandball.fr/c-32418/s-3103.ics");
  assert.equal(ffhbSeasonLabel(ref), "2026/2027");
  assert.equal(ffhbPoolKey(ref), "ffhb|saison-2026-2027-22|32418|190525");
});
