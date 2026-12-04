# Synchro fédération multi-sports + handball — plan d'implémentation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Rendre la synchro fédération (aujourd'hui FFVB seulement) multi-fournisseurs, puis ajouter le handball (FFHandball, `ffhb`) dans les Functions, l'app et le portail.

**Architecture:**
- Un registre de fournisseurs (`functions/src/federation/providers.ts`) isole tout ce qui dépend d'une fédération : lecture du lien, lecture des données, champs stockés sur le lien.
- Le reste du socle ne connaît plus que des types communs (`federationTypes.ts`) : sync, callables, planificateur, plan de synchro.
- Côté app et portail, un descripteur de fournisseur choisit les textes, les colonnes de classement et la gestion des nuls.

**Tech Stack:** Cloud Functions TypeScript (`node --test`), Flutter/Riverpod (FVM 3.44.8), Next.js + vitest.

**Spec:** `docs/superpowers/specs/2026-12-03-federations-multisport-handball-design.md` (à lire avant chaque tâche), plus la spec actuelle `docs/specs/viroteam_v2_federation_sync_spec.md`.

## Global Constraints

- Tout en français : code, commentaires, textes, commits. `///` en tête de chaque fonction ou méthode publique Dart, JSDoc en TS.
- Volley sans régression : ids d'événements `ffvb_{teamId}_{code}`, champs de `teams.federation` et documents existants lus tels quels, aucune migration. Les tests FFVB existants restent verts sans changer leurs attentes.
- On n'appelle jamais le lien brut collé : uniquement des URL reconstruites à partir de segments validés par regex.
- Aucun contournement de protection. Pas d'appel à `wp-json/competitions/v1/computeBlockAttributes` (contenu obfusqué). User-Agent `ViroTeam-sync`, délai de 15 s, `redirect: "error"`, comme `ffvbFetch.ts`.
- Une synchro FFHB fait 3 requêtes : page de poule, page équipe, iCal.
- App :
  - textes via `AppCopy`, jamais de littéral FR ni de « FFVB » en dur dans un widget ;
  - couleurs via `context.viroPalette` (sauf `ViroColors.success/warning/error`) ;
  - icônes `ViroIcon` ;
  - toute tuile modifiée garde son test dans `test/widgets/lists/`.
- Portail : tokens de `globals.css`, primitives `components/ui`, textes dans `src/lib/copy`.
- Functions : ne pas créer de nouvelle callable. Les 4 callables existantes gardent leur nom et leur contrat (`url`, `teamKey`, `excludedMemberIds`, `deleteImportedMatches`).
- Commits `:<gitmoji>: description en français`, **seulement si l'utilisateur a autorisé les commits pour cette exécution** ; sinon, sauter les étapes de commit.
- Commandes :
  - Functions : `cd functions; npm test` (build tsc + node --test) ;
  - app : `fvm flutter analyze --no-fatal-infos` et `fvm flutter test` ;
  - portail : `cd portal; npm run lint; npm test`.

## Review Focus

1. **Lien FFVB collé pour un club de hand, ou l'inverse** : refus clair (« Ce lien est une poule FFVB, ton club est en handball »), rien n'est écrit. Test dans la tâche 5.
2. **Match FFHB reporté sans date** (`date: null`, journée 22 de la fixture) : ignoré à la création, et un événement déjà créé n'est pas effacé (il passe en `missing`). Test dans la tâche 3, plus un test `planTeamSync` dans la tâche 1.
3. **Match nul** (fixture `r2eq.html`, 2026-11-08) : `isDraw` partout, ni vert ni rouge dans la forme, le parcours et le planning, et compté en N. Tests dans les tâches 3, 7 et 9.
4. **Équipes d'une autre poule** : la page de poule FFHB liste dans `calendar-button` les équipes de **toute la compétition**. Seules celles du classement de la poule sont proposées. Test dans la tâche 3.
5. **Re-liaison vers une nouvelle poule** (changement de phase) : les anciens événements restent, sans doublon, et le rappel « nouvelle poule » disparaît après la re-liaison. Tests dans les tâches 1 et 8.

---

## File Structure

**Functions** (`functions/src/federation/`)

| Fichier | Rôle |
|---|---|
| `federationTypes.ts` (nouveau) | Types communs : `PoolStandingRow`, `PoolMatch`, `PoolMatchScore`, `PoolData`, `PoolTeam`, `MatchOutcome`, `FederationProviderId`. `ffvbParser.ts` les ré-exporte pour ne pas casser ses imports. |
| `federationSyncUtils.ts` | Plan de synchro rendu indépendant du fournisseur. |
| `ffhbUrl.ts`, `ffhbParser.ts`, `ffhbFetch.ts` (nouveaux) | Fournisseur handball. Tests `ffhbParser.test.ts`. |
| `providers.ts` (nouveau) | Registre `FederationProvider` (ffvb, ffhb), choix selon l'URL et le sport. Tests `providers.test.ts`. |
| `federationSync.ts`, `federationCallables.ts`, `federationScheduler.ts` | Branchés sur le registre. |
| `__fixtures__/` | Ajout de `ffhb_r2m_poule.html`, `ffhb_r2m_equipe.html`, `ffhb_r2m.ics`, `ffhb_u13m_poule.html`, `ffhb_n3m_poule.html`. |

