import { describe, expect, it } from "vitest";
import { federationCopy } from "@/lib/copy/federationCopy";
import {
  buildPoolTeamSeason,
  displayPoolTeamName,
  hasPartialCalendar,
  poolHasNoUpcomingMatch,
} from "./poolTeamSeason";
import {
  bestStandingRank,
  buildClubStandingsCategories,
  buildMyStandingsGroups,
  entryKeyForTeam,
  entryLabel,
  rankMedal,
  type StandingsClubSource,
} from "./standingsGroups";
import {
  FEDERATION_PROVIDERS,
  federationProviderForSport,
  federationProviderFromId,
  needsVenueNotice,
  parseFederationLink,
  parsePoolMatches,
  parsePoolStandings,
  poolKeyOf,
  hasRankMovement,
  rankMovement,
  rankMovementHint,
  rankMovementLabel,
  type FederationTeam,
  type PoolMatch,
} from "./standingsTypes";

function team(
  id: string,
  overrides: Partial<FederationTeam> & { pool?: string; teamKey?: string } = {},
): FederationTeam {
  const { pool = "poule-a", teamKey = `key-${id}`, ...rest } = overrides;
  return {
    id,
    clubId: "club1",
    name: `Équipe ${id}`,
    category: "",
    playerIds: [],
    coachIds: [],
    federation: {
      provider: "ffvb",
      teamKey,
      teamName: teamKey,
      url: `https://ffvb/${pool}`,
      season: "2026",
      pool,
      poolLabel: `Poule ${pool}`,
      lastSyncAt: null,
      lastSyncFailed: false,
      excludedMemberIds: [],
    },
    ...rest,
  };
}

function club(
  overrides: Partial<StandingsClubSource> = {},
): StandingsClubSource {
  return {
    clubId: "club1",
    clubName: "VB Viroflay",
    sport: "Volleyball",
    teams: [],
    categories: [],
    childNames: {},
    ...overrides,
  };
}

function match(overrides: Partial<PoolMatch>): PoolMatch {
  return {
    code: "M1",
    round: 1,
    date: null,
    time: null,
    homeKey: "a",
    homeName: "A",
    awayKey: "b",
    awayName: "B",
    venue: null,
    score: null,
    ...overrides,
  };
}

