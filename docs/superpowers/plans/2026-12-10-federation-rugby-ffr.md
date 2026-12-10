# Synchro fédération rugby (FFR) — plan d'implémentation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal :** ajouter le fournisseur `ffr` (monclubhouse.ffr.fr) au socle de synchro fédérale : liaison d'une équipe de rugby à sa poule, import des matchs, classement avec bonus, et message « lieux non importés ».

**Architecture :** un fournisseur de plus derrière `FederationProvider` (`functions/src/federation/providers.ts`). Il lit 2 pages de poule (`/classements`, `/calendrier-resultats`) dont les données sont dans le flux RSC Next.js du HTML. L'app et le portail ajoutent `ffr` à leur miroir de fournisseurs, deux colonnes de bonus et le message sur les lieux, porté par `providesVenues`.

**Tech Stack :** TypeScript (Functions, `node --test`), Flutter/Riverpod (FVM 3.44.8), Next.js + vitest (portail).

**Spec :** `docs/superpowers/specs/2026-12-10-federation-rugby-ffr-design.md` (la lire avant toute tâche ; le socle est décrit dans `docs/superpowers/specs/2026-12-03-federations-multisport-handball-design.md`).

## Global Constraints

- Tout en **français** (code, commentaires, docs). `///` (Dart) ou `/** */` (TS) en tête de chaque fonction publique.
- **Aucun appel** à une URL `/…/match/…`, `/clubs/…` ou `/api/…` de monclubhouse.ffr.fr. Seules URL appelées : `https://monclubhouse.ffr.fr/{regionales/{ligue}|nationales}/{competition}/{phaseSlug}-{phaseId}[/{pool}]/classements` et `…/calendrier-resultats`, reconstruites depuis des segments validés, jamais le lien brut.
- Requêtes : User-Agent `FFVB_USER_AGENT` (`ViroTeam-sync`), délai `FFVB_FETCH_TIMEOUT_MS`, `redirect: "error"`, erreurs en `FederationFetchError` (tous dans `ffvbFetch.ts`).
- Ids d'événements : `ffr_{teamId}_{idRencontre}`, `source: "ffr"`. Ids `ffvb_…` / `ffhb_…` inchangés.
- Le lieu des matchs FFR vaut toujours `null`, et un `location` saisi par le coach n'est jamais écrasé.
- Textes de l'app via `AppCopy` (tutoiement, apostrophe typographique `’`), portail via `federationCopy.ts`. Textes exacts :
  - `venuesNotProvided` : « Les lieux des matchs ne sont pas importés : on n’a pas encore l’accord de la FFR pour les récupérer. Ajoute-les toi-même depuis le planning. » (le sigle vient de `provider.label`).
  - `venueToFill` : « Lieu à renseigner : la FFR ne le fournit pas encore. »
- App : `ViroIcon`/`ViroIcons`, `context.viroPalette`, `ViroSpacing` ; pas de `Color(0x…)`, d'`Icons.*` ni de littéral FR dans un widget. Portail : tokens de `globals.css`, primitives `components/ui`.
- Champs Firestore : constantes dans `lib/constants/firestore_fields.dart`.
- Pas de nouvelle dépendance npm ou pub.
- **Commits** : seulement si l'utilisateur l'a demandé explicitement (CLAUDE.md). Sinon, sauter les étapes « Commit ». Format `:<gitmoji>: <description en français>`.
- Pas de feature flag.

## Review Focus

1. **Phase à poule unique** (URL sans `{pool}`, ex. Elite 1 Féminine) : liaison, synchro et clé de poule fonctionnent, et l'URL canonique reste sans id de poule. → tests en Tâche 1 et Tâche 2 (fixture `ffr_elite1f_*`).
2. **Match « En instance »** ou à venir : pas de score importé (ni 0-0), il reste dans le planning. → test en Tâche 2.
3. **Changement d'heure** : un match du 25/10 à 14:00Z doit s'afficher à 15:00 et un match de septembre à 15:00Z à 17:00 (Europe/Paris). → test en Tâche 2.
4. **Lieu saisi par le coach** sur un match `ffr` : la synchro suivante ne l'efface pas. → test en Tâche 3.
5. **Page FFR changée** (200 sans `rankingData` / `calendarResultsData`) : erreur de synchro (`FederationFetchError`), pas « poule vide » qui supprimerait les matchs. → test en Tâche 3.

---

### Task 1 : Lien FFR (Functions)

