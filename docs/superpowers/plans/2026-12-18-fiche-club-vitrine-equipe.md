# Fiche club : vitrine d'équipe — plan de réalisation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Refaire la fiche club de l'app en vitrine du club et de l'équipe du joueur (en-tête compact qui se replie, bande équipe, têtes d'affiche, carrousel visible sans défiler, « Ta saison »), et déplacer le vestiaire complet sur son propre écran.

**Architecture:** Données pures et testées dans `lib/features/club/utils/` (bande d'équipe, têtes d'affiche), exposées par des providers par équipe ; widgets à plat dans `lib/features/club/widgets/` et `lib/widgets/lists/` ; `ClubDetailScreen` ne fait que composer. Côté serveur, la Function du vestiaire ajoute `summary.winStreak` (saison) au document d'équipe. `ViroAppBar` gagne un mode replié opaque, désactivé par défaut.

**Tech Stack:** Flutter (FVM 3.44.8), Riverpod, go_router, Firestore (`appFirestore`), Cloud Functions TypeScript (`node --test`).

**Spec:** `docs/superpowers/specs/2026-12-18-fiche-club-vitrine-equipe-design.md` (lire en entier avant toute tâche). Maquette : `.superpowers/brainstorm/1032-1797587668/content/b2-anime-v4.html`.

## Global Constraints

- Conventions `CLAUDE.md` / `PROJECT_CONVENTIONS.md` : `ViroScaffold` + `ViroAppBar` (`fallbackRoute`), `ViroIcon` + `ViroIcons`, `ViroPressable`, `ViroEmptyState`, couleurs via `context.viroPalette` (couleur du club en texte → `palette.readableAccent`), jamais `ViroColors.gray*/primary*/surface*` dans `lib/features|widgets`, aucun `Color(0x…)` ni magic number dans les features (constantes dans `ViroClubShowcase` / `ViroMotion` / `ViroSpacing`).
- Tout texte UI dans `AppCopy` (`app_copy_club_locker.dart`, `app_copy_club.dart`), voix « pote de vestiaire », tutoiement.
- 500 lignes max par fichier source ; tuile de liste → `lib/widgets/lists/<nom>_list_tile.dart` + test widget dans `test/widgets/lists/`.
- `///` sur chaque fonction/méthode publique ; commentaires, commits et copy en français.
- Interdit : bandeau / fond plein bleu opaque. La bande d'équipe = fond doux de la couleur du club (`LockerTrophyDisplay.softBackground(accent, palette)`), sans ombre ni coins de carte.
- Animations : durées / courbes dans `ViroMotion` ; `MediaQuery.disableAnimations` → état final direct ; l'arrivée ne se joue qu'une fois par ouverture d'écran.
- Commits : `:<gitmoji>: <description en français>`. Ne committer que si l'utilisateur l'a demandé pour l'exécution ; sinon laisser les changements non committés à la fin de chaque tâche et le dire.
- Tests : runs ciblés pendant les tâches (`fvm flutter test <fichier>`), suites complètes une seule fois à la tâche finale.
- Functions : `db` de `db.ts` ; pas de nouvelle fonction exportée (on modifie le calcul existant `computeLockerStatsForClub`).

## Review Focus