describe("parsers", () => {
  it("lit un lien fédéral et ignore un lien incomplet", () => {
    expect(parseFederationLink({ provider: "ffvb" })).toBeNull();
    const link = parseFederationLink({
      provider: "ffvb",
      teamKey: "usm",
      lastSyncStatus: "error",
    });
    expect(link?.teamName).toBe("usm");
    expect(link?.lastSyncFailed).toBe(true);
    expect(poolKeyOf(link!)).toBe("ffvb||usm");
    expect(link?.excludedMemberIds).toEqual([]);
    expect(
      parseFederationLink({
        provider: "ffvb",
        teamKey: "usm",
        excludedMemberIds: ["m1", 3, "m2"],
      })?.excludedMemberIds,
    ).toEqual(["m1", "m2"]);
  });

  it("reconnaît un lien de page calendrier de poule FFVB", () => {
    expect(
      FEDERATION_PROVIDERS.ffvb.looksLikePoolLink(
        "https://www.ffvbbeach.org/ffvbapp/resu/vbspo_calendrier.php?saison=2025/2026&codent=LIIDF&poule=1FB",
      ),
    ).toBe(true);
    expect(FEDERATION_PROVIDERS.ffvb.looksLikePoolLink("https://www.ffvbbeach.org/ffvbapp/resu/")).toBe(false);
    expect(FEDERATION_PROVIDERS.ffvb.looksLikePoolLink("https://example.com/vbspo_calendrier.php")).toBe(false);
    expect(FEDERATION_PROVIDERS.ffvb.looksLikePoolLink("pas un lien")).toBe(false);
  });

  it("trie le classement par rang et écarte les lignes sans clé", () => {
    const standings = parsePoolStandings({
      teamKey: "usm",
      rows: [
        { key: "b", rank: 2, name: "B", points: 3 },
        { key: "", rank: 3 },
        { key: "a", rank: 1, name: "A", points: 6 },
      ],
    });
    expect(standings?.rows.map((row) => row.key)).toEqual(["a", "b"]);
    expect(standings?.myTeamKey).toBe("usm");
    expect(parsePoolStandings(undefined)).toBeNull();
  });

  it("lit les matchs et leur score", () => {
    const [first] = parsePoolMatches({
      matches: [
        {
          code: "X1",
          round: 2,
          date: "2026-11-28",
          homeKey: "a",
          awayKey: "b",
          score: { home: 3, away: 1, sets: ["25-18"], forfeit: "away" },
        },
        { round: 3 },
      ],
    });
    expect(first?.date).toBe("2026-11-28");
    expect(first?.score?.forfeitByAway).toBe(true);
    expect(parsePoolMatches(null)).toEqual([]);
  });

  it("choisit le fournisseur selon le sport, sans accents ni tirets", () => {
    expect(federationProviderForSport("Volley-ball")).toBe("ffvb");
    expect(federationProviderForSport("Beach volley")).toBe("ffvb");
    expect(federationProviderForSport("Handball")).toBe("ffhb");
    expect(federationProviderForSport("Hand-ball")).toBe("ffhb");
    expect(federationProviderForSport("Hand ball")).toBe("ffhb");
    expect(federationProviderForSport("Rugby à XV")).toBe("ffr");
    expect(federationProviderForSport("Football")).toBeNull();
    expect(federationProviderForSport(null)).toBeNull();
    expect(federationProviderForSport(undefined)).toBeNull();
  });

  it("résout un fournisseur depuis son identifiant stocké", () => {
    expect(federationProviderFromId("ffvb")).toBe("ffvb");
    expect(federationProviderFromId("ffhb")).toBe("ffhb");
    expect(federationProviderFromId("ffr")).toBe("ffr");
    expect(federationProviderFromId("autre")).toBeNull();
    expect(federationProviderFromId(null)).toBeNull();
  });

  it("décrit les fournisseurs (libellé, sets, nuls, bonus, lieux, score)", () => {
    expect(FEDERATION_PROVIDERS.ffvb).toMatchObject({
      label: "FFVB",
      hasSets: true,
      allowsDraws: false,
      hasBonusPoints: false,
      providesVenues: true,
      hasFullPoolCalendar: true,
      scoreLabel: "Sets",
    });
    expect(FEDERATION_PROVIDERS.ffhb).toMatchObject({
      label: "FFHandball",
      hasSets: false,
      allowsDraws: true,
      hasBonusPoints: false,
      providesVenues: true,
      hasFullPoolCalendar: false,
      scoreLabel: "Buts",
    });
    expect(FEDERATION_PROVIDERS.ffr).toMatchObject({
      label: "FFR",
      hasSets: false,
      allowsDraws: true,
      hasBonusPoints: true,
      providesVenues: false,
      hasFullPoolCalendar: true,
      scoreLabel: "Points marqués",
    });
  });

  it("reconnaît un lien de poule FFHandball", () => {
    const ffhb = FEDERATION_PROVIDERS.ffhb;
    const base = "https://www.ffhandball.fr/competitions/saison-2025-2026-18";
    expect(
      ffhb.looksLikePoolLink(`${base}/departemental/pre-region-masculine-6/poule-59881`),
    ).toBe(true);
    expect(
      ffhb.looksLikePoolLink(`${base}/regional/n3m-12/poule-4/journee-3/`),
    ).toBe(true);
    expect(
      ffhb.looksLikePoolLink(
        "https://ffhandball.fr/competitions/saison-2025-2026-18/national/x-1/poule-2/classements",
      ),
    ).toBe(true);
    expect(ffhb.looksLikePoolLink(`${base}/departemental/pre-region-masculine-6`)).toBe(false);
    expect(
      ffhb.looksLikePoolLink(
        "https://example.com/competitions/saison-2025-2026-18/departemental/x-6/poule-1",
      ),
    ).toBe(false);
    expect(
      ffhb.looksLikePoolLink("https://www.ffvbbeach.org/ffvbapp/resu/vbspo_calendrier.php"),
    ).toBe(false);
    expect(ffhb.looksLikePoolLink("pas un lien")).toBe(false);
  });

  it("aligne le contrôle du lien FFHandball sur le serveur (slug de compétition)", () => {
    const ffhb = FEDERATION_PROVIDERS.ffhb;
    const base = "https://www.ffhandball.fr/competitions/saison-2025-2026-18";
    expect(ffhb.looksLikePoolLink(`${base}/regional/Regionale_2-12/poule-4`)).toBe(false);
    expect(ffhb.looksLikePoolLink(`${base}/regional/regionale-2-masculine-32418/poule-4`)).toBe(true);
  });

  it("lit un lien FFHandball", () => {
    expect(
      parseFederationLink({
        provider: "ffhb",
        teamKey: "as-chelles",
        url: "https://www.ffhandball.fr/competitions/saison-2025-2026-18/departemental/x-6/poule-1",
      }),
    ).not.toBeNull();
  });

  it("reconnaît un lien de poule FFR (mêmes cas que l’app)", () => {
    const ffr = FEDERATION_PROVIDERS.ffr;
    const regionale =
      "https://monclubhouse.ffr.fr/regionales/occitanie/occitanie-regionale-2-championnat-territorial/qualification-50089/72886";
    const nationale =
      "https://monclubhouse.ffr.fr/nationales/federale-1/qualification-50112/72959";
    const elite1f =
      "https://monclubhouse.ffr.fr/nationales/elite-1-feminine/qualification-50150";
    expect(ffr.looksLikePoolLink(regionale)).toBe(true);
    expect(ffr.looksLikePoolLink(`${regionale}/classements`)).toBe(true);
    expect(ffr.looksLikePoolLink(nationale)).toBe(true);
    expect(ffr.looksLikePoolLink(elite1f)).toBe(true);
    expect(ffr.looksLikePoolLink(`${elite1f}/classements`)).toBe(true);
    expect(
      ffr.looksLikePoolLink(
        "https://monclubhouse.ffr.fr/regionales/occitanie/occitanie-regionale-2-championnat-territorial/match/1578072",
      ),
    ).toBe(false);
    expect(
      ffr.looksLikePoolLink(
        "https://www.ffhandball.fr/competitions/saison-2026-2027-22/regional/regionale-2-masculine-32418/poule-190525/",
      ),
    ).toBe(false);
  });

  it("lien FFR : refuse match*, accepte phase-finale et hôte majuscules", () => {
    const ffr = FEDERATION_PROVIDERS.ffr;
    expect(
      ffr.looksLikePoolLink("https://monclubhouse.ffr.fr/nationales/match/x-1578072"),
    ).toBe(false);
    expect(
      ffr.looksLikePoolLink(
        "https://monclubhouse.ffr.fr/regionales/matchs/comp/phase-1/2",
      ),
    ).toBe(false);
    expect(
      ffr.looksLikePoolLink(
        "https://monclubhouse.ffr.fr/nationales/comp/match-123/456",
      ),
    ).toBe(false);
    expect(
      ffr.looksLikePoolLink(
        "https://monclubhouse.ffr.fr/nationales/federale-1/phase-finale-50200/72959",
      ),
    ).toBe(true);
    expect(
      ffr.looksLikePoolLink(
        "https://MONCLUBHOUSE.FFR.FR/nationales/federale-1/qualification-50112/72959",
      ),
    ).toBe(true);
  });

  it("lit les nouveaux champs d’une ligne de classement (défauts à 0 / vide)", () => {
    const standings = parsePoolStandings({
      teamKey: "a",
      rows: [
        {
          key: "a",
          rank: 1,
          drawn: 2,
          scoreFor: 120,
          scoreAgainst: 100,
          recentResults: ["win", "draw", "bad", "loss"],
        },
        { key: "b", rank: 2 },
      ],
    });
    expect(standings?.rows[0]).toMatchObject({
      drawn: 2,
      scoreFor: 120,
      scoreAgainst: 100,
      recentResults: ["win", "draw", "loss"],
    });
    expect(standings?.rows[1]).toMatchObject({
      drawn: 0,
      scoreFor: 0,
      scoreAgainst: 0,
      recentResults: [],
    });
  });

  it("lit les bonus offensifs / défensifs d’une ligne (défauts à 0)", () => {
    const withBonus = parsePoolStandings({
      teamKey: "a",
      rows: [{ key: "a", rank: 1, bonusOffensive: 3, bonusDefensive: 1 }],
    });
    expect(withBonus?.rows[0]).toMatchObject({
      bonusOffensive: 3,
      bonusDefensive: 1,
    });
    const withoutBonus = parsePoolStandings({
      teamKey: "b",
      rows: [{ key: "b", rank: 2 }],
    });
    expect(withoutBonus?.rows[0]).toMatchObject({
      bonusOffensive: 0,
      bonusDefensive: 0,
    });
  });

  it("signale un lieu à renseigner seulement pour FFR sans lieu", () => {
    expect(needsVenueNotice({ source: "ffr" })).toBe(true);
    expect(needsVenueNotice({ source: "ffr", location: "Stade" })).toBe(false);
    expect(needsVenueNotice({ source: "ffhb" })).toBe(false);
    expect(needsVenueNotice({})).toBe(false);
  });

  it("reprend les textes lieux FFR de l’app", () => {
    expect(federationCopy.venuesNotProvided("ffr")).toBe(
      "Les lieux des matchs ne sont pas importés : on n’a pas encore l’accord de la FFR pour les récupérer. Ajoute-les toi-même depuis le planning.",
    );
    expect(federationCopy.venueToFill("ffr")).toBe(
      "Lieu à renseigner : la FFR ne le fournit pas encore.",
    );
    expect(federationCopy.bonusLine(3, 1)).toBe("BO 3 · BD 1");
  });

  it("marque un score égal hors forfait comme nul", () => {
    const [nul, forfait, victoire] = parsePoolMatches({
      matches: [
        { code: "N", homeKey: "a", awayKey: "b", score: { home: 25, away: 25 } },
        { code: "F", homeKey: "a", awayKey: "b", score: { home: 0, away: 0, forfeit: "home" } },
        { code: "V", homeKey: "a", awayKey: "b", score: { home: 26, away: 25 } },
      ],
    });
    expect(nul?.score?.isDraw).toBe(true);
    expect(forfait?.score?.isDraw).toBe(false);
    expect(victoire?.score?.isDraw).toBe(false);
  });
});