**Files :**
- Create : `functions/src/federation/ffrUrl.ts`
- Modify : `functions/src/federation/federationTypes.ts` (`FederationProviderId`, `FEDERATION_PROVIDER_IDS`)
- Test : `functions/src/federation/ffrUrl.test.ts`

**Interfaces :**
- Produces :
  - `type FfrLevel = "regionales" | "nationales"`
  - `type FfrPoolRef = { level: FfrLevel; league: string | null; competition: string; phaseSlug: string; phaseId: string; pool: string | null }` (`league` non nul si et seulement si `level === "regionales"`)
  - `parseFfrUrl(raw: unknown): FfrPoolRef | null`
  - `ffrPoolUrl(ref): string` (sans suffixe, URL canonique affichée), `ffrStandingsUrl(ref): string` (`…/classements`), `ffrCalendarUrl(ref): string` (`…/calendrier-resultats`)
  - `ffrPoolKey(ref): string` = `` `ffr|${phaseId}|${pool ?? "-"}` ``
  - `FederationProviderId` = `"ffvb" | "ffhb" | "ffr"`

- [ ] **Step 1 : écrire les tests** `ffrUrl.test.ts` (style de `ffhbParser.test.ts`) :
  - `parseFfrUrl("https://monclubhouse.ffr.fr/regionales/occitanie/occitanie-regionale-2-championnat-territorial/qualification-50089/72886")` → `{ level: "regionales", league: "occitanie", competition: "occitanie-regionale-2-championnat-territorial", phaseSlug: "qualification", phaseId: "50089", pool: "72886" }`, et le même résultat avec les suffixes `/classements`, `/calendrier-resultats`, un `/` final et `http://`.
  - `…/nationales/federale-1/qualification-50112/72959` → `{ level: "nationales", league: null, competition: "federale-1", phaseSlug: "qualification", phaseId: "50112", pool: "72959" }`.
  - `…/nationales/elite-1-feminine/qualification-50150/classements` → `pool: null` ; `ffrPoolUrl` de cette ref = `https://monclubhouse.ffr.fr/nationales/elite-1-feminine/qualification-50150`.
  - `ffrStandingsUrl` / `ffrCalendarUrl` d'une ref régionale = URL canonique + `/classements` / `/calendrier-resultats`.
  - Refusés (`null`) : `…/occitanie-regionale-2-championnat-territorial/match/1578072`, `…/clubs/sidobre-montagne-xv/competitions/…`, `https://competitions.ffr.fr/…`, `https://evil.example/regionales/…`, un chemin contenant `..` ou `%2f`, `/regionales/occitanie/x` (sans phase), une valeur non chaîne.
  - `ffrPoolKey` : `"ffr|50089|72886"` et `"ffr|50150|-"`.
- [ ] **Step 2 : lancer** `cd functions && npm test` → les nouveaux tests échouent (module absent).
- [ ] **Step 3 : implémenter `ffrUrl.ts`** sur le modèle de `ffhbUrl.ts`. Seul hôte accepté : `monclubhouse.ffr.fr`. Regex de chemin :
  `^\/(?:regionales\/([a-z0-9-]+)|nationales)\/([a-z0-9-]+)\/([a-z0-9-]+?)-(\d+)(?:\/(\d+))?(?:\/(?:classements|calendrier-resultats))?\/?$`
  Ajouter `"ffr"` à `FederationProviderId` et à `FEDERATION_PROVIDER_IDS`.
- [ ] **Step 4 : lancer** `npm test` (dans `functions/`) → tout passe, y compris `federationSyncUtils.test.ts` (non-régression des ids `ffvb_` / `ffhb_`).
- [ ] **Step 5 : commit** `:sparkles: lit les liens de poule FFR (monclubhouse)`.

### Task 2 : Lecture des pages FFR (Functions)

**Files :**
- Create : `functions/src/federation/ffrParser.ts`
- Modify : `functions/src/federation/federationTypes.ts` (`PoolStandingRow` + `bonusOffensive`, `bonusDefensive`), `ffvbParser.ts` et `ffhbParser.ts` (mettre ces deux champs à `0` là où les lignes sont construites), `ffhbParser.ts` (exporter `toParisDateTime`)
- Test : `functions/src/federation/ffrParser.test.ts` (fixtures `__fixtures__/ffr_*`, déjà enregistrées)