1. **Équipe sans fédération liée / classement pas encore synchronisé** → aucune pastille de rang, ni pour l'équipe ni pour l'adversaire ; la bande garde sa hauteur sans trou. Test : Task 3 `team_showcase_test` « sans classement » + Task 6 `club_team_band_test` « sans rang ».
2. **Document de vestiaire absent** (équipe neuve, avant le premier calcul, ou Function pas redéployée) → bande avec « joueurs » seul, centré ; têtes d'affiche remplacées par la ligne d'état vide. Test : Task 3 « stats absentes » + Task 7 écran.
3. **Parent qui bascule Moi → enfant, ou liste d'équipes qui change** → l'index de la bande est ramené dans les bornes (jamais d'erreur de range, jamais la page d'une équipe qui n'est plus là). Test : Task 4 `showcase_team_index_test`.
4. **Rafraîchir (tirer) ou revenir de l'écran vestiaire** → l'animation d'arrivée ne rejoue pas ; seul le compteur rejoue au changement d'équipe. Test : Task 7 `club_detail_screen_test` « pas de rejeu au rafraîchissement ».
5. **Noms longs** (équipe, adversaire, prénom des têtes d'affiche) → une ligne avec ellipse, la pastille de rang reste visible. Test : Task 6 `club_team_band_test` « nom long ».

---

### Task 1: Série de victoires de la saison dans le document d'équipe (Functions + modèle app)

**Files:**
- Create: `functions/src/locker/lockerWinStreak.ts`, `functions/src/locker/lockerWinStreak.test.ts`
- Modify: `functions/src/locker/lockerClubStats.ts` (importer `isWin` depuis le nouveau fichier, supprimer la copie locale l. 42-45)
- Modify: `functions/src/locker/lockerTypes.ts` (`TeamLockerDoc`)
- Modify: `functions/src/locker/lockerScheduler.ts` (`computeLockerStatsForClub`)
- Modify: `lib/constants/firestore_fields.dart`, `lib/models/locker_stats.dart` (`TeamLockerStats`)
- Test: `test/models/locker_stats_test.dart`

**Interfaces:**
- Produces (TS) : `export function isWin(score: NonNullable<LockerEvent["score"]>): boolean` ; `export function seasonStartOf(seasonEnd: Date | null, now: Date): Date` ; `export function seasonWinStreak(matches: LockerEvent[], seasonStart: Date, now: Date): number | null` ; `TeamLockerDoc.summary?: { winStreak?: number }`.
- Produces (Dart) : `FirestoreFields.summary = 'summary'`, `FirestoreFields.winStreak = 'winStreak'` ; `TeamLockerStats.winStreak` (`int?`, lu dans `summary.winStreak`).

- [ ] **Step 1: Tests TS qui échouent** dans `lockerWinStreak.test.ts` :
  - `seasonWinStreak` : matchs notés triés du plus récent au plus ancien V, V, N, V → `2` ; plus récent D → `0` ; aucun match noté (score `null` partout) → `null` ; match annulé ignoré ; match postérieur à `now` ignoré ; match antérieur à `seasonStart` ignoré (V récent puis V hors saison → `1`) ; forfait adverse compte comme victoire ; ordre d'entrée quelconque (la fonction trie).
  - `seasonStartOf(new Date("2027-06-30"), now)` → 1er juillet 2026 (fin − 1 an + 1 jour, minuit Paris via `parisLocalToDate` ou équivalent) ; `seasonStartOf(null, now)` → `now − 365 j`.
- [ ] **Step 2:** `cd functions && npm test` → FAIL (module absent).
- [ ] **Step 3: Implémenter** `lockerWinStreak.ts` (déplacer `isWin` depuis `lockerClubStats.ts`). Série = victoires consécutives depuis le match noté le plus récent ; `null` si aucun match noté dans la saison.
- [ ] **Step 4: Brancher dans `computeLockerStatsForClub`** : pour chaque équipe, une requête `clubRef.collection("events").where("teamIds","array-contains",teamId).where("type","==","match").where("date","<",Timestamp.fromDate(until)).orderBy("date","desc").limit(40)` (index existant `teamIds` + `type` + `date DESC`), lancées en `Promise.all`, parsées par `parseLockerEvent`. Écrire `publicDoc.summary = { winStreak }` (clé omise si `null`, `buildLockerPayload` retire les `undefined`). `seasonStart` = `seasonStartOf(seasonEnd, now)`.
- [ ] **Step 5:** `npm test` → PASS (y compris `lockerClubStats.test.ts` inchangé).
- [ ] **Step 6: Test Dart qui échoue** dans `locker_stats_test.dart` : `TeamLockerStats.fromMap` avec `{'summary': {'winStreak': 5}, …}` → `winStreak == 5` ; sans `summary` → `null`.
- [ ] **Step 7:** Ajouter les constantes de champ et le parsing ; `fvm flutter test test/models/locker_stats_test.dart` → PASS.
- [ ] **Step 8: Commit** `:sparkles: vestiaire : série de victoires de la saison dans le document d'équipe`

### Task 2: Prochain match d'une équipe (service)

**Files:**
- Modify: `lib/services/event/event_upcoming_queries.dart` (rendre publique la requête d'équipe), `lib/services/event_service.dart` (délégation)
- Test: `test/services/event_next_team_match_test.dart`

**Interfaces:**
- Produces : `Stream<List<ClubEvent>> EventService.watchUpcomingTeamEvents({required String clubId, required String teamId})` — même requête que `_watchUpcomingEventsForTeam` (lisible par un parent, `teamIds array-contains`), borne basse = début du jour courant. Le choix du prochain match (`nextTeamMatch`) est en Task 3.

- [ ] **Step 1:** Test avec `fake_cloud_firestore` (comme les autres tests de service) : deux équipes, un entraînement et deux matchs de l'équipe A → le flux de A renvoie ses 3 événements triés par date, aucun de B.
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implémenter (wrapper public, pas de nouvel index). **Step 4:** Run → PASS.
- [ ] **Step 5: Commit** `:sparkles: événements à venir d'une équipe exposés pour la fiche club`

### Task 3: Données de la bande d'équipe (pur)

**Files:**
- Create: `lib/features/club/utils/team_showcase.dart`
- Test: `test/features/club/team_showcase_test.dart`

**Interfaces:**
- Consumes : `TeamLockerStats.winStreak` (Task 1), `PoolStandings.rowFor`, `PoolStandingRow.rank` / `rankMovement`, `opponentRow` (`opponent_rank.dart`), `ClubTeam`.
- Produces :
  ```dart
  class TeamShowcaseRank { final int rank; final int? movement; }
  class TeamShowcaseNextMatch { final ClubEvent event; final String opponentName; final TeamShowcaseRank? opponentRank; }
  class TeamShowcaseData {
    final String teamId; final String teamName; final TeamShowcaseRank? rank;
    final int? winStreak;        // null ou 0 → masqué (déjà ramené à null ici)
    final int? presencePercent;  // null sans convocation
    final int playerCount;
    final TeamShowcaseNextMatch? nextMatch;
  }
  int? teamPresencePercent(TeamLockerStats? stats, Set<String> coachIds);
  ClubEvent? nextTeamMatch(Iterable<ClubEvent> events, DateTime now);
  TeamShowcaseData buildTeamShowcase({required ClubTeam team, TeamLockerStats? stats, PoolStandings? standings, Iterable<ClubEvent> upcoming = const [], required DateTime now});
  ```
- [ ] **Step 1: Tests qui échouent** :
  - `teamPresencePercent` : joueurs `{a: yes 9/conv 10, b: 3/5, coach c: 0/4}` avec `coachIds {c}` → `80` (12/15, arrondi) ; aucun convoqué → `null` ; `stats == null` → `null`.
  - `playerCount` : `playerIds [a,b,c,d]`, `sparringIds [d]` → `3`.
  - `winStreak` : stats `winStreak 0` → `null` ; `5` → `5`.
  - rang : `federation.teamKey 'k'`, ligne `k` rang 3 `previousRank` 4 → `rank 3, movement 1` ; sans fédération ou sans classement → `rank null`.
  - `nextTeamMatch` : ignore entraînements, annulés et passés ; renvoie le plus proche.
  - prochain match : adversaire « Chaville », ligne « CHAVILLE » rang 6 `previousRank` 4 → `opponentRank 6, movement -2` ; homonymes → `opponentRank null` ; `opponentName` vide → `nextMatch.opponentName` = `AppCopy` « Adversaire à venir » (texte existant du carrousel).
  - stats absentes → `presencePercent null`, `winStreak null`, `playerCount` correct.
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implémenter. **Step 4:** `fvm flutter test test/features/club/team_showcase_test.dart` → PASS.
- [ ] **Step 5: Commit** `:sparkles: fiche club : données de la bande d'équipe`

### Task 4: Providers de la page (équipes de la bande, index, vue par périmètre, têtes d'affiche)

**Files:**
- Create: `lib/features/club/providers/club_team_showcase_providers.dart`, `lib/features/club/utils/locker_headliners.dart`
- Modify: `lib/features/club/providers/club_locker_providers.dart` (extraire la vue par périmètre)
- Test: `test/features/club/locker_headliners_test.dart`, `test/features/club/showcase_team_index_test.dart`

**Interfaces:**
- Produces :
  - `final lockerViewForScopeProvider = Provider.autoDispose.family<AsyncValue<LockerView>, ({String clubId, String scopeId})>` — corps actuel de `lockerViewProvider`, pour un périmètre donné ; `lockerViewProvider(clubId)` devient un simple renvoi vers `lockerViewForScopeProvider((clubId:, scopeId: activeScope.id))` (comportement inchangé, `locker_view_test` doit rester vert).
  - `final showcaseScopesProvider = Provider.autoDispose.family<List<LockerScope>, String>` : périmètres de `lockerScopesProvider` ayant un `teamId` (ordre conservé).
  - `final showcaseTeamIndexProvider = NotifierProvider.autoDispose.family<ShowcaseTeamIndexNotifier, int, String>` avec `void select(int index)` ; la valeur exposée est toujours ramenée dans `[0, scopes.length - 1]` (0 si vide).
  - `final showcaseScopeProvider = Provider.autoDispose.family<LockerScope?, String>` : périmètre affiché sur la page = équipe à l'index, sinon (aucune équipe) le périmètre Club s'il existe, sinon `null`.
  - `final teamShowcaseProvider = Provider.autoDispose.family<AsyncValue<TeamShowcaseData>, ({String clubId, String teamId})>` : combine `clubTeamsProvider`, `teamLockerStatsProvider`, `teamStandingsProvider`, `watchUpcomingTeamEvents` (nouveau `StreamProvider` `teamUpcomingEventsProvider` dans le même fichier).
  - `class LockerHeadliner { final LockerTrophyKey key; final LockerRow row; final bool isTeam; }` ; `const lockerSpicyTrophyKeys = {LockerTrophyKey.absences, LockerTrophyKey.slowest, LockerTrophyKey.bench};` ; `List<LockerHeadliner> selectHeadliners(LockerView view, {int max = 4})`.
- [ ] **Step 1: Tests qui échouent** (`locker_headliners_test.dart`) :
  - ordre : `view.podium` d'abord puis `view.trophies` dans leur ordre, **piquants placés après tous les autres** : trophées `[absences, slowest, convocations, streak, quickest]` + podium `presence` → clés `[presence, convocations, streak, quickest]`.
  - piquants seulement si présents dans la vue (la vue les retire déjà quand le coach les a coupés) : avec 2 trophées de fierté et `absences` → `[presence, convocations, absences]`… (3 éléments, fierté d'abord).
  - sautés : `joinRace`, trophée sans ligne, ligne sans `rank` (non classé) — détenteur = première ligne classée.
  - `max` respecté ; moins de 4 → autant.
  - périmètre Club : `teamPresence`, `teamWinStreak`, `tribe` → `isTeam == true` ; `pillar` → `false`.
- [ ] **Step 2: Tests qui échouent** (`showcase_team_index_test.dart`, `ProviderContainer` avec overrides de `lockerScopesProvider`) : 3 équipes, `select(2)`, la liste passe à 1 équipe → index `0` ; liste vide → `showcaseScopeProvider` = périmètre Club si présent, sinon `null`.
- [ ] **Step 3:** Run → FAIL. **Step 4:** Implémenter. **Step 5:** Run les deux fichiers + `test/features/club/locker_view_test.dart` → PASS.
- [ ] **Step 6: Commit** `:sparkles: fiche club : équipe affichée, vue par périmètre et têtes d'affiche`

### Task 5: `ViroAppBar` repliable et constantes de mouvement

**Files:**
- Modify: `lib/widgets/common/viro_scaffold.dart` (`ViroAppBar`, `ViroScaffold`)
- Modify: `lib/config/viro_motion.dart`
- Test: `test/widgets/common/viro_app_bar_collapse_test.dart`

**Interfaces:**
- Produces :
  - `static Color ViroScaffold.backgroundOf(BuildContext context)` : fond effectif (teinte d'échéance de cotisation incluse), réutilisé par `build`.
  - `ViroAppBar({…, Widget? collapsedTitle, bool collapsed = false})` : `collapsed == false` → rendu identique à aujourd'hui ; `true` → fond opaque `ViroScaffold.backgroundOf(context)`, filet bas 1 px couleur bordure de la palette, `collapsedTitle` en `AnimatedOpacity` + `AnimatedSlide` (6 pt → 0) sur `ViroMotion.standard`. `collapsedTitle` reçoit `onTitleTap` comme `title`.
  - `ViroMotion` : `entranceDuration = 450 ms`, `entranceStagger = 70 ms`, `entranceOffset = 12.0`, `countUpDuration = 700 ms`, `countUpDelay = 180 ms`, `headlinerPop = 450 ms`, `headlinerStagger = 60 ms`, `headlinerPopFromScale = 0.6`, `rankArrowNudge = 600 ms`, `rankArrowOffset = 5.0`, `barCollapseOffset = 6.0`.
- [ ] **Step 1: Tests qui échouent** : `collapsed: false` → aucun `collapsedTitle` visible (opacité 0) et fond transparent ; `collapsed: true` → texte visible après `pumpAndSettle`, `DecoratedBox`/`ColoredBox` de la couleur de `ViroScaffold.backgroundOf` ; sous `FeeDeadlineBackground(active: true)` la couleur est la teinte rouge.
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implémenter. **Step 4:** Run → PASS, plus `fvm flutter test test/widgets/common/` → PASS (aucun autre écran ne change).
- [ ] **Step 5: Commit** `:lipstick: barre du haut repliable et opaque, désactivée par défaut`

### Task 6: Widgets de la page (en-tête, bande, rang, têtes d'affiche, ta saison, animations)

**Files:**
- Create: `lib/features/club/widgets/club_compact_header.dart` (`ClubCompactHeader({required Club club, String? seasonLabel})` : logo `ViroClubShowcase.compactLogoSize = 54` à gauche, nom + ligne méta ; réutilise le logo de `ClubShowcaseHeader` en l'extrayant en `ClubLogo({required Club club, required double size})` dans `club_logo.dart`)
- Create: `lib/features/club/widgets/club_rank_trend.dart` (`ClubRankTrend({required int rank, int? movement, bool animate = true})` : « 3e ▲1 », flèche `ViroIcons` haut/bas, vert `ViroColors.success` / rouge `ViroColors.error`, rien si `movement` 0 ou null ; `AppCopy.standings.ordinal(rank)`)
- Create: `lib/features/club/widgets/club_team_band.dart` (`ClubTeamBand({required List<String> teamIds, required String clubId, required int index, required ValueChanged<int> onPageChanged})` : `PageView` si > 1 équipe + points `ViroClubShowcase.dot*` ; page = `ClubTeamBandPage({required TeamShowcaseData data})` : ligne nom + `ClubRankTrend`, `Row` de 1 à 3 `ViroCountUp` centrés (`MainAxisAlignment.spaceEvenly`), filet puis ligne prochain match tappable → `PlanningEventDetailSheet.show(…, rsvpAudience: RsvpAudience.selectedAudience, onCanceled: () {})`)
- Create: `lib/widgets/common/viro_count_up.dart` (`ViroCountUp({required int value, String suffix = '', TextStyle? style})` : compte de 0 à `value` sur `ViroMotion.countUpDuration` après `countUpDelay`, `Curves.easeOutCubic` ; rejoue quand `key` change ; `disableAnimations` → valeur finale)
- Create: `lib/widgets/common/viro_entrance.dart` (`ViroEntrance({required int order, required bool play, required Widget child})` : fondu + montée `entranceOffset`, délai `order * entranceStagger` ; `play == false` ou `disableAnimations` → enfant directement à l'état final)
- Create: `lib/features/club/widgets/locker_headliner_avatar.dart` (`LockerHeadlinerAvatar({required LockerHeadliner headliner, required int order, required VoidCallback onTap})` : `LockerAvatar` 44 pt (`ViroClubShowcase.headlinerAvatar`) dans un anneau dégradé couleur du club → or (`rankBadgeColor(1, palette.accent)`, `viro_rank_badge.dart`), pop + reflet une fois (`ViroMotion.rankShine`), prénom + nom court du trophée ; `isTeam` → initiales sur `TeamCategoryTone` de l'équipe, nom d'équipe ; `ViroPressable` avec `label` = `AppCopy.clubLocker.headlinerSemantics(name, trophyTitle)`)
- Create: `lib/features/club/widgets/club_headliners_section.dart` (titre « Les têtes d'affiche » + « Tout voir › » ; `Row` d'avatars, alignés à gauche si < 4 ; aucun → ligne d'état vide existante)
- Create: `lib/widgets/lists/club_season_summary_list_tile.dart` (`ClubSeasonSummaryListTile({required Widget leading, required String title, required String detail})`) et `lib/features/club/widgets/club_season_section.dart` (« Ta saison » / `childCardTitle`, « Détail › », deux tuiles depuis `LockerCardData`)
- Modify: `lib/copy/app_copy_club_locker.dart` : `headlinersTitle = 'Les têtes d’affiche'`, `seeAll` existant, `seasonTitle = 'Ta saison'`, `seasonDetail = 'Détail'`, `bandWinStreak = 'victoires\nde suite'`, `bandPresence = 'de présence'`, `bandPlayers = 'joueurs'`, `seasonPresenceLine(int percent, int? rank)`, `seasonStreakLine(int streak, int best)`, `headlinerSemantics(String name, String trophy)`, et un nom court par trophée `shortTitle(LockerTrophyKey)` dans `LockerTrophyDisplay` (« Métronome », « Éclair », « Machine », « Doigt d’or »… sans article)
- Modify: `lib/config/viro_club_showcase.dart` : `compactLogoSize`, `collapsedLogoSize = 24`, `headlinerAvatar = 44`, `headlinerRing = 2`, `bandStatSize = 22`
- Tests: `test/features/club/club_team_band_test.dart`, `test/features/club/locker_headliner_avatar_test.dart`, `test/features/club/club_rank_trend_test.dart`, `test/widgets/common/viro_count_up_test.dart`, `test/widgets/common/viro_entrance_test.dart`, `test/widgets/lists/club_season_summary_list_tile_test.dart`

**Interfaces:**
- Consumes : `TeamShowcaseData`, `LockerHeadliner` (Tasks 3-4), `ViroMotion` constantes (Task 5).
- Produces : les widgets ci-dessus, avec ces signatures exactes ; `ClubLogo` remplace le logo inline de `ClubShowcaseHeader`.

- [ ] **Step 1: Tests qui échouent** :
  - `club_rank_trend_test` : `movement 1` → icône haut + « 1 » ; `-2` → bas + « 2 » ; `0`/`null` → pas de flèche.
  - `club_team_band_test` : 3 stats → 3 colonnes ; `winStreak null` → 2 colonnes, centrées (`spaceEvenly`) ; sans rang → pas de `ClubRankTrend` ; nom de 60 caractères → `TextOverflow.ellipsis` et `ClubRankTrend` trouvé ; 2 équipes → `PageView` + 2 points ; 1 équipe → pas de points ; `nextMatch null` → pas de ligne de match.
  - `viro_count_up_test` : après `pumpAndSettle` le texte vaut « 18 » ; avec `MediaQuery(disableAnimations: true)` le premier frame vaut déjà « 18 ».
  - `viro_entrance_test` : `play: false` → `Opacity` 1 dès le premier frame ; `play: true` → 0 puis 1 après `pumpAndSettle`.
  - `locker_headliner_avatar_test` : prénom et nom court affichés ; tap appelle `onTap` ; `isTeam` → nom d'équipe.
  - `club_season_summary_list_tile_test` : titre et détail affichés.
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implémenter (chaque fichier < 500 lignes). **Step 4:** Run les 6 fichiers → PASS.
- [ ] **Step 5: Commit** `:lipstick: fiche club : en-tête compact, bande d'équipe, têtes d'affiche et ta saison`

### Task 7: Écran vestiaire, route, menu, et nouvelle composition de la fiche club

**Files:**
- Create: `lib/features/club/screens/club_locker_screen.dart` (`ClubLockerScreen({required String clubId})` : `ClubAccentTheme` + `ViroScaffold` + `ViroAppBar(title: Text(AppCopy.clubLocker.sectionTitle), fallbackRoute: AppRoutes.clubDetailPath(clubId))`, corps = `ClubLockerSection` à plat dans un `ViroRefreshIndicator` + `ListView`)
- Create: `lib/features/club/utils/locker_trophy_tap.dart` (`void openLockerTrophy(BuildContext context, WidgetRef ref, {required String clubId, required LockerScope scope, required LockerTrophy trophy})` : corps actuel de `onTrophyTap` + `openRanking` de `_LockerViewBody`, analytics inclus)
- Modify: `lib/features/club/widgets/club_locker_section.dart` : retirer `ClubSectionCard`, appeler `openLockerTrophy`
- Modify: `lib/config/routes/app_routes.dart` (`clubLocker = '/club/:clubId/locker'`, `clubLockerPath(String clubId)`), `lib/config/routes/route_group_club.dart` (route)
- Modify: `lib/features/club/utils/club_menu_sections.dart` (`ClubMenuAction.locker`, libellé `AppCopy.clubLocker.sectionTitle`, icône `ViroIcons.lockerShirt` ; dans la section Moi juste après `myTeams`, et dans la section parent après `planning`), `lib/features/club/widgets/club_detail_menu.dart` (route + `ClubAnalytics.actionLocker = 'locker'`), `lib/features/club/services/club_analytics.dart`
- Modify: `lib/features/club/screens/club_detail_screen.dart` (composition ci-dessous), `lib/features/club/widgets/club_home_match_card.dart` (bordure fine `palette` à la place de l'ombre)
- Delete (si plus aucune référence) : `club_showcase_header.dart`, `club_section_card.dart`, `clubShowcasePillsProvider` + `ClubShowcaseRolePill`, `test/features/club/club_showcase_pills_test.dart`
- Tests: `test/features/club/club_detail_screen_test.dart`, `test/features/club/club_locker_screen_test.dart` (reprend les cas de `locker_view_test` qui pompaient la section), `test/features/club/club_menu_sections_test.dart`, `docs/analytics_events.csv` (valeur `locker` de l'action)

**Interfaces:**
- Consumes : tout ce qui précède.
- `ClubDetailScreen` devient `ConsumerStatefulWidget` avec un `ScrollController` ; `collapsed` = `offset > hauteur de ClubCompactHeader` (mesurée par `GlobalKey`, ou `ViroClubShowcase.compactHeaderExtent`) ; `bool _entrancePlayed` passé à `false` après le premier frame avec données (le rafraîchissement ne le remet pas). Slivers dans l'ordre : `ClubCompactHeader` (+ `ClubAudienceSwitcher`), `ClubTeamBand` (si `showcaseScopesProvider` non vide), `ClubHeadlinersSection` (vue = `lockerViewForScopeProvider` du `showcaseScopeProvider`), filet, `ClubHomeMatchesCarousel`, filet, `ClubSeasonSection` (si `showsCard`), marge basse du menu. Chaque bloc dans `ViroEntrance(order: i, play: !_entrancePlayed)`.
- « Tout voir » / « Détail » : `ref.read(selectedLockerScopeIdProvider(clubId).notifier).select(scope.id)` puis `context.push(AppRoutes.clubLockerPath(clubId))`.
- Barre : `ViroAppBar(title: null, collapsedTitle: Row(ClubLogo 24 + nom), collapsed: collapsed, onTitleTap: → AppRoutes.home, fallbackRoute: AppRoutes.home)`.

- [ ] **Step 1: Tests qui échouent** (`club_detail_screen_test`, overrides existants du fichier) :
  - à l'ouverture, `find.text(club.name)` → exactement 1 ;
  - après `drag` de 400 px, le nom apparaît dans la barre et le fond de la barre est opaque ;
  - la bande, les têtes d'affiche et le carrousel sont trouvés sans défiler dans une surface `tester.view.physicalSize = 375×812` (`devicePixelRatio 1`) ;
  - tap « Tout voir » avec l'équipe d'index 1 affichée → route `/club/c1/locker` et `selectedLockerScopeIdProvider` = id de cette équipe ;
  - rafraîchissement : après `RefreshIndicator` déclenché, `ViroEntrance` a `play == false` ;
  - membre sans équipe ni droit → pas de bande, ligne d'état vide ;
  - stats de vestiaire absentes → bande avec « joueurs » seul.
  - `club_menu_sections_test` : `locker` présent après `myTeams` pour un membre, présent dans la section parent.
  - `club_locker_screen_test` : périmètre présélectionné affiché ; trophée tappé → feuille de classement.
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implémenter. **Step 4:** Run ces 4 fichiers + `club_home_match_card_test` + `club_menu_overlay_test` → PASS.
- [ ] **Step 5: Commit** `:lipstick: fiche club en vitrine d'équipe, vestiaire complet sur son écran`

### Task 8: Vérification finale, changelog

**Files:**
- Modify: `CHANGELOG.md` (`[Unreleased]` : « Fiche club repensée : ton équipe en vedette (classement, série, présence, prochain match), têtes d'affiche du vestiaire, matchs à domicile visibles d'un coup d'œil ; le vestiaire complet a son propre écran. »)

- [ ] **Step 1:** `fvm flutter analyze --no-fatal-infos` → aucun warning ni erreur.
- [ ] **Step 2:** `fvm flutter test` (suite complète, une fois) → tout vert, y compris garde-fous `theme_palette_usage_test`, `badge_usage_test`, `selection_usage_test`, `haptics_usage_test`, `sources_encoding_test`, `permission_usage_test`, `member_key_usage_test`.
- [ ] **Step 3:** `cd functions && npm test` → vert.
- [ ] **Step 4:** Vérification visuelle (skill `run` ou émulateur) : en clair et en sombre, 375 × 812 — carrousel visible sans défiler, barre repliée opaque sans contenu dessous, animations d'arrivée une fois, réduire les animations respecté. Captures jointes au compte rendu.
- [ ] **Step 5: Commit** `:memo: changelog de la nouvelle fiche club`
- [ ] **Step 6:** Rappeler que la série de victoires n'apparaît qu'après un tag `functions-v*` (déploiement de la Function).