describe("displayPoolTeamName", () => {
  it("garde les sigles et met en minuscules les petits mots", () => {
    expect(displayPoolTeamName("USM DE VIROFLAY")).toBe("USM de Viroflay");
    expect(displayPoolTeamName("MARLY-LE-ROI VOLLEY-BALL")).toBe(
      "Marly-le-Roi Volley-Ball",
    );
  });
});

describe("buildPoolTeamSeason", () => {
  it("calcule forme, bilans domicile / extérieur et parcours", () => {
    const matches = [
      match({ code: "1", date: "2026-10-01", homeKey: "a", awayKey: "b", venue: "Gymnase", score: { home: 3, away: 0, sets: ["25-10"], forfeitByHome: false, forfeitByAway: false, isDraw: false } }),
      match({ code: "2", date: "2026-10-08", homeKey: "c", awayKey: "a", score: { home: 3, away: 1, sets: ["25-20"], forfeitByHome: false, forfeitByAway: false, isDraw: false } }),
      match({ code: "3", date: "2026-12-01", homeKey: "a", awayKey: "c", venue: "Gymnase" }),
    ];
    const season = buildPoolTeamSeason({ standings: null, matches, teamKey: "a" });
    expect(season?.form).toEqual(["win", "loss"]);
    expect([season?.homeWon, season?.awayLost]).toEqual([1, 1]);
    expect(season?.homeVenues).toEqual(["Gymnase"]);
    expect(season?.played.map((m) => m.code)).toEqual(["2", "1"]);
    expect(season?.played[0]?.sets).toEqual(["20-25"]);
    expect(season?.upcoming.map((m) => m.code)).toEqual(["3"]);
  });

  it("compte les nuls et les met dans la forme", () => {
    const score = (home: number, away: number) => ({ home, away, sets: [], forfeitByHome: false, forfeitByAway: false, isDraw: home === away });
    const matches = [
      match({ code: "1", date: "2026-10-01", homeKey: "a", awayKey: "b", score: score(25, 25) }),
      match({ code: "2", date: "2026-10-08", homeKey: "c", awayKey: "a", score: score(20, 20) }),
      match({ code: "3", date: "2026-10-15", homeKey: "a", awayKey: "c", score: score(30, 20) }),
    ];
    const season = buildPoolTeamSeason({ standings: null, matches, teamKey: "a" });
    expect(season?.form).toEqual(["draw", "draw", "win"]);
    expect([season?.homeWon, season?.homeDrawn, season?.awayDrawn]).toEqual([1, 1, 1]);
  });

  it("préfère recentResults du classement à la forme calculée", () => {
    const matches = [
      match({ code: "1", date: "2026-10-01", homeKey: "a", awayKey: "b", score: { home: 3, away: 0, sets: [], forfeitByHome: false, forfeitByAway: false, isDraw: false } }),
    ];
    const standings = parsePoolStandings({
      teamKey: "a",
      rows: [{ key: "a", rank: 1, recentResults: ["loss", "draw"] }],
    });
    expect(buildPoolTeamSeason({ standings, matches, teamKey: "a" })?.form).toEqual(["loss", "draw"]);
  });

  it("calcule la forme depuis les matchs quand recentResults est vide (volley)", () => {
    const matches = [
      match({ code: "1", date: "2026-10-01", homeKey: "a", awayKey: "b", score: { home: 3, away: 0, sets: [], forfeitByHome: false, forfeitByAway: false, isDraw: false } }),
    ];
    const standings = parsePoolStandings({
      teamKey: "a",
      rows: [{ key: "a", rank: 1, recentResults: [] }],
    });
    expect(buildPoolTeamSeason({ standings, matches, teamKey: "a" })?.form).toEqual(["win"]);
  });

  it("lit previousRank et calcule l’évolution du rang sur la semaine", () => {
    const standings = parsePoolStandings({
      teamKey: "a",
      rows: [
        { key: "a", rank: 1, previousRank: 3 },
        { key: "b", rank: 2, previousRank: 1 },
        { key: "c", rank: 3, previousRank: 3 },
        { key: "d", rank: 4 },
      ],
    });
    expect(standings?.rows.map(rankMovement)).toEqual([2, -1, 0, null]);
    expect(hasRankMovement(standings?.rows ?? [])).toBe(true);
  });

  it("n’affiche la colonne d’évolution que si un rang de référence existe", () => {
    const standings = parsePoolStandings({
      teamKey: "a",
      rows: [
        { key: "a", rank: 1 },
        { key: "b", rank: 2 },
      ],
    });
    expect(hasRankMovement(standings?.rows ?? [])).toBe(false);
  });

  it("libelle l’évolution du rang : gagne, perd ou stable", () => {
    expect(rankMovementLabel(2)).toBe("gagne 2 places cette semaine");
    expect(rankMovementLabel(-1)).toBe("perd 1 place cette semaine");
    expect(rankMovementLabel(0)).toBe("stable cette semaine");
    expect(rankMovementHint(2)).toBe("+2 cette semaine");
    expect(rankMovementHint(-1)).toBe("-1 cette semaine");
    expect(rankMovementHint(0)).toBe("= cette semaine");
  });

  it("libelle chaque issue de la forme V, N ou D (défaite jamais en V)", () => {
    expect(
      (["win", "draw", "loss"] as const).map(federationCopy.outcomeLabel),
    ).toEqual(["V", "N", "D"]);
  });

  it("null pour une équipe absente", () => {
    expect(buildPoolTeamSeason({ standings: null, matches: [], teamKey: "z" })).toBeNull();
  });
});