**Interfaces :**
- Consumes : `PoolStandingRow`, `PoolMatch`, `PoolTeam`, `MatchOutcome` (`federationTypes.ts`) ; `toParisDateTime(value: unknown): { date: string; time: string } | null` (exporté de `ffhbParser.ts`).
- Produces :
  - `readFfrFlight(html: string): string` : concatène les chaînes des `self.__next_f.push([1,"…"])`, chacune décodée par `JSON.parse` de son littéral.
  - `readFfrJson(flight: string, key: string): unknown | null` : valeur JSON (tableau ou objet, parcours à parenthèses équilibrées et chaînes respectées) qui suit la première occurrence de `"key":` ; `null` si absente ou illisible.
  - `parseFfrStandingsPage(html: string): { poolLabel: string; standings: PoolStandingRow[]; teams: PoolTeam[] } | null` (`null` si `rankingData` est absent)
  - `parseFfrCalendarPage(html: string): PoolMatch[] | null` (`null` si `calendarResultsData` est absent)
  - Clé d'équipe = `String(competitionEquipeId.id)` dans le classement, `String(competitionEquipeLocaleId.id)` / `…VisiteuseId.id` dans le calendrier. Nom = `nomEdito`, sinon `nom`. `externalIds: { competitionEquipeId }`.

- [ ] **Step 1 : écrire les tests** `ffrParser.test.ts` :
  - R2 Occitanie, classement : 9 lignes ; `poolLabel === "Régionale 2 - Championnat Territorial"` (titre de page sans « Classement » ni « Rugby ») ; ligne rang 1 = `{ key: "473999", name: "Sidobre Montagne XV", rank: 1, points: 30, played: 8, won: 6, drawn: 1, lost: 1, scoreFor: 216, scoreAgainst: 150, bonusOffensive: 3, bonusDefensive: 1, recentResults: ["win", "loss", "win", "win", "win"] }`, champs volley à 0 ; `teams.length === 9`.
  - R2 Occitanie, calendrier : 72 matchs, codes uniques ; le match `"1578072"` = `{ round: 1, date: "2026-09-20", time: "17:00", homeKey: "474003", homeName: "Rugby Entente Du Cabardes", awayKey: "474002", awayName: "Jse Sp Caramanaise", venue: null, score: { home: 21, away: 20, sets: [] } }` ; tout match « à venir » a `score: null`.
  - Changement d'heure : un `dateEffective` `2026-10-25T14:00:00.000Z` donne `time: "15:00"` (test direct de `toParisDateTime`).
  - « En instance » : le seul match de cet état dans les fixtures a `score: null`.
  - Fédérale 1 : 12 lignes, 132 matchs. Elite 1 F : 10 lignes, 90 matchs.
  - Les clés des équipes du calendrier ⊆ les clés du classement (les 3 fixtures).
  - `parseFfrStandingsPage("<html></html>") === null`, `parseFfrCalendarPage("<html></html>") === null`.
  - `readFfrJson` sur un texte contenant `"a":[{"b":"]}"}]` → `[{ b: "]}" }]`.
- [ ] **Step 2 : lancer** `npm test` → échecs attendus.
- [ ] **Step 3 : implémenter `ffrParser.ts`.**
  - Classement : `rankingData[]` → `rank = position` ; `classementId.{pointTerrain, joues, gagnes, nuls, perdus, pointsDeMarqueAcquis, pointsDeMarqueConcedes, bonusOffensif, bonusDefensif}` ; `recentResults` = `DerniersResultats` inversé (du plus ancien au plus récent), `victoire`→`win`, `nul`→`draw`, `defaite`→`loss`, autres valeurs ignorées ; `forfeits: 0`.
  - Calendrier : `calendarResultsData` = objet { numéro de journée → `{ listData[] }` } ; `round` = clé numérique ; `code = String(id)` ; date/heure via `toParisDateTime(dateEffective)` ; score seulement si `etatMixte === "terminé"` et les deux `rencontreResultat…Fdmd` sont des nombres ; `venue: null`.
  - Ajouter `bonusOffensive: 0, bonusDefensive: 0` aux lignes FFVB et FFHB.
- [ ] **Step 4 : lancer** `npm test` → tout passe (les tests FFVB / FFHB existants restent verts sans changer leurs attentes, sauf l'ajout des deux champs à 0 si un `deepEqual` complet l'exige).
- [ ] **Step 5 : commit** `:sparkles: lit le classement et le calendrier des poules FFR`.

### Task 3 : Fournisseur FFR et synchro (Functions)

