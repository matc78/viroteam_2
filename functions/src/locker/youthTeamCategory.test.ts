import test from "node:test";
import assert from "node:assert/strict";
import {
  isUnder15TeamCategory,
  isYouthTeamCategory,
  memberHasUnder15Team,
  under15TeamCategoriesForSport,
} from "./youthTeamCategory";

// Table de cas copiée de `test/utils/youth_team_category_test.dart` (parité).

test("U15 : catégories identiques à la version Dart", () => {
  const cases: Array<[string | null, boolean]> = [
    // accepte U/M/- jusqu'à 15
    ["U7", true],
    ["U14", true],
    ["U15", true],
    ["M13", true],
    ["M15", true],
    ["-15", true],
    ["U12 Filles", true],
    // refuse les catégories 16 ans et plus
    ["U16", false],
    ["M16", false],
    ["-18", false],
    ["Sénior", false],
    ["Loisir", false],
    [null, false],
    ["", false],
    // plages tennis : 13/14 oui, 15/16 non
    ["13/14 ans", true],
    ["11/12 ans", true],
    ["15/16 ans", false],
    ["17/18 ans", false],
    // libellés nominaux judo / natation / galaxies
    ["Benjamin", true],
    ["Minime", true],
    ["Cadet", false],
    ["Avenirs", true],
    ["Juniors 1", false],
    ["Galaxie Rouge", true],
  ];
  for (const [category, expected] of cases) {
    assert.equal(isUnder15TeamCategory(category), expected, `catégorie ${String(category)}`);
  }
});

test("isYouthTeamCategory (plafond chat ≤ 13) : U13 oui, U14/U15 non", () => {
  assert.equal(isYouthTeamCategory("U13"), true);
  assert.equal(isYouthTeamCategory("U14"), false);
  assert.equal(isYouthTeamCategory("U15"), false);
  assert.equal(isYouthTeamCategory("M13"), true);
  assert.equal(isYouthTeamCategory("13/14 ans"), false);
});

test("memberHasUnder15Team : comme la version Dart", () => {
  assert.equal(memberHasUnder15Team({ teams: [] }), false);
  assert.equal(
    memberHasUnder15Team({ teams: [{ category: "U18" }, { category: "U14" }] }),
    true
  );
  assert.equal(
    memberHasUnder15Team({ teams: [{ category: "U18" }, { category: "Sénior" }] }),
    false
  );
  assert.equal(memberHasUnder15Team({ teams: [{ category: null }, { category: "" }] }), false);
  assert.equal(memberHasUnder15Team({ teams: [{ category: "Poussin" }], sport: "judo" }), true);
});

test("under15TeamCategoriesForSport : football jusqu'à U15, rugby jusqu'à M14", () => {
  const football = under15TeamCategoriesForSport("football");
  assert.ok(football.includes("U15"));
  assert.ok(football.includes("U7"));
  assert.ok(!football.includes("U16"));
  assert.ok(!football.includes("Sénior"));
  const rugby = under15TeamCategoriesForSport("rugby");
  assert.ok(rugby.includes("M14"));
  assert.ok(!rugby.includes("M16"));
});