describe("buildMyStandingsGroups", () => {
  it("garde les poules où je joue ou qu’un enfant suit, fusionne une poule partagée", () => {
    const groups = buildMyStandingsGroups({
      uid: "me",
      activeClubId: "club2",
      clubs: [
        club({
          teams: [
            team("a", { playerIds: ["me"] }),
            team("b", { coachIds: ["kid"] }),
            team("c", { pool: "poule-b" }),
          ],
          childNames: { kid: "Léa" },
        }),
        club({
          clubId: "club2",
          clubName: "AS Zèbre",
          teams: [team("d", { pool: "poule-z", coachIds: ["me"] })],
        }),
      ],
    });
    expect(groups.map((group) => group.clubId)).toEqual(["club2", "club1"]);
    const viroflay = groups[1]!;
    expect(viroflay.entries).toHaveLength(1);
    expect(entryLabel(viroflay.entries[0]!)).toBe("Équipe a · Équipe b");
    expect(viroflay.entries[0]!.childNames).toEqual(["Léa"]);
  });
});

describe("buildClubStandingsCategories", () => {
  it("groupe les poules par catégorie, dans l’ordre du catalogue", () => {
    const groups = buildClubStandingsCategories(
      club({
        categories: ["Seniors", "M13", "", "M15"],
        teams: [
          team("senior-b", { name: "Seniors B", category: "Seniors", pool: "p1" }),
          team("senior-a", { name: "Seniors A", category: "Seniors", pool: "p3" }),
          team("m13", { category: "M13", pool: "p2" }),
          team("loisir", { category: "", pool: "p4" }),
        ],
      }),
    );
    expect(groups.map((group) => group.category)).toEqual([
      "M13",
      "Seniors",
      "Sans catégorie",
    ]);
    expect(groups[1]!.entries.map((entry) => entry.teams[0]!.id)).toEqual([
      "senior-a",
      "senior-b",
    ]);
    // Tons calculés sur toutes les catégories du club (M15 compris).
    expect(groups.map((group) => group.tone)).toEqual(["blue", "green", "slate"]);
  });
});