**Files :**
- Create : `functions/src/federation/ffrFetch.ts`
- Modify : `functions/src/federation/providers.ts` (fournisseur `ffr`, registre `PROVIDERS`)
- Test : `functions/src/federation/ffrFetch.test.ts`, `providers.test.ts`, `federationSyncUtils.test.ts`

**Interfaces :**
- Consumes : Task 1 (`FfrPoolRef`, URLs, `ffrPoolKey`), Task 2 (parseurs), `PoolCache` / `FederationFetchError` (`ffvbFetch.ts`).
- Produces :
  - `fetchFfrPool(ref: FfrPoolRef): Promise<PoolData>` (classement + équipes, `matches: []`)
  - `fetchFfrPoolCached(cache: PoolCache, ref: FfrPoolRef): Promise<PoolData>`
  - `fetchFfrSyncData(params: { ref: FfrPoolRef; cache: PoolCache }): Promise<PoolData>` (classement via le cache + matchs du calendrier, `venue: null`)
  - fournisseur `{ id: "ffr", label: "FFR", sportKeys: ["rugby"] }`. `linkFields(ref)` = `{ level, league, competition, phaseSlug, phaseId, pool }`. `readRef(raw)` relit ces champs : `league` et `pool` peuvent valoir `null`, mais `league` est exigé si `level === "regionales"`, et les ids sont numériques.

- [ ] **Step 1 : écrire les tests**
  - `ffrFetch.test.ts` (même technique de `fetch` simulé que `ffhbFetch.test.ts`) : seules `ffrStandingsUrl(ref)` et `ffrCalendarUrl(ref)` sont appelées ; deux appels `fetchFfrPoolCached` sur la même ref → une seule requête au classement ; un HTML 200 sans `rankingData` → rejet `FederationFetchError` ; idem sans `calendarResultsData` dans `fetchFfrSyncData` ; HTTP 503 → `FederationFetchError`.
  - `providers.test.ts` : `providerForUrl(<lien R2>)?.provider.id === "ffr"` ; `providerMatchesSport(ffr, "Rugby à XV") === true`, `(ffr, "Handball") === false` ; `federationLinkError(ffr, "Volley-ball")` contient « FFR » ; `readRef(linkFields(ref))` deep-equal `ref` pour une ref régionale et pour une ref Elite 1 F (`pool: null`) ; `readRef({ level: "regionales", league: null, … }) === null`.
  - `federationSyncUtils.test.ts` : `federationEventId("ffr", "t1", "1578072") === "ffr_t1_1578072"` ; `isImportedFederationEvent` accepte `ffr_t1_…` avec `source: "ffr"` et refuse `source: "ffhb"` ; un `planTeamSync` sur un événement `ffr` existant avec `location: "Stade municipal"` et un match FFR `venue: null` ne produit **aucun** patch `location`.
- [ ] **Step 2 : lancer** `npm test` → échecs attendus.
- [ ] **Step 3 : implémenter** `ffrFetch.ts` (lecture UTF-8 comme `fetchUtf8` de `ffhbFetch.ts`) et le fournisseur dans `providers.ts`. Vérifier que `federationCallables.ts` et `federationScheduler.ts` passent uniquement par le registre ; sinon, y ajouter `ffr` au même endroit que `ffhb`.
- [ ] **Step 4 : lancer** `cd functions && npm run build && npm test` → tout passe.
- [ ] **Step 5 : commit** `:sparkles: ajoute le fournisseur FFR à la synchro fédérale`.

### Task 4 : Fournisseur FFR et classement rugby (app Flutter)

**Files :**
- Modify : `lib/services/federation/federation_provider.dart`, `lib/constants/firestore_fields.dart` (`bonusOffensive`, `bonusDefensive`), `lib/models/team_federation.dart` (`PoolStandingRow`), `lib/copy/app_copy_standings.dart`, `lib/features/standings/widgets/pool_team_season_header.dart`, `lib/widgets/lists/team_standing_list_tile.dart` (si la colonne N y est réglée par le fournisseur), `lib/features/teams/widgets/team_federation_link_sheet.dart` (vignette : `ffr => null`, comme `ffhb`)
- Test : `test/services/federation/federation_provider_test.dart`, `test/models/team_federation_test.dart`, `test/features/standings/pool_team_season_header_test.dart`, `test/widgets/lists/team_standing_list_tile_test.dart`