Les fixtures sont copiées depuis `C:\Users\matia\AppData\Local\Temp\claude\s\334622101821\scratchpad\fed\ffhb\` :

| Copie dans `__fixtures__/` | Source | Page |
|---|---|---|
| `ffhb_r2m_poule.html` | `r2.html` | poule R2M Île-de-France 2026-2027, en cours |
| `ffhb_r2m_equipe.html` | `r2eq.html` | équipe AS CHELLES, `ext_equipeId` 2119647 |
| `ffhb_r2m.ics` | `r2.ics` | iCal de l'équipe |
| `ffhb_u13m_poule.html` | `p.html` | départemental 68-10 U13M 2025-2026, saison terminée |
| `ffhb_n3m_poule.html` | `n3.html` | Nationale 3 masculine 2026-2027 |

Ce dossier temporaire peut être vidé. **Si les fichiers ont disparu**, les re-télécharger depuis les URL de la spec avec `curl -A ViroTeam-sync`.

**App**
- `lib/services/federation/federation_provider.dart` (nouveau) : enum `FederationProvider`.
- Modifiés :
  - modèle et service : `lib/models/team_federation.dart`, `lib/constants/firestore_fields.dart`, `lib/utils/sport_emoji.dart` ;
  - textes : `lib/copy/app_copy_standings.dart` ;
  - liaison : `lib/features/teams/widgets/{manage_team_card,team_federation_link_sheet,team_federation_section,team_card_header}.dart` ;
  - classement et saison : `lib/services/standings/pool_team_season.dart`, `lib/features/standings/**`, `lib/widgets/lists/{team_standing_list_tile,pool_match_list_tile}.dart` ;
  - planning : `lib/features/planning/utils/planning_event_display.dart`.

**Portail**
- Types et logique : `portal/src/lib/standings/{standingsTypes,poolTeamSeason}.ts`, `portal/src/lib/copy/federationCopy.ts`.
- Composants : `portal/src/components/{dashboard,standings,family}/…` (listés dans les tâches 10 et 11).
- Pages : `portal/src/app/**/standings/page.tsx`.

---

### Task 1: Types communs et plan de synchro indépendant du fournisseur

**Files:**
- Create: `functions/src/federation/federationTypes.ts`
- Modify: `functions/src/federation/ffvbParser.ts` (types déplacés puis ré-exportés), `functions/src/federation/federationSyncUtils.ts`, `functions/src/federation/ffvbParser.ts:parseStandingsHtml` (remplir les nouveaux champs à 0 / `[]`)
- Test: `functions/src/federation/federationSyncUtils.test.ts`

**Interfaces:**
- Produces :
  - `type FederationProviderId = "ffvb" | "ffhb"` et `const FEDERATION_PROVIDER_IDS: readonly FederationProviderId[]` ;
  - `type MatchOutcome = "win" | "draw" | "loss"` ;
  - `PoolStandingRow` = champs actuels, plus `drawn: number`, `scoreFor: number`, `scoreAgainst: number` et `recentResults: MatchOutcome[]` (du plus ancien au plus récent ; `[]` si non publié) ;
  - `PoolTeam = { key: string; name: string; externalIds?: Record<string, string> }` ;
  - `PoolData = { poolLabel: string; standings: PoolStandingRow[]; matches: PoolMatch[]; teams?: PoolTeam[] }`. `teams` est absent au volley, où `poolTeams()` les déduit ;
  - `federationEventId(provider: FederationProviderId, teamId: string, matchCode: string): string` ;
  - `isImportedFederationEvent(eventId: string, source: unknown, teamId: string): boolean`, vrai pour toute `source` du registre dont le préfixe `${source}_${teamId}_` correspond ;
  - `planTeamSync({ provider, teamId, teamKey, matches, existing, previousMatches? })` ;
  - `poolTeams(data: PoolData)` renvoie `data.teams` si présent (ordre du classement), sinon le comportement actuel. Les appelants passent maintenant `PoolData`.

- [ ] **Step 1 : écrire les tests qui échouent** (ajouts dans `federationSyncUtils.test.ts`) :
  - `federationEventId("ffvb", "t1", "1MB-A026")` vaut toujours `"ffvb_t1_1MBA026"` (non-régression) ;
  - `federationEventId("ffhb", "t1", "2629220")` vaut `"ffhb_t1_2629220"` ;
  - `isImportedFederationEvent("ffhb_t1_2629220", "ffhb", "t1")` est vrai ;
  - `isImportedFederationEvent("ffhb_t1_2629220", "ffvb", "t1")` est faux ;
  - `isImportedFederationEvent("ffhb_t2_x", "ffhb", "t1")` est faux ;
  - `planTeamSync` avec `provider: "ffhb"` : un match nul `home 28 / away 28` donne `score: { us: 28, them: 28, sets: [] }` et un id `ffhb_…` ;
  - `planTeamSync` avec un match sans date dont l'événement existe déjà : l'événement est dans `missing` et pas dans `updates` ;
  - re-liaison vers une autre poule (`previousMatches: []`, existants d'une ancienne poule) : les anciens ids sont dans `missing`, aucun n'est dans `creates`, et les nouveaux matchs sont tous créés.
- [ ] **Step 2 : lancer et vérifier l'échec.** `cd functions; npm test`, qui échoue à la compilation (signatures).
- [ ] **Step 3 : implémenter.**
  - Déplacer les types dans `federationTypes.ts`. `ffvbParser.ts` fait `export type { … } from "./federationTypes"`.
  - `parseStandingsHtml` remplit `drawn: 0`, `scoreFor: 0`, `scoreAgainst: 0` et `recentResults: []`.
  - Mettre à jour les appels dans `federationSync.ts` et `federationCallables.ts` (passer `provider: "ffvb"` pour l'instant), sans autre changement.
- [ ] **Step 4 : vérifier.** `cd functions; npm test` passe en entier, `ffvbParser.test.ts` et `ffvbMatchSheet.test.ts` compris.
- [ ] **Step 5 : commit.** `:recycle: rend le plan de synchro fédérale indépendant du fournisseur`

### Task 2: Lien FFHandball

**Files:**
- Create: `functions/src/federation/ffhbUrl.ts`
- Test: `functions/src/federation/ffhbParser.test.ts` (fichier partagé avec la tâche 3)

**Interfaces:**
- Produces :
  - `FFHB_PROVIDER = "ffhb"` ;
  - `type FfhbPoolRef = { seasonSlug: string; level: "departemental" | "regional" | "national"; competition: string; competitionId: string; pool: string }`. Exemple : `seasonSlug` `"saison-2026-2027-22"`, `competition` `"regionale-2-masculine-32418"`, `competitionId` `"32418"`, `pool` `"190525"` ;
  - `parseFfhbUrl(raw: unknown): FfhbPoolRef | null` ;
  - `ffhbPoolUrl(ref)`, `ffhbTeamUrl(ref, extEquipeId)` et `ffhbIcsUrl(ref, extStructureId)` ;
  - `ffhbSeasonLabel(ref): string`, de la forme `"2026/2027"` ;
  - `ffhbPoolKey(ref): string`, de la forme `"ffhb|{seasonSlug}|{competitionId}|{pool}"`.

- [ ] **Step 1 : écrire le test qui échoue**, `parseFfhbUrl accepte une page de poule et ses variantes` :
  - pour `https://www.ffhandball.fr/competitions/saison-2026-2027-22/regional/regionale-2-masculine-32418/poule-190525/` : `deepEqual` avec la référence ci-dessus, et `ffhbPoolUrl(ref)` renvoie exactement cette URL ;
  - les suffixes `journee-3/` et `classements/`, l'absence de `/` final et `http://ffhandball.fr/...` donnent la même référence ;
  - le niveau `departemental` (`…/saison-2025-2026-21/departemental/68-10-u13m-excellence-departementale-28665/poule-169444/`) donne `competitionId` `"28665"` ;
  - renvoient `null` : `…/equipe-2119647/` sans poule, un autre hôte, un niveau inconnu (`pro`), un segment contenant `..` ou `%2F`, `"pas un lien"` ;
  - `ffhbTeamUrl(ref, "2119647")` = `https://www.ffhandball.fr/competitions/saison-2026-2027-22/regional/regionale-2-masculine-32418/equipe-2119647/` ;
  - `ffhbIcsUrl(ref, "3103")` = `https://competition-calendar.ffhandball.fr/c-32418/s-3103.ics` ;
  - `ffhbSeasonLabel(ref)` = `"2026/2027"`.