describe("rangs", () => {
  it("meilleur rang des équipes suivies et médailles", () => {
    const standings = parsePoolStandings({
      teamKey: "a",
      rows: [
        { key: "a", rank: 3 },
        { key: "b", rank: 1 },
        { key: "c", rank: 2 },
      ],
    });
    expect(bestStandingRank(standings, new Set(["a", "c"]))).toBe(2);
    expect(bestStandingRank(null, new Set(["a"]))).toBeNull();
    expect(rankMedal(1)).toBe("gold");
    expect(rankMedal(4)).toBe("chocolate");
    expect(rankMedal(5)).toBeNull();
  });
});

describe("hasPartialCalendar", () => {
  it("adversaire au hand : seulement ses matchs contre nous", () => {
    expect(
      hasPartialCalendar({ isOwnTeam: false, hasFullPoolCalendar: false }),
    ).toBe(true);
  });

  it("notre équipe, volley ou rugby : calendrier complet", () => {
    expect(
      hasPartialCalendar({ isOwnTeam: true, hasFullPoolCalendar: false }),
    ).toBe(false);
    expect(
      hasPartialCalendar({ isOwnTeam: false, hasFullPoolCalendar: true }),
    ).toBe(false);
    expect(
      hasPartialCalendar({ isOwnTeam: true, hasFullPoolCalendar: true }),
    ).toBe(false);
  });

  it("adversaire en ffr : calendrier complet ; en ffhb : partiel", () => {
    expect(
      hasPartialCalendar({
        isOwnTeam: false,
        hasFullPoolCalendar: FEDERATION_PROVIDERS.ffr.hasFullPoolCalendar,
      }),
    ).toBe(false);
    expect(
      hasPartialCalendar({
        isOwnTeam: false,
        hasFullPoolCalendar: FEDERATION_PROVIDERS.ffhb.hasFullPoolCalendar,
      }),
    ).toBe(true);
  });
});