**Interfaces :**
- Produces (Dart) :
  - `FederationProvider.ffr('ffr', 'FFR')` ; `forSport` : clé contenant `rugby` → `ffr`.
  - `bool get allowsDraws` → `ffhb` ou `ffr`. `bool get hasBonusPoints` → `ffr`. `bool get providesVenues` → `false` pour `ffr`, `true` sinon.
  - `looksLikePoolLink` pour `ffr` : hôte `monclubhouse.ffr.fr` et même chemin que la regex de la Tâche 1.
  - `PoolStandingRow.bonusOffensive` / `.bonusDefensive` (`int`, 0 par défaut et si absent).
  - `AppCopy.standings` : `statScore(FederationProvider p)` (`ffr` → « Points marqués », sinon « Buts » ; remplace `statGoals`), `statBonus` = « Bonus », `bonusLine(int offensive, int defensive)` = « BO $offensive · BD $defensive », `venuesNotProvided(FederationProvider p)`, `venueToFill(FederationProvider p)` (textes des Global Constraints). `sheetHelper`, `urlHint` (`https://monclubhouse.ffr.fr/…`), `invalidLink` (« Ce lien ne ressemble pas à une page de poule FFR (monclubhouse.ffr.fr/…). ») gagnent leur branche `ffr`.

- [ ] **Step 1 : écrire les tests**
  - `forSport('Rugby')`, `forSport('rugby à XV')` → `ffr` ; `FederationProvider.ffr.allowsDraws`, `.hasBonusPoints` vrais, `.providesVenues` faux ; `ffhb.providesVenues` vrai ; `looksLikePoolLink` accepte les liens régional, national et Elite 1 F de la Tâche 1, et refuse `…/match/1578072`.
  - `PoolStandingRow.fromMap({... 'bonusOffensive': 3, 'bonusDefensive': 1})` → 3 / 1 ; sans ces clés → 0 / 0.
  - En-tête de saison `ffr` : affiche « Points marqués », « 216 » / « 150 » et « BO 3 · BD 1 » ; en `ffhb` : « Buts », pas de « BO ».
  - Tuile de classement `ffr` : colonne N affichée.
- [ ] **Step 2 : lancer** `fvm flutter test test/services/federation test/models/team_federation_test.dart test/features/standings test/widgets/lists` → échecs attendus.
- [ ] **Step 3 : implémenter.** Le `switch` exhaustif sur `FederationProvider` fera remonter à l'analyse chaque endroit qui attend une branche `ffr`.
- [ ] **Step 4 : lancer** `fvm flutter analyze --no-fatal-infos` puis les tests du Step 2 → tout passe.
- [ ] **Step 5 : commit** `:sparkles: affiche le classement rugby FFR avec les bonus dans l'app`.

### Task 5 : Message « lieux non importés » (app Flutter)