- [ ] **Step 2 : lancer et vérifier l'échec** (module absent).
- [ ] **Step 3 : implémenter `ffhbUrl.ts`.**
  - Hôtes acceptés : `www.ffhandball.fr` et `ffhandball.fr`.
  - Regex de chemin, ancrée : `^/competitions/(saison-(\d{4})-(\d{4})-\d+)/(departemental|regional|national)/([a-z0-9-]+-(\d+))/poule-(\d+)(?:/(?:journee-\d+|classements))?/?$`.
  - Les URL sont reconstruites à partir des seuls segments capturés.
- [ ] **Step 4 : vérifier** que `npm test` passe.
- [ ] **Step 5 : commit.** `:sparkles: lit les liens de poule FFHandball`

### Task 3: Lecture des données FFHandball

**Files:**
- Create: `functions/src/federation/ffhbParser.ts` et les fixtures listées dans File Structure
- Test: `functions/src/federation/ffhbParser.test.ts`

**Interfaces:**
- Consumes : les types de la tâche 1 et `poolTeamKey` de `ffvbParser.ts`.
- Produces :
  - `readSmartfireComponent(html: string, name: string): Record<string, unknown> | null`. Il cherche `<smartfire-component name='{name}' … attributes="…">`, décode `&quot; &#039; &lt; &gt; &amp;`, puis fait `JSON.parse`. Il renvoie `null` si le composant est absent ou illisible ;
  - `type FfhbPoolPage = { poolLabel: string; standings: PoolStandingRow[]; teams: PoolTeam[] }`. Dans `teams`, `externalIds` vaut `{ equipeId, extEquipeId, extStructureId }` ;
  - `parseFfhbPoolPage(html: string): FfhbPoolPage` ;
  - `parseFfhbTeamMatches(html: string, teams: PoolTeam[]): PoolMatch[]` ;
  - `parseFfhbIcsVenues(ics: string): Map<string, string>`, qui associe un `ext_rencontreId` à la salle `"NOM, RUE CP, VILLE"`.

Correspondances vérifiées sur les fixtures :

**Classement**
- Source : `competitions---mini-classement-or-ads.classements[]`, avec repli sur `competitions---classement`.
- Champs : `place` → `rank`, `point` → `points`, `joue` → `played`, `gagne` → `won`, `nul` → `drawn`, `perdu` → `lost`, `butPlus` → `scoreFor`, `butMoins` → `scoreAgainst`.
- `dernieresRencontres` vaut par exemple `"-1;1;0;-1;1"`, du plus ancien au plus récent. On le convertit : `1` → win, `0` → draw, `-1` → loss.
- `equipe_libelle` → `name`, et `key = poolTeamKey(name)`.
- Les champs volley valent 0.