describe("poolHasNoUpcomingMatch", () => {
  const today = new Date(2026, 11, 4, 18, 30);
  const marly = "marly";

  function played(date: string | null, home = marly): PoolMatch {
    return {
      code: `P${date ?? "x"}`,
      round: 1,
      date,
      time: null,
      homeKey: home,
      homeName: home,
      awayKey: "x",
      awayName: "x",
      venue: null,
      score: {
        home: 3,
        away: 0,
        sets: [],
        forfeitByHome: false,
        forfeitByAway: false,
        isDraw: false,
      },
    };
  }

  it("tous les matchs de l’équipe sont passés : vrai", () => {
    expect(
      poolHasNoUpcomingMatch(
        [played("2026-10-03"), played("2026-12-03")],
        marly,
        today,
      ),
    ).toBe(true);
  });

  it("un match aujourd’hui ou à venir : faux", () => {
    expect(
      poolHasNoUpcomingMatch(
        [played("2026-10-03"), played("2026-12-04")],
        marly,
        today,
      ),
    ).toBe(false);
    expect(poolHasNoUpcomingMatch([played("2027-01-09")], marly, today)).toBe(
      false,
    );
  });

  it("un match non programmé : faux", () => {
    expect(
      poolHasNoUpcomingMatch([played("2026-10-03"), played(null)], marly, today),
    ).toBe(false);
  });

  it("aucun match de l’équipe : faux", () => {
    expect(poolHasNoUpcomingMatch([], marly, today)).toBe(false);
    expect(
      poolHasNoUpcomingMatch([played("2026-10-03", "autre")], marly, today),
    ).toBe(false);
  });

  it("les matchs des autres équipes n’entrent pas en compte", () => {
    expect(
      poolHasNoUpcomingMatch(
        [played("2026-10-03"), played("2027-01-09", "autre")],
        marly,
        today,
      ),
    ).toBe(true);
  });
});

describe("entryKeyForTeam", () => {
  it("trouve la poule de l’équipe du lien, dans son club seulement", () => {
    const entry = (clubId: string, pool: string, teamId: string) => ({
      key: `${clubId}|${pool}`,
      clubId,
      clubName: clubId,
      teams: [team(teamId, { clubId, pool })],
      childNames: [],
    });
    const entries = [entry("c1", "p1", "t1"), entry("c2", "p2", "t2")];
    expect(entryKeyForTeam(entries, "c2", "t2")).toBe("c2|p2");
    expect(entryKeyForTeam(entries, "c1", "t2")).toBeNull();
    expect(entryKeyForTeam([], "c1", "t1")).toBeNull();
  });
});