**Files :**
- Modify : `lib/features/teams/widgets/team_federation_link_sheet.dart` (avant le bouton « Importer les matchs »), `lib/features/teams/widgets/team_federation_section.dart` (bloc d'une équipe liée), `lib/features/planning/widgets/planning_event_detail_sheet.dart` (zone du lieu)
- Test : `test/features/teams/team_federation_section_test.dart`, nouveau `test/features/planning/planning_event_venue_notice_test.dart`

**Interfaces :**
- Consumes : `FederationProvider.providesVenues`, `AppCopy.standings.venuesNotProvided` / `venueToFill` (Task 4), `FederationProvider.fromId(event.source)`.
- Produces : `PlanningEventDisplay.needsVenueNotice(ClubEvent event) -> bool` dans `lib/features/planning/utils/planning_event_display.dart` : vrai si `fromId(event.source)` existe, que son `providesVenues` est faux et que `locationLine(event) == null`.

- [ ] **Step 1 : écrire les tests**
  - `needsVenueNotice` : `source: 'ffr'` sans lieu → vrai ; `source: 'ffr'` avec `location: 'Stade'` → faux ; `source: 'ffhb'` sans lieu → faux ; `source: null` → faux.
  - `TeamFederationSection` avec `provider: ffr` et une équipe liée → le texte `venuesNotProvided` est affiché ; avec `ffvb` → absent.
- [ ] **Step 2 : lancer** ces tests → échecs attendus.
- [ ] **Step 3 : implémenter.** Le message du bloc et celui de la feuille de liaison sont un texte secondaire (`palette.textSecondary`) avec une `ViroIcon` d'info décorative, sans nouveau composant. Dans la feuille de détail, `venueToFill` s'affiche à la place de la ligne lieu seulement si `needsVenueNotice(event)` et `_canEditEvent` ; les autres voient Domicile / Extérieur comme aujourd'hui.
- [ ] **Step 4 : lancer** `fvm flutter analyze --no-fatal-infos` et `fvm flutter test` (suite complète, garde-fous compris) → tout passe.
- [ ] **Step 5 : commit** `:speech_balloon: explique que les lieux des matchs FFR sont à saisir`.

### Task 6 : Portail

**Files :**
- Modify : `portal/src/lib/standings/standingsTypes.ts` (id, `FEDERATION_PROVIDERS.ffr`, `hasBonusPoints`, `providesVenues`, `scoreLabel`, `forSport`, `fromId`, lecture des bonus), `portal/src/lib/copy/federationCopy.ts`, `portal/src/components/standings/StandingsTable.tsx`, `portal/src/components/standings/TeamSeasonPanel.tsx`, `portal/src/components/dashboard/TeamFederationLinkDialog.tsx` (`ffr: null` + message), `portal/src/components/dashboard/TeamFederationSection.tsx`, `portal/src/components/dashboard/PlanningEventDetailPanel.tsx`
- Test : `portal/src/lib/standings/standings.test.ts`

**Interfaces :**
- Produces (TS) : `FederationProviderId = "ffvb" | "ffhb" | "ffr"` ; `FederationProviderInfo` + `hasBonusPoints: boolean`, `providesVenues: boolean`, `scoreLabel: string` (`ffvb` : « Sets », `ffhb` : « Buts », `ffr` : « Points marqués ») ; `PoolStandingRow` + `bonusOffensive`, `bonusDefensive` ; `federationCopy.venuesNotProvided(provider)`, `federationCopy.venueToFill(provider)` (mêmes textes que l'app) ; `needsVenueNotice(event: { source?: string | null; location?: string | null }): boolean` dans `standingsTypes.ts`.

- [ ] **Step 1 : écrire les tests** dans `standings.test.ts` : `federationProviderForSport("Rugby à XV") === "ffr"` ; `federationProviderFromId("ffr") === "ffr"` ; `FEDERATION_PROVIDERS.ffr.looksLikePoolLink` accepte et refuse les mêmes liens que la Tâche 4 ; lecture d'une ligne avec et sans bonus (3 / 1, puis 0 / 0) ; `needsVenueNotice` avec les quatre cas de la Tâche 5.
- [ ] **Step 2 : lancer** `cd portal && npm test` → échecs attendus.
- [ ] **Step 3 : implémenter.**
  - `StandingsTable` : en-tête de colonne `scoreLabel` à la place de `hasSets ? "Sets" : "Buts"`. Pour `ffr`, le `title` de la différence est « Différence de points ». Colonne « Bonus » (`BO-BD`) seulement si `hasBonusPoints`.
  - `TeamSeasonPanel` : `<dt>{scoreLabel}</dt>`, plus une ligne « Bonus » `BO x · BD y` si `hasBonusPoints`.
  - Message `venuesNotProvided` dans le dialogue de liaison et la section équipe si `!providesVenues`. `venueToFill` dans `PlanningEventDetailPanel` si `needsVenueNotice(event)` et `canManageLifecycle`.
- [ ] **Step 4 : lancer** `npm run lint && npm test && npm run build` (dans `portal/`) → tout passe.
- [ ] **Step 5 : commit** `:sparkles: affiche le classement rugby FFR sur le portail`.

### Task 7 : Documentation et vérification finale

**Files :**
- Modify : `docs/specs/viroteam_v2_federation_sync_spec.md` (section FFR : URLs acceptées, `robots.txt` respecté, absence de lieu et message, bonus), `CHANGELOG.md` et `portal/CHANGELOG.md` (`[Unreleased]`, Ajouté : synchro FFR)

- [ ] **Step 1 : écrire** la section FFR de la spec et les deux entrées de CHANGELOG.
- [ ] **Step 2 : vérifier** : `cd functions && npm run build && npm test` ; `fvm flutter analyze --no-fatal-infos && fvm flutter test` ; `cd portal && npm run lint && npm test && npm run build` ; `cd rules-tests && npm test` (avec JDK 21, commande dans CLAUDE.md). Tout doit être vert.
- [ ] **Step 3 : vérifier en conditions réelles** (sans écriture) : un petit script `node` jetable, dans le scratchpad, appelle `fetchFfrSyncData` sur la ref R2 Occitanie et affiche le nombre de lignes et de matchs (attendu : 9 et 72, ou plus si la poule a évolué).
- [ ] **Step 4 : commit** `:memo: documente la synchro FFR`.