**Équipes de la poule**
- Source : `competitions---calendar-button.equipes[]`, en ne gardant que `pouleId === competitions---poule-selector.selected_poule.id` (`"244033"` dans la fixture R2M).
- `calendar-button` contient les équipes de **toutes** les poules de la compétition (`pouleId` 244033 et 244034). Ce filtre reste valable en début de saison, même si le classement est encore vide.
- Ordre : rang du classement (jointure `equipes[].id` = `classements[].equipeId`), puis nom.
- `externalIds` = `{ equipeId: id, extEquipeId: ext_equipeId, extStructureId: ext_structureId }`.

**Intitulé**
- Format : `"{page-header.title} · {competitions---poule-selector.selected_poule.libelle}"`.
- Exemple : `"REGIONALE 2 MASCULINE · R2M POULE 1"`.

**Matchs**
- Source : `competitions---rencontre-list.rencontres[]` de la page équipe.
- `ext_rencontreId` → `code`, `journeeNumero` → `round`.
- `date` vaut par exemple `"2026-09-12T21:00:00+02:00"`, déjà en heure de Paris : `date` = 10 premiers caractères, `time` = caractères 11 à 15. Si la date vaut `null`, `date` et `time` valent `null`.
- `equipe1` reçoit. On cherche les noms et les clés dans `teams` via `equipe1Id`/`equipe2Id` = `externalIds.equipeId`, avec repli sur `poolTeamKey(equipeXLibelle)`.
- Le score se lit si les deux valeurs ne sont pas `null` : `{ home, away, sets: [] }`, en nombres.
- `venue` vaut `null` ici : il est rempli par la tâche 4.

**iCal**
- Déplier les lignes (une ligne qui commence par un espace prolonge la précédente) avant de lire.
- L'id vient de `URL:` (`rencontre-(\d+)`), la salle de `LOCATION:` (on retire les `\,`).

Étapes :

- [ ] **Step 1 : écrire les tests qui échouent.** Ils lisent les fixtures en UTF-8.
  - `parseFfhbPoolPage(ffhb_r2m_poule.html)` :
    - `poolLabel === "REGIONALE 2 MASCULINE · R2M POULE 1"` ;
    - `standings[0]` contient `{ rank: 1, name: "LE CHESNAY YHB 1B", points: 22, played: 8, won: 7, drawn: 0, lost: 1, scoreFor: 255, scoreAgainst: 191 }` et `recentResults` = 5 fois `"win"` ;
    - la ligne `AS CHELLES` a `recentResults` = `["loss","win","draw","loss","win"]` ;
    - `teams.length === standings.length`, `teams` ne contient ni « TORCY HB MLV 1B » ni « AS BONDY » (autre poule), et AS CHELLES a `extEquipeId: "2119647"`, `extStructureId: "3103"`.
  - `parseFfhbPoolPage` donne un classement non vide sur `ffhb_u13m_poule.html` et sur `ffhb_n3m_poule.html`.
  - `parseFfhbTeamMatches(ffhb_r2m_equipe.html, teams)` :
    - 22 matchs ;
    - le premier vaut `{ code: "2629220", round: 1, date: "2026-09-12", time: "21:00", homeName: "AS CHELLES", awayName: "ENT. CHAVILLE - MEUDON", score: { home: 32, away: 23, sets: [] } }` ;
    - exactement un match a `score.home === score.away` ;
    - celui de la journée 22 a `date: null`, `time: null`, `score: null`.
  - `parseFfhbIcsVenues(ffhb_r2m.ics).get("2629220")` vaut `"GERARD GALLAIS, RUE EMILE GUERRY 77500, CHELLES"`.
  - `readSmartfireComponent("<p>rien</p>", "x")` vaut `null`.
- [ ] **Step 2 : lancer et vérifier l'échec.**
- [ ] **Step 3 : implémenter `ffhbParser.ts`** avec des fonctions pures, sans dépendance nouvelle.
- [ ] **Step 4 : vérifier** que `npm test` passe.
- [ ] **Step 5 : commit.** `:sparkles: lit classement, matchs et salles des poules FFHandball`

### Task 4: Registre des fournisseurs et lecture réseau FFHB

**Files:**
- Create: `functions/src/federation/ffhbFetch.ts`, `functions/src/federation/providers.ts`
- Modify: `functions/src/federation/ffvbFetch.ts` (exporter le `fetch` texte commun ou le dupliquer en UTF-8 pour FFHB)
- Test: `functions/src/federation/providers.test.ts`

**Interfaces:**
- Consumes : tâches 1 à 3, et les fonctions FFVB existantes (`parseFfvbUrl`, `fetchFfvbPoolCached`, `enrichMatchVenues`, `ffvbCalendarUrl`, `ffvbPoolKey`).
- Produces (`providers.ts`) :

```ts
export type FederationLinkBase = {
  provider: FederationProviderId; teamKey: string; teamName: string;
  linkedBy: string | null; excludedMemberIds: string[];
};
export interface FederationProvider<Ref> {
  id: FederationProviderId;
  /** Libellé court affiché dans les erreurs (« FFVB », « FFHandball »). */
  label: string;
  /** Clés de sport normalisées acceptées (`volley`, `handball`). */
  sportKeys: string[];
  parseUrl(raw: unknown): Ref | null;
  canonicalUrl(ref: Ref): string;
  /** Classement + équipes de la poule (aperçu et liaison). */
  fetchPool(ref: Ref, cache: PoolCache): Promise<PoolData>;
  /** Champs propres au fournisseur écrits sur `teams.federation` à la liaison. */
  linkFields(ref: Ref, team: PoolTeam): Record<string, unknown>;
  /** Relit la référence depuis `teams.federation` ; `null` si incomplète. */
  readRef(raw: Record<string, unknown>): Ref | null;
  /** Données de synchro : classement + matchs de l'équipe, salles enrichies. */
  fetchSyncData(params: { ref: Ref; raw: Record<string, unknown>; teamKey: string;
    cache: PoolCache; previousVenues: Map<string, string | null> }): Promise<PoolData>;
}
export function providerForUrl(raw: unknown): { provider: FederationProvider<unknown>; ref: unknown } | null;
export function providerById(id: unknown): FederationProvider<unknown> | null;
/** Vrai si le sport du club (non renseigné = accepté) correspond au fournisseur. */
export function providerMatchesSport(provider: FederationProvider<unknown>, sport: unknown): boolean;
```

