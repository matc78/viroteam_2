import { test } from "node:test";
import assert from "node:assert/strict";
import {
  providerById,
  providerForUrl,
  federationLinkError,
  isLinkComplete,
  providerMatchesSport,
  type FederationProvider,
} from "./providers";
import { readFederationLink } from "./federationSync";
import { FederationFetchError, FfvbFetchError } from "./ffvbFetch";
import { parseFfhbUrl, ffhbPoolKey } from "./ffhbUrl";
import { parseFfrUrl } from "./ffrUrl";
import { ffvbPoolKey } from "./ffvbUrl";

const FFVB_LINK =
  "https://www.ffvbbeach.org/ffvbapp/resu/vbspo_calendrier.php?saison=2026/2027&codent=PTIDF78&poule=1MB";
const FFHB_LINK =
  "https://www.ffhandball.fr/competitions/saison-2026-2027-22/regional/regionale-2-masculine-32418/poule-190525/";
const FFR_R2_LINK =
  "https://monclubhouse.ffr.fr/regionales/occitanie/occitanie-regionale-2-championnat-territorial/qualification-50089/72886";

function required(id: string): FederationProvider<unknown> {
  const provider = providerById(id);
  assert.ok(provider);
  return provider;
}

test("providerForUrl reconnaît FFVB et FFHandball", () => {
  assert.equal(providerForUrl(FFVB_LINK)?.provider.id, "ffvb");
  assert.equal(providerForUrl(FFHB_LINK)?.provider.id, "ffhb");
});

test("providerForUrl refuse un lien inconnu", () => {
  assert.equal(providerForUrl("https://www.fff.fr/competitions/x"), null);
  assert.equal(providerForUrl(42), null);
});

test("providerById renvoie null pour un identifiant inconnu", () => {
  assert.equal(providerById("fff"), null);
  assert.equal(providerById(undefined), null);
});

test("providerMatchesSport compare le sport normalisé", () => {
  const ffhb = required("ffhb");
  const ffvb = required("ffvb");
  assert.equal(providerMatchesSport(ffhb, "Handball"), true);
  assert.equal(providerMatchesSport(ffhb, "volleyball"), false);
  assert.equal(providerMatchesSport(ffvb, "beach-volley"), true);
  assert.equal(providerMatchesSport(ffvb, "Volley-ball"), true);
});

test("providerMatchesSport accepte un sport non renseigné", () => {
  const ffhb = required("ffhb");
  assert.equal(providerMatchesSport(ffhb, null), true);
  assert.equal(providerMatchesSport(ffhb, ""), true);
  assert.equal(providerMatchesSport(ffhb, undefined), true);
});

test("ffhb.readRef relit la référence écrite par linkFields", () => {
  const ffhb = required("ffhb");
  const ref = parseFfhbUrl(FFHB_LINK);
  assert.ok(ref);
  const team = {
    key: "as-chelles",
    name: "AS CHELLES",
    externalIds: { equipeId: "1", extEquipeId: "98765", extStructureId: "4321" },
  };
  const fields = ffhb.linkFields(ref, team);
  assert.equal(fields.season, "2026/2027");
  assert.equal(fields.extTeamId, "98765");
  assert.equal(fields.extStructureId, "4321");
  assert.deepEqual(ffhb.readRef(fields), ref);
});

test("ffhb.readRef renvoie null si un identifiant externe manque", () => {
  const ffhb = required("ffhb");
  const ref = parseFfhbUrl(FFHB_LINK);
  assert.ok(ref);
  const fields = ffhb.linkFields(ref, {
    key: "a",
    name: "A",
    externalIds: { equipeId: "1", extEquipeId: "2", extStructureId: "3" },
  });
  assert.equal(ffhb.readRef({ ...fields, extTeamId: undefined }), null);
  assert.equal(ffhb.readRef({ ...fields, extStructureId: "" }), null);
  assert.equal(ffhb.readRef({ season: "2026/2027" }), null);
});