Contenu des deux fournisseurs :
- **`ffvb`** reprend le code actuel. `linkFields` = `{ season, codent, pool }`. `fetchSyncData` = `fetchFfvbPoolCached`, puis `enrichMatchVenues`.
- **`ffhb`** :
  - `linkFields` = `{ season: ffhbSeasonLabel, seasonSlug, level, competition, competitionId, pool, extTeamId, extStructureId }` ;
  - `fetchPool` lit la page de poule ;
  - `fetchSyncData` lit la page de poule (via le cache), la page équipe et l'iCal, puis remplit `venue` à partir de l'iCal. Une salle absente de l'iCal garde `previousVenues`.
  - Un iCal en erreur n'empêche pas la synchro : on journalise et on garde les salles précédentes.
  - Une page de poule sans classement ni équipes lève `FederationFetchError`.

Classe d'erreur :
- `FederationFetchError` remplace `FfvbFetchError` comme classe commune.
- `FfvbFetchError` reste exporté comme alias, pour garder les tests existants.

- [ ] **Step 1 : écrire les tests qui échouent** (`providers.test.ts`) :
  - `providerForUrl("https://www.ffvbbeach.org/ffvbapp/resu/vbspo_calendrier.php?saison=2026/2027&codent=PTIDF78&poule=1MB")?.provider.id === "ffvb"` ;
  - le lien R2M FFHB donne `"ffhb"` ;
  - `providerForUrl("https://www.fff.fr/…")` vaut `null` ;
  - `providerMatchesSport(ffhb, "Handball") === true`, `providerMatchesSport(ffhb, "volleyball") === false` et `providerMatchesSport(ffvb, "beach-volley") === true` ;
  - `providerMatchesSport(ffhb, null) === true`, et de même avec une chaîne vide ;
  - `ffhb.readRef(ffhb.linkFields(ref, team))` redonne `ref` ;
  - `ffvb.readRef({ season: "2026/2027", codent: "PTIDF78", pool: "1MB" })` redonne la référence FFVB.
- [ ] **Step 2 : lancer et vérifier l'échec.**
- [ ] **Step 3 : implémenter `providers.ts` et `ffhbFetch.ts`.**
  - Le fetch FFHB décode en UTF-8.
  - La normalisation du sport reprend les règles de `lib/utils/sport_emoji.dart` : minuscules, sans accents, sans tirets, puis `includes(sportKey)`.
- [ ] **Step 4 : vérifier** que `npm test` passe.
- [ ] **Step 5 : commit.** `:sparkles: ajoute le registre des fournisseurs fédéraux (FFVB, FFHandball)`

### Task 5: Brancher sync, callables et planificateur sur le registre

**Files:**
- Modify: `functions/src/federation/federationSync.ts`, `federationCallables.ts`, `federationScheduler.ts`
- Test: `functions/src/federation/providers.test.ts` (aides pures ajoutées ici)

**Interfaces:**
- Consumes : tâche 4.
- Produces :
  - `readFederationLink(team)` → `{ provider: FederationProvider<unknown>; ref: unknown; link: FederationLinkBase } | null` ;
  - `syncTeamFederation` : signature inchangée ;
  - `federationLinkError(provider: FederationProvider<unknown>, clubSport: unknown): string | null`, pure, qui renvoie le message de refus ou `null`.

Règles :
- **`previewFederationLink` / `linkTeamFederation`** :
  - `providerForUrl` ; si `null`, `invalid-argument` avec le message « Ce lien n'est pas une page de poule reconnue (FFVB ou FFHandball) ».
  - On lit `clubs/{clubId}.sport`. Si `providerMatchesSport` est faux, `invalid-argument` avec `federationLinkError`, par exemple « Ce lien est une poule FFHandball, mais ton club est en volleyball ».
  - Aperçu : `poolTeams(pool)`, mais on ne renvoie que `{ key, name }` au client, jamais `externalIds`.
  - Liaison : `federation = { provider, url: canonicalUrl, poolLabel, teamKey, teamName, linkedBy, linkedAt, excludedMemberIds, ...provider.linkFields(ref, picked) }`.
- **Messages d'erreur** : le nom de la fédération vient de `provider.label`, par exemple « Le site FFHandball ne répond pas, réessaie dans un moment ».
- **`syncTeamFederation`** :
  - `fetchSyncData`, puis `planTeamSync({ provider: provider.id, … })` ;
  - `existing` filtre `data.source === provider.id` ;
  - `newEventData` écrit `source: provider.id` ;
  - les documents `standings` et `matches` écrivent `provider: provider.id`.
- **`syncAllFederationTeams`** : `.where("federation.provider", "in", [...FEDERATION_PROVIDER_IDS])`. Le cache est partagé entre fournisseurs : chaque fournisseur préfixe ses clés de cache par son id.
- **`unlinkTeamFederation` / `refreshTeamFederation`** : rien de propre au fournisseur, en dehors de `readFederationLink`.

Étapes :
- [ ] **Step 1 : écrire les tests qui échouent.**
  - `federationLinkError(ffhb, "volleyball")` contient « FFHandball » et « volleyball » ;
  - `federationLinkError(ffhb, "handball") === null` ;
  - `readFederationLink` sur un objet équipe volley existant (copié d'un test actuel, `provider: "ffvb"`) donne `provider.id === "ffvb"` et la même référence qu'avant ;
  - `readFederationLink` sur un lien `ffhb` sans `extTeamId` vaut `null`.
- [ ] **Step 2 : lancer et vérifier l'échec.**
- [ ] **Step 3 : implémenter** selon les règles ci-dessus.
- [ ] **Step 4 : vérifier.**
  - `cd functions; npm test` passe.
  - `grep -rn "FFVB_PROVIDER" functions/src/federation/federation*.ts` ne renvoie plus rien (seuls `ffvb*.ts` et `providers.ts` le connaissent).
- [ ] **Step 5 : commit.** `:sparkles: synchronise les équipes de hand avec leur poule FFHandball`

### Task 6: App — fournisseur, modèle et liaison

**Files:**
- Create: `lib/services/federation/federation_provider.dart`, `test/services/federation/federation_provider_test.dart`
- Modify:
  - modèle : `lib/models/team_federation.dart`, `lib/constants/firestore_fields.dart` (`drawn`, `scoreFor`, `scoreAgainst`, `recentResults`), `lib/utils/sport_emoji.dart` (retirer `isVolleyballSport` une fois ses appels migrés) ;
  - textes : `lib/copy/app_copy_standings.dart` ;
  - liaison : `lib/features/teams/widgets/manage_team_card.dart`, `team_federation_link_sheet.dart`, `team_card_header.dart`, `team_federation_section.dart`, ainsi que tout appel listé par `grep -rn "isVolleyballSport" lib`.
- Test: `test/models/team_federation_test.dart` (créer s'il n'existe pas) et les tests de widgets existants des fichiers touchés.

**Interfaces:**
- Produces (`federation_provider.dart`) :

```dart
enum FederationProvider {
  ffvb, ffhb;
  /// Fournisseur synchronisable pour le sport du club, `null` sinon.
  static FederationProvider? forSport(String? sport);
  /// Fournisseur d'un lien stocké (`federation.provider`), `null` si inconnu.
  static FederationProvider? fromId(String? id);
  String get label;              // « FFVB », « FFHandball »
  bool get hasSets;              // ffvb seulement
  bool get allowsDraws;          // ffhb seulement
  /// Contrôle local rapide d'un lien collé (le serveur revalide).
  bool looksLikePoolLink(String value);
}
```

  - `TeamFederationLink` gagne le getter `FederationProvider? get providerKind`.
  - `PoolStandingRow` gagne `drawn`, `scoreFor`, `scoreAgainst` et `List<MatchOutcome> recentResults`.
  - `enum MatchOutcome { win, draw, loss }` est défini dans `team_federation.dart`.
  - `FederationMatchScore` gagne `bool get isDraw => us == them && !forfeitByUs && !forfeitByThem`, et `isWin` reste `us > them`.
  - `AppCopy.standings` : les textes qui contiennent « FFVB » deviennent des méthodes qui prennent un `FederationProvider`, par exemple `linkAction(p)` → « Lier le calendrier FFHandball », `urlHint(p)` → `https://www.ffhandball.fr/competitions/…` et `sheetIntro(p)` avec le domaine du site. Les appels existants passent `FederationProvider.ffvb`, ou le fournisseur du club.

Étapes :
- [ ] **Step 1 : écrire les tests qui échouent.**
  - `forSport("Handball") == ffhb`, `forSport("beach-volley") == ffvb`, `forSport("rugby") == null` et `forSport(null) == null`.
  - `ffhb.looksLikePoolLink("https://www.ffhandball.fr/competitions/saison-2026-2027-22/regional/regionale-2-masculine-32418/poule-190525/")` est vrai ; avec un lien FFVB, c'est faux.
  - `PoolStandingRow.fromMap({... "drawn": 1, "scoreFor": 222, "scoreAgainst": 216, "recentResults": ["win","win","draw","draw","loss"]})` lit les champs. Une ligne volley sans ces clés donne 0 et `[]`.
  - `FederationMatchScore(us: 28, them: 28).isDraw` est vrai.
  - Le texte de la sheet pour un club de hand contient « FFHandball » et jamais « FFVB ».
- [ ] **Step 2 : lancer et vérifier l'échec.** `fvm flutter test test/services/federation test/models`.
- [ ] **Step 3 : implémenter.**
  - `manage_team_card.dart` : `FederationProvider.forSport(club.sport) != null || team.federation != null`.
  - La sheet et le bloc utilisent `team.federation?.providerKind ?? FederationProvider.forSport(club.sport)`.
  - La vignette d'exemple dépend du fournisseur : `assets/images/standings/ffvb_link_example.jpg` reste celle du volley. Pour le hand, `ffhb_link_example.jpg` sert de **provisoire** jusqu'à la capture fournie par l'utilisateur : une copie de la vignette FFVB ne convient pas, donc si l'asset manque, on masque la vignette.
- [ ] **Step 4 : vérifier.** `fvm flutter analyze --no-fatal-infos` puis `fvm flutter test` passent.
- [ ] **Step 5 : commit.** `:sparkles: ouvre la liaison du calendrier fédéral aux clubs de hand dans l'app`

### Task 7: App — classement, saison et planning avec nuls

**Files:**
- Modify:
  - liste et tuiles : `lib/widgets/lists/team_standing_list_tile.dart`, `lib/widgets/lists/pool_match_list_tile.dart` ;
  - saison : `lib/services/standings/pool_team_season.dart`, `lib/features/standings/widgets/pool_team_season_header.dart`, `lib/features/standings/widgets/standings_header.dart` (en-têtes de colonnes) ;
  - planning : `lib/features/planning/utils/planning_event_display.dart` ;
  - réglages : `lib/config/viro_standings.dart` si une largeur de colonne s'ajoute.
- Test: `test/widgets/lists/team_standing_list_tile_test.dart`, `test/widgets/lists/pool_match_list_tile_test.dart`, `test/services/standings/pool_team_season_test.dart`

**Interfaces:**
- Consumes : tâche 6.
- Produces :
  - `PoolTeamMatch` gagne `bool get isDraw` et `MatchOutcome? get outcome`.
  - `PoolTeamSeason.form` devient un `List<MatchOutcome>`. Il vaut `row.recentResults` si non vide, sinon il est calculé depuis les matchs, comme aujourd'hui.
  - `PoolTeamSeason` gagne `homeDrawn` et `awayDrawn`.
  - `buildPoolTeamSeason({...})` (`pool_team_season.dart:170` ; même nom dans `portal/src/lib/standings/poolTeamSeason.ts:154`) reçoit en plus le fournisseur.

Règles d'affichage :
- **Tuile de classement** : Pts, J, G, P aujourd'hui. Si `allowsDraws`, on affiche Pts, J, G, **N**, P.
- **Puce de forme et tuile de match** : un nul se colore en `palette.textSecondary` sur un fond neutre. Il n'est ni `success` ni `error`.
- **En-tête de saison** :
  - si `hasSets`, rien ne change ;
  - sinon, il affiche « Buts » pour / contre (`scoreFor`/`scoreAgainst`), et le bilan domicile / extérieur inclut N quand `allowsDraws` ;
  - la répartition 3-0/3-1… et les puces de sets sont masquées hors volley.
- **Planning** : un score nul est rendu comme un nul. Le libellé passe par `AppCopy`, par exemple « Nul 28-28 ».

Étapes :
- [ ] **Step 1 : écrire les tests qui échouent.**
  - `pool_team_season_test` :
    - un nul compte dans `homeDrawn` et donne `MatchOutcome.draw` dans la forme ;
    - avec `row.recentResults = [loss, win, draw, loss, win]`, `form` est égal à cette liste.
  - `team_standing_list_tile_test` : avec `allowsDraws`, la tuile affiche la valeur `drawn`, et sans, elle ne l'affiche pas.
  - `pool_match_list_tile_test` : un match 28-28 n'utilise ni `ViroColors.success` ni `ViroColors.error`, et n'affiche aucune puce de set.
- [ ] **Step 2 : lancer et vérifier l'échec.**
- [ ] **Step 3 : implémenter.**
- [ ] **Step 4 : vérifier.** `fvm flutter analyze --no-fatal-infos` et `fvm flutter test` passent (y compris `test/theme_palette_usage_test.dart` et `test/badge_usage_test.dart`).
- [ ] **Step 5 : commit.** `:sparkles: affiche classement et saison des poules de hand (nuls, buts)`

### Task 8: App — rappel de nouvelle phase

**Files:**
- Modify: `lib/features/teams/widgets/team_federation_section.dart`, `lib/copy/app_copy_standings.dart`, plus le provider qui lit déjà les matchs de la poule (`grep -rn "MATCHES_DOC\|federationMatches\|poolMatches" lib/features lib/services` pour le trouver)
- Test: `test/features/teams/team_federation_section_test.dart` (créer s'il n'existe pas)

**Interfaces:**
- Produces : `bool poolHasNoUpcomingMatch(List<PoolMatch> matches, String teamKey, DateTime today)` dans `lib/services/standings/pool_team_season.dart`. Il renvoie vrai si l'équipe a au moins un match dans la poule et aucun match daté d'aujourd'hui ou plus tard, ni de match non programmé.

Règle : le bloc fédération de l'onglet Gérer affiche un `ViroStatusBadge` de ton `info`, cliquable, qui ouvre la sheet de liaison préremplie vide. Son texte est `AppCopy`, par exemple « Plus de match dans cette poule. Nouvelle phase ? Colle le lien de ta nouvelle poule ». Il n'y a aucune notification push.

Étapes :
- [ ] **Step 1 : écrire les tests qui échouent.**
  - Tous les matchs de l'équipe sont passés : vrai.
  - Un match à venir, ou un match `date == null` : faux.
  - Aucun match de l'équipe : faux.
- [ ] **Step 2 : lancer et vérifier l'échec.**
- [ ] **Step 3 : implémenter.**
- [ ] **Step 4 : vérifier** que `fvm flutter test` passe.
- [ ] **Step 5 : commit.** `:sparkles: propose de lier la nouvelle poule quand la phase est terminée`

### Task 9: Portail — types, fournisseur et saison

**Files:**
- Modify: `portal/src/lib/standings/standingsTypes.ts`, `portal/src/lib/standings/poolTeamSeason.ts`, `portal/src/lib/standings/standingsGroups.ts` (si `isVolleyballSport` y est utilisé), `portal/src/lib/copy/federationCopy.ts`
- Test: `portal/src/lib/standings/standings.test.ts`

**Interfaces:**
- Produces (miroir de l'app) :
  - `type FederationProviderId = "ffvb" | "ffhb"` ;
  - `federationProviderForSport(sport): FederationProviderId | null` ;
  - `FEDERATION_PROVIDERS: Record<FederationProviderId, { label: string; hasSets: boolean; allowsDraws: boolean; looksLikePoolLink(value: string): boolean }>` ;
  - `PoolStandingRow` gagne `drawn`, `scoreFor`, `scoreAgainst` et `recentResults: ("win"|"draw"|"loss")[]` ;
  - `PoolMatchScore` gagne `isDraw` ;
  - la forme de `poolTeamSeason` devient une liste d'issues, avec la même règle que l'app (`recentResults` d'abord) ;
  - `isVolleyballSport` et `looksLikeFfvbPoolLink` sont supprimés, et leurs appels remplacés.
  - `federationCopy` : fonctions du fournisseur, mêmes textes que l'app.

- [ ] **Step 1 : écrire les tests qui échouent** :
  - les mêmes cas que les tâches 6 et 7, côté TS : `forSport`, lien FFHB, ligne sans nouveaux champs, forme avec nul ;
  - `parseFederationLink({ provider: "ffhb", teamKey: "as-chelles", url: "…" })` ne vaut pas `null`.
- [ ] **Step 2 : lancer et vérifier l'échec.** `cd portal; npm test`.
- [ ] **Step 3 : implémenter.**
- [ ] **Step 4 : vérifier** que `npm run lint` et `npm test` passent.
- [ ] **Step 5 : commit.** `:sparkles: prépare le portail aux poules FFHandball`

### Task 10: Portail — écrans

**Files:**
- Modify:
  - liaison : `portal/src/components/dashboard/{DashboardShell,TeamsAdminView,TeamDetailPanel,TeamFederationSection,TeamFederationLinkDialog}.tsx` ;
  - famille : `portal/src/components/family/FamilyShell.tsx` ;
  - classements : `portal/src/components/standings/{ClubStandingsClient,StandingsTable,TeamSeasonPanel,PoolMatchList}.tsx` et leurs `.module.css` si une colonne s'ajoute ;
  - pages : `portal/src/app/(dashboard)/standings/page.tsx`, `(dashboard)/club-standings/page.tsx`, `(family)/family/standings/page.tsx`.
- Test: un test vitest de composant s'il en existe déjà pour ces fichiers ; sinon, les tests de logique de la tâche 9 suffisent.

Règles :
- Les points d'entrée s'affichent si `federationProviderForSport(club.sport)` est non nul.
- **`StandingsTable`** : si `hasSets`, colonnes Sets et Points comme aujourd'hui ; sinon, N si `allowsDraws`, puis « Buts » (`scoreFor-scoreAgainst`) et la différence.
- **`TeamSeasonPanel`** : la répartition 3-0… est réservée au volley.
- **`PoolMatchList`** : nul neutre, comme dans l'app.
- **Rappel de nouvelle phase** dans `TeamFederationSection` : même règle que la tâche 8, avec un `StatusBadge` `onClick` qui ouvre le dialog.
- **Descriptions des pages** : « Classements fédéraux des poules… » au lieu de « Classements FFVB… ».
- **Image d'exemple du dialog** : `/standings/ffhb_link_example.jpg` pour le hand, masquée si absente (même règle que l'app).

Étapes :
- [ ] **Step 1** : vérifier dans le navigateur (portail en local, `npm run dev`, base `v2-dev`), avec un club de hand de test :
  - le dialog accepte le lien R2M et refuse un lien FFVB ;
  - le tableau montre N et Buts ;
  - un club de volley ne change pas.
- [ ] **Step 2** : vérifier que `npm run lint`, `npm test` et `npm run build` passent.
- [ ] **Step 3 : commit.** `:sparkles: affiche liaison et classements FFHandball sur le portail`

### Task 11: Documentation et vérification finale

**Files:**
- Modify: `docs/specs/viroteam_v2_federation_sync_spec.md`, `CHANGELOG.md` (`[Unreleased]`), `portal/CHANGELOG.md` (`[Unreleased]`), `docs/specs/viroteam_v2_firestore_model.md` (nouveaux champs de `teams.federation` et des lignes de classement)

- [ ] **Step 1** : réécrire la spec en « Synchro fédération (multi-fournisseurs) ».
  - Garder les sections communes : parcours, données, notifications, clé d'équipe.
  - Ajouter « Source FFVB » (le contenu actuel) et « Source FFHandball », tirée de la spec du design.
  - Ajouter le changement de phase (re-liaison et rappel).
  - Retirer la limite obsolète « Le portail n'affiche ni le lien ni le classement ».
- [ ] **Step 2** : ajouter les entrées des deux CHANGELOG, du point de vue de l'utilisateur.
- [ ] **Step 3 : lancer toutes les vérifications.**
  - `cd functions; npm test` ;
  - `fvm flutter analyze --no-fatal-infos` puis `fvm flutter test` ;
  - `cd portal; npm run lint; npm test` ;
  - `cd rules-tests; npm test`, avec le JDK 21 du `CLAUDE.md`.

  Tout doit passer.
- [ ] **Step 4 : test de bout en bout sur `v2-dev`**, après déploiement des Functions dev par l'utilisateur. Avec une équipe d'un club de hand de test :
  - lier le lien R2M ;
  - vérifier que les 21 matchs datés arrivent dans le planning (le 22e n'a pas de date) et que les salles ont une adresse complète ;
  - ouvrir le classement ;
  - actualiser.
- [ ] **Step 5 : commit.** `:memo: documente la synchro fédération multi-sports (FFVB, FFHandball)`