test("ffvb.readRef relit la référence FFVB", () => {
  const ffvb = required("ffvb");
  assert.deepEqual(ffvb.readRef({ season: "2026/2027", codent: "PTIDF78", pool: "1MB" }), {
    season: "2026/2027",
    codent: "PTIDF78",
    pool: "1MB",
  });
  assert.equal(ffvb.readRef({ season: "2026/2027", codent: "PTIDF78" }), null);
});

test("ffvb.linkFields garde season, codent et pool", () => {
  const ffvb = required("ffvb");
  const ref = { season: "2026/2027", codent: "PTIDF78", pool: "1MB" };
  assert.deepEqual(ffvb.linkFields(ref, { key: "k", name: "K" }), ref);
});

test("les clés de cache restent distinctes entre fournisseurs", () => {
  const ref = parseFfhbUrl(FFHB_LINK);
  assert.ok(ref);
  assert.ok(ffhbPoolKey(ref).startsWith("ffhb|"));
  assert.ok(!ffvbPoolKey({ season: "2026/2027", codent: "PTIDF78", pool: "1MB" }).startsWith("ffhb|"));
});

test("FfvbFetchError est un alias de FederationFetchError", () => {
  assert.equal(FfvbFetchError, FederationFetchError);
});

test("federationLinkError refuse une poule FFHandball pour un club de volley", () => {
  const message = federationLinkError(required("ffhb"), "volleyball");
  assert.ok(message);
  assert.ok(message.includes("FFHandball"));
  assert.ok(message.includes("volleyball"));
});

test("federationLinkError accepte le bon sport ou un sport non renseigné", () => {
  assert.equal(federationLinkError(required("ffhb"), "handball"), null);
  assert.equal(federationLinkError(required("ffvb"), "Volley-ball"), null);
  assert.equal(federationLinkError(required("ffhb"), undefined), null);
});

test("readFederationLink relit un lien FFVB existant tel quel", () => {
  const found = readFederationLink({
    federation: {
      provider: "ffvb",
      season: "2026/2027",
      codent: "PTIDF78",
      pool: "1MB",
      teamKey: "k",
      teamName: "Équipe K",
      linkedBy: "u1",
      excludedMemberIds: ["m1"],
    },
  });
  assert.ok(found);
  assert.equal(found.provider.id, "ffvb");
  assert.deepEqual(found.ref, { season: "2026/2027", codent: "PTIDF78", pool: "1MB" });
  assert.equal(found.link.teamKey, "k");
  assert.equal(found.link.linkedBy, "u1");
  assert.deepEqual(found.link.excludedMemberIds, ["m1"]);
});

test("readFederationLink renvoie null pour un lien ffhb sans extTeamId", () => {
  assert.equal(
    readFederationLink({
      federation: {
        provider: "ffhb",
        seasonSlug: "saison-2026-2027-22",
        level: "regional",
        competition: "regionale-2-masculine-32418",
        competitionId: "32418",
        pool: "190525",
        extStructureId: "4321",
        teamKey: "k",
      },
    }),
    null,
  );
  assert.equal(readFederationLink({}), null);
  assert.equal(readFederationLink({ federation: { provider: "fff", teamKey: "k" } }), null);
});

test("isLinkComplete exige les identifiants externes FFHandball", () => {
  const ffhb = required("ffhb");
  const ref = parseFfhbUrl(FFHB_LINK);
  assert.ok(ref);
  assert.equal(isLinkComplete(ffhb, ref, { key: "a", name: "A" }), false);
  assert.equal(
    isLinkComplete(ffhb, ref, {
      key: "a",
      name: "A",
      externalIds: { extEquipeId: "2", extStructureId: "3" },
    }),
    true,
  );
});

test("isLinkComplete est vrai pour FFVB", () => {
  const ref = { season: "2026/2027", codent: "PTIDF78", pool: "1MB" };
  assert.equal(isLinkComplete(required("ffvb"), ref, { key: "k", name: "K" }), true);
});

test("ffhb refuse un identifiant externe non numérique (injection dans les URL)", () => {
  const ffhb = required("ffhb");
  const ref = parseFfhbUrl(FFHB_LINK);
  assert.ok(ref);
  const team = {
    key: "a",
    name: "A",
    externalIds: { extEquipeId: "../etc", extStructureId: "3" },
  };
  assert.equal(ffhb.linkFields(ref, team).extTeamId, "");
  assert.equal(isLinkComplete(ffhb, ref, team), false);
  const fields = ffhb.linkFields(ref, { ...team, externalIds: { extEquipeId: "2", extStructureId: "3" } });
  assert.equal(ffhb.readRef({ ...fields, extStructureId: "3/../x" }), null);
});

test("providerForUrl reconnaît un lien FFR R2", () => {
  assert.equal(providerForUrl(FFR_R2_LINK)?.provider.id, "ffr");
});

test("providerMatchesSport accepte le rugby pour FFR seulement", () => {
  const ffr = required("ffr");
  assert.equal(providerMatchesSport(ffr, "Rugby à XV"), true);
  assert.equal(providerMatchesSport(ffr, "Handball"), false);
});

test("federationLinkError refuse une poule FFR pour un club de volley", () => {
  const message = federationLinkError(required("ffr"), "Volley-ball");
  assert.ok(message);
  assert.ok(message.includes("FFR"));
});

test("ffr.readRef relit linkFields pour une régionale et Elite 1 F", () => {
  const ffr = required("ffr");
  const team = { key: "k", name: "K" };
  const regionale = parseFfrUrl(FFR_R2_LINK);
  assert.ok(regionale);
  assert.deepEqual(ffr.readRef(ffr.linkFields(regionale, team)), regionale);

  const elite = parseFfrUrl(
    "https://monclubhouse.ffr.fr/nationales/elite-1-feminine/qualification-50150",
  );
  assert.ok(elite);
  assert.equal(elite.pool, null);
  assert.deepEqual(ffr.readRef(ffr.linkFields(elite, team)), elite);
});

test("ffr.readRef refuse une régionale sans ligue", () => {
  const ffr = required("ffr");
  assert.equal(
    ffr.readRef({
      level: "regionales",
      league: null,
      competition: "occitanie-regionale-2-championnat-territorial",
      phaseSlug: "qualification",
      phaseId: "50089",
      pool: "72886",
    }),
    null,
  );
});

test("ffr.readRef refuse league, competition ou phaseSlug hors [a-z0-9-]", () => {
  const ffr = required("ffr");
  const base = {
    level: "regionales",
    league: "occitanie",
    competition: "occitanie-regionale-2-championnat-territorial",
    phaseSlug: "qualification",
    phaseId: "50089",
    pool: "72886",
  };
  assert.equal(ffr.readRef({ ...base, league: "../api" }), null);
  assert.equal(ffr.readRef({ ...base, competition: "../api" }), null);
  assert.equal(ffr.readRef({ ...base, phaseSlug: "../api" }), null);
});

test("ffr.readRef refuse tout segment qui commence par match", () => {
  const ffr = required("ffr");
  const base = {
    level: "regionales",
    league: "occitanie",
    competition: "occitanie-regionale-2-championnat-territorial",
    phaseSlug: "qualification",
    phaseId: "50089",
    pool: "72886",
  };
  assert.equal(ffr.readRef({ ...base, league: "matchs" }), null);
  assert.equal(ffr.readRef({ ...base, competition: "match" }), null);
  assert.equal(ffr.readRef({ ...base, phaseSlug: "match-123" }), null);
  assert.deepEqual(
    ffr.readRef({ ...base, phaseSlug: "phase-finale", phaseId: "50200" }),
    {
      level: "regionales",
      league: "occitanie",
      competition: "occitanie-regionale-2-championnat-territorial",
      phaseSlug: "phase-finale",
      phaseId: "50200",
      pool: "72886",
    },
  );
});
