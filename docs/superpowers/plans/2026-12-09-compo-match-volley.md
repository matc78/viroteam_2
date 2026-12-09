# Compo de match volley — plan d'implémentation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal :** un coach de volley compose le six de départ + libéro d'un match par glisser-déposer sur un demi-terrain, enregistre des compos nommées réutilisables par l'équipe, et les supprime ; coachs uniquement.

**Architecture :** deux sous-collections écrites directement par le client et protégées par les règles (`teams/{teamId}/lineups`, `events/{eventId}/matchLineups/{teamId}`), logique pure dans `lib/services/lineup/`, état de l'écran dans un `Notifier`, écran fin. Le re-clé des fiches (Functions) réécrit les compos.

**Tech Stack :** Flutter (FVM 3.44.8), Riverpod, go_router, Firestore (`appFirestore`), Cloud Functions TS, émulateur pour `rules-tests/`.

**Spec :** `docs/superpowers/specs/2026-12-09-compo-match-volley-design.md` (à lire avec ce plan).

## Global Constraints

- Branche de travail ≠ `main` ; ne committer que si l'utilisateur l'a demandé ; messages `:<gitmoji>: <description en français>`.
- `appFirestore` uniquement, jamais `FirebaseFirestore.instance`.
- Collections dans `ProjectConfig` (`lineupsSubcollection = 'lineups'`, `matchLineupsSubcollection = 'matchLineups'`) ; champs dans `FirestoreFields` (`name`, `nameKey`, `slots`, `liberoId`, `createdBy`, `updatedBy`, `createdAt`, `updatedAt`, `sourceLineupId`, `sourceLineupName` — réutiliser ceux qui existent).
- Textes UI via `AppCopy.lineup` (`lib/copy/app_copy_lineup.dart`), tutoiement ; aucun humour sur la suppression : « Supprimer « {nom} » ? C'est définitif. ».
- `ViroScaffold`/`ViroAppBar` avec `fallbackRoute`, `ViroIcon` + `ViroIcons`, `ViroStatusBadge`, `ViroCountBadge`, `ViroEmptyState`, `ViroHaptics.selection`, `context.viroPalette` (pas de `ViroColors.gray*` dans features/widgets).
- Nom de compo : 1 à 40 caractères après `trim()` ; `nameKey` = minuscules, espaces internes réduits à un seul.
- Zones : clés `"1"`…`"6"` ; ordre d'affichage du terrain et des initiales : 4, 3, 2, 5, 6, 1, puis libéro.
- Visible uniquement des coachs de l'équipe (lecture admin) ; joueurs et parents : aucun accès.
- Bouton visible si : `FeatureFlags.matchLineupLive`, `event.type == EventTypes.match`, non annulé, exactement une équipe, `!allTeams`, sport du club normalisé = `volleyball`, `access.coachesTeam(teamId)`.
- Après chaque tâche Flutter : `fvm flutter analyze --no-fatal-infos` propre.

## Review Focus

1. **Même joueur deux fois** : déposer sur une case un joueur déjà placé ailleurs le *déplace* (jamais de doublon), libéro compris → test dans Task 2 (`placePlayer`).
2. **RSVP qui change écran ouvert** : un titulaire passe à « non » → il reste sur sa case, grisé + badge rouge, sans retrait → test dans Task 2 (`lineupPlayerStatus`) et Task 8 (controller suit le stream de l'événement).
3. **Nom déjà pris avec une casse/espaces différents** (« Six  de Base ») → mise à jour de la compo existante, pas de doublon → test dans Task 2 (`lineupNameKey`) et Task 3 (règle d'upsert du service, via `findByNameKey`).
4. **Membre inconnu dans une compo enregistrée** (fiche supprimée, sorti de l'équipe) → compté « non dispo », jamais placé, pastille « ? », aucun crash → tests dans Task 2 et Task 7.
5. **Match sans aucun convoqué** → banc vide avec `ViroEmptyState`, validation d'une compo vide autorisée → test dans Task 8.

---

### Task 1 : modèles et chemins

**Files :**
- Create : `lib/models/match_lineup.dart`, `lib/services/lineup/lineup_paths.dart`
- Modify : `lib/config/project_config.dart` (collections), `lib/constants/firestore_fields.dart` (champs manquants)
- Test : `test/models/match_lineup_test.dart`

**Interfaces — Produces :**
- `class LineupSlots { final Map<int, String> zones; final String? liberoId; }` — `zones` clés 1..6 ; `Set<String> get memberIds` ; `int get filledCount` (zones seulement) ; `LineupSlots copyWith(...)` ; `static const LineupSlots empty`.
- `class SavedLineup { String id, name, nameKey; LineupSlots slots; DateTime? updatedAt; }` + `factory SavedLineup.fromFirestore(DocumentSnapshot<Map<String,dynamic>>)`.
- `class MatchLineup { LineupSlots slots; String? sourceLineupId; String? sourceLineupName; }` + `fromFirestore`.
- `Map<String, dynamic> lineupSlotsToFirestore(LineupSlots)` → `{slots: {"1": id, …}, liberoId: id|null}`.
- `class LineupPaths { const LineupPaths(FirebaseFirestore db); CollectionReference<Map<String,dynamic>> saved(String clubId, String teamId); DocumentReference<Map<String,dynamic>> match(String clubId, String eventId, String teamId); }` (sur le modèle de `TrainingPaths`).

- [ ] **Step 1 : tests** — `fromFirestore` ignore une clé de zone hors 1..6 et une valeur non-string ; aller-retour `lineupSlotsToFirestore` → lecture = égalité ; `filledCount` de `{1:a, 4:b}` + libéro = 2.
- [ ] **Step 2 :** `fvm flutter test test/models/match_lineup_test.dart` → FAIL (fichier absent).
- [ ] **Step 3 :** implémenter modèles, constantes, `LineupPaths`.
- [ ] **Step 4 :** relancer → PASS ; analyze propre.
- [ ] **Step 5 :** commit `:sparkles: ajoute le modèle des compos de match`.

### Task 2 : logique pure des compos

**Files :**
- Create : `lib/services/lineup/lineup_logic.dart`
- Test : `test/services/lineup/lineup_logic_test.dart`

**Interfaces — Consumes :** `LineupSlots`, `SavedLineup` (Task 1), `ClubEvent` (`teamMemberIds`, `excludedMemberIds`, `rsvpStatusForUser`).
**Produces :**
- `enum LineupPlayerStatus { present, maybe, unanswered, absent, notConvoked }`
- `LineupPlayerStatus lineupPlayerStatus(ClubEvent event, String memberId)` — non convoqué = absent de `teamMemberIds` ou présent dans `excludedMemberIds` ; sinon selon `rsvpStatusForUser` (yes/maybe/none/no).
- `List<String> lineupBenchIds(ClubEvent event, LineupSlots placed)` — convoqués non placés, triés present → maybe → unanswered → absent (ordre stable de `teamMemberIds` à l'intérieur d'un groupe).
- `sealed class LineupSpot` : `ZoneSpot(int zone)`, `LiberoSpot()`, `BenchSpot()`.
- `LineupSlots placePlayer(LineupSlots slots, String memberId, LineupSpot to)` — retire `memberId` de sa place actuelle ; si `to` occupé par `other` et que `memberId` venait d'une case, `other` prend l'ancienne case (échange), s'il venait du banc `other` retourne au banc ; `BenchSpot` = retrait.
- `({LineupSlots slots, int emptied}) loadSavedLineup(SavedLineup saved, ClubEvent event)` — garde tout membre dont le statut ≠ `notConvoked` (absents inclus) ; `emptied` = cases retirées.
- `({int unavailable, int unconfirmed}) lineupWarnings(LineupSlots slots, ClubEvent event)` — `unavailable` = absent + notConvoked ; `unconfirmed` = maybe + unanswered.
- `String lineupNameKey(String name)` — `trim`, minuscules, espaces multiples → un espace.

- [ ] **Step 1 : tests** (un `ClubEvent` de test avec `teamMemberIds: [a,b,c,d,e]`, `excludedMemberIds: [e]`, rsvp `{a: yes, b: maybe, d: no}`) :
  - statuts : a present, b maybe, c unanswered, d absent, e notConvoked, z notConvoked.
  - `lineupBenchIds` avec a placé → `[b, c, d]` (e exclu, d en dernier).
  - `placePlayer` : banc→case vide ; banc→case occupée (l'occupant revient au banc) ; case→case occupée (échange) ; case→banc ; joueur déjà en zone 4 déposé en libéro → n'est plus en zone 4 (Review Focus 1).
  - `loadSavedLineup` d'une compo `{1:a, 2:d, 3:e, 4:z}` → garde a et d, `emptied == 2` (Review Focus 2, 4).
  - `lineupWarnings` sur `{1:a,2:b,3:c,4:d,5:e}` → `(unavailable: 2, unconfirmed: 2)`.
  - `lineupNameKey('  Six  de Base ')` == `'six de base'` (Review Focus 3).
- [ ] **Step 2 :** lancer le fichier → FAIL.
- [ ] **Step 3 :** implémenter.
- [ ] **Step 4 :** PASS ; analyze.
- [ ] **Step 5 :** commit `:sparkles: ajoute la logique de placement des titulaires`.

### Task 3 : service Firestore

**Files :**
- Create : `lib/services/lineup/match_lineup_service.dart`
- Modify : `lib/providers/service_providers.dart` (`matchLineupServiceProvider`)

**Interfaces — Consumes :** Task 1 (`LineupPaths`, modèles, `lineupSlotsToFirestore`), Task 2 (`lineupNameKey`).
**Produces :** `class MatchLineupService` (constructeur `{FirebaseFirestore? firestore}`, défaut `appFirestore`) :
- `Stream<List<SavedLineup>> watchSaved({required String clubId, required String teamId})` — tri `updatedAt` décroissant.
- `Future<SavedLineup?> findByNameKey({clubId, teamId, nameKey})`.
- `Future<SaveLineupResult> saveNamed({clubId, teamId, uid, name, LineupSlots slots})` — `enum SaveLineupResult { created, updated }` ; met à jour le doc de même `nameKey` s'il existe, sinon le crée (`createdBy`, `createdAt`).
- `Future<void> deleteSaved({clubId, teamId, lineupId})`.
- `Stream<MatchLineup?> watchMatch({clubId, eventId, teamId})`.
- `Future<void> validateMatch({clubId, eventId, teamId, uid, LineupSlots slots, String? sourceLineupId, String? sourceLineupName})` — `set` complet (pas de merge : une case vidée doit disparaître).

Pas de test unitaire (pas de faux Firestore dans le projet) : le service reste sans logique hors `lineupNameKey`, couvert par Task 2 ; les accès sont couverts par Task 4.

- [ ] **Step 1 :** implémenter + provider, `///` sur chaque méthode publique.
- [ ] **Step 2 :** analyze propre.
- [ ] **Step 3 :** commit `:sparkles: ajoute le service des compos de match`.

### Task 4 : règles Firestore

**Files :**
- Modify : `firestore.rules` (sous `teams/{teamId}` et sous `events/{eventId}`)
- Test : `rules-tests/firestore.rules.test.mjs` (nouvelle section après les tests d'entraînement, réutiliser `COACH`, `COACH_B`, `PLAYER`, `PARENT`, `ADMIN`, `as()`)

Règles :
- `match /lineups/{lineupId}` : `read` si `coachesAny(clubId, [teamId]) || can(clubId, 'admin')` ; `create, update, delete` si `coachesAny(clubId, [teamId])` ; `create/update` exigent `request.resource.data.name is string` et taille 1..40.
- `match /matchLineups/{teamId}` (sous l'événement) : fonction `lineupEvent()` = `trainingEvent()` existante ou équivalent ; `read` si (coach de `teamId` et `teamId in event.teamIds`) ou admin ; `write` si `event.type == 'match'`, `teamId in event.teamIds`, coach de `teamId`.

- [ ] **Step 1 : tests** — `"compo : le coach de l'équipe gère la bibliothèque, joueurs et parents n'y ont pas accès"` : COACH create/read/update/delete OK ; COACH_B (autre équipe) read/write KO ; PLAYER et PARENT read KO ; ADMIN read OK, write KO (s'il n'est pas coach) ; nom de 41 caractères KO. `"compo de match : coach de l'équipe sur un match seulement"` : write OK sur un événement `type: "match"`, KO sur `type: "training"`, KO si `teamId` ∉ `teamIds` ; PLAYER read KO.
- [ ] **Step 2 :** JDK 21 (voir CLAUDE.md) puis `cd rules-tests; npm test` → nouveaux tests FAIL.
- [ ] **Step 3 :** écrire les règles.
- [ ] **Step 4 :** `npm test` → tout PASS.
- [ ] **Step 5 :** commit `:lock: protège les compos de match (coachs uniquement)`.

### Task 5 : re-clé des fiches

**Files :**
- Modify : `functions/src/memberRekeyPlan.ts`, `functions/src/memberRekey.ts`
- Test : `functions/src/memberRekeyPlan.test.ts`, `rules-tests/member_rekey.test.mjs`

**Produces :** `export function buildLineupRekeyPatch(data: DocumentData, from: string, to: string): { slots?: Record<string,string>; liberoId?: string } | null` — `null` si `from` n'apparaît ni dans `slots` ni dans `liberoId`.

Dans `rewriteMemberReferences` : lister **toutes** les équipes du club (`teams.select().get()`) et, pour chacune, sa sous-collection `lineups` ; lister les `matchLineups` des événements de type `match` (collecter leurs refs dans la boucle paginée existante, indépendamment de `buildEventPatch`) ; appliquer via `updateEachInTransaction` ; ajouter `lineups` et `matchLineups` à `RekeyReferencesReport` (initialisés à 0).

- [ ] **Step 1 : tests unitaires** — patch de `slots {"1": from, "2": "x"}` → `{slots: {"1": to, "2": "x"}}` ; `liberoId: from` → `{liberoId: to}` ; absent → `null`.
- [ ] **Step 2 : test émulateur** dans `member_rekey.test.mjs` : seed d'une compo `teams/t1/lineups/l1` **et** `teams/t2/lineups/l2` où FROM n'est plus dans le roster de t2, plus `events/m1/matchLineups/t1` (type match) ; après `rekeyMemberToAccount`, les trois référencent `UID` ; relance → idempotent.
- [ ] **Step 3 :** `cd functions; npm test` et `cd rules-tests; npm test` → FAIL.
- [ ] **Step 4 :** implémenter.
- [ ] **Step 5 :** les deux suites PASS.
- [ ] **Step 6 :** commit `:recycle: le re-clé des fiches met à jour les compos de match`.

### Task 6 : tracé du demi-terrain partagé

**Files :**
- Create : `lib/widgets/common/whiteboard/volley_court_painter.dart`
- Modify : `lib/widgets/common/whiteboard/whiteboard_painter.dart` (`_paintCourt` délègue)

**Produces :** `void paintVolleyCourt(Canvas canvas, Size size, {required WhiteboardCourt court, required WhiteboardColors colors})` (corps actuel de `_paintCourt`, déplacé tel quel) et `Rect volleyCourtRect(Size size, WhiteboardCourt court)` (le rectangle du terrain, pour placer les cases).

- [ ] **Step 1 :** déplacer, sans changer le rendu.
- [ ] **Step 2 :** `fvm flutter test test/widgets` et les tests training existants → PASS ; analyze.
- [ ] **Step 3 :** commit `:recycle: extrait le tracé du demi-terrain de volley`.

### Task 7 : pile d'initiales responsive + tuile de compo

**Files :**
- Create : `lib/widgets/common/viro_avatar_stack.dart`, `lib/widgets/lists/match_lineup_list_tile.dart`
- Test : `test/widgets/common/viro_avatar_stack_test.dart`, `test/widgets/lists/match_lineup_list_tile_test.dart`

**Produces :**
- `({double step, int shown, bool fade}) avatarStackLayout({required int count, required double width, double size = 26, double gap = 4, double minStep = 13})` :
  ```
  natural = count*size + (count-1)*gap
  si natural <= width          → step = size+gap, shown = count, fade = false
  sinon step = (width-size)/(count-1)
    si step >= minStep         → shown = count, fade = false
    sinon step = minStep, shown = max(1, floor((width-size)/minStep)+1), fade = true
  ```
  Dégradé : les 4 dernières pastilles affichées ont une opacité décroissante (plancher 0.12).
- `class ViroAvatarStackItem { String label; ViroAvatarTone tone; }` avec `enum ViroAvatarTone { normal, libero, unconfirmed, unavailable }` (unavailable = pointillé rouge barré ; unconfirmed = pointillé orange ; libero = ambre ; normal = accent doux). `class ViroAvatarStack extends StatelessWidget` (items, `LayoutBuilder`, première pastille au-dessus, liseré `palette.surfaceCard`).
- `class MatchLineupListTile` : `SavedLineup lineup`, `List<ViroAvatarStackItem> avatars`, `({int unavailable, int unconfirmed}) warnings`, `VoidCallback onLoad`, `VoidCallback onDelete`, `bool confirmingDelete`, `VoidCallback onCancelDelete`, `VoidCallback onConfirmDelete`. Mini-terrain (6 points), nom, `ViroAvatarStack`, badges « n non dispo » (`danger`) / « n non confirmés » (`warning`) seulement si n > 0, corbeille = bouton icône (`ViroPressable` + `ViroIcon(ViroIcons.trash…)`, libellé accessible, cible ≥ `ViroSpacing.minTouchTarget`). En mode confirmation : texte de confirmation + boutons Annuler / Supprimer.

- [ ] **Step 1 : tests** — `avatarStackLayout(count: 7, width: 300)` → `fade false, step 30` ; `(count: 7, width: 120)` → `fade false`, `step ≈ 15.67` ; `(count: 15, width: 120)` → `fade true, shown 8` ; tuile : affiche le nom, « 1 non dispo », pas de badge orange quand `unconfirmed == 0`, tap corbeille appelle `onDelete`, mode confirmation affiche « Supprimer « Six de base » ? C'est définitif. ». Pastille « ? » pour un membre inconnu (Review Focus 4).
- [ ] **Step 2 :** FAIL.
- [ ] **Step 3 :** implémenter (+ libellés dans `AppCopy.lineup`).
- [ ] **Step 4 :** PASS ; analyze.
- [ ] **Step 5 :** commit `:sparkles: ajoute la tuile des compos enregistrées`.

### Task 8 : écran, état, route et bouton

**Files :**
- Create : `lib/features/lineup/providers/match_lineup_providers.dart`, `lib/features/lineup/screens/match_lineup_screen.dart`, `lib/features/lineup/widgets/lineup_court.dart`, `lib/features/lineup/widgets/lineup_bench.dart`, `lib/features/lineup/widgets/lineup_saved_sheet.dart`, `lib/features/lineup/widgets/lineup_save_sheet.dart`, `lib/copy/app_copy_lineup.dart`
- Modify : `lib/copy/app_copy.dart` (`static const lineup = AppCopyLineup();`), `lib/config/feature_flags.dart` (`matchLineupLive`, `true`), `lib/config/viro_icons.dart` (icône titulaires, sauvegarde, compos), `lib/config/routes.dart` (`clubMatchLineup = '/club/:clubId/events/:eventId/lineup'`, `clubMatchLineupPath(clubId, eventId)`), `lib/features/planning/widgets/planning_event_detail_sheet.dart` (`_canComposeLineup` + action dans `_staffActionsLeft`), `CHANGELOG.md` (`[Unreleased]`)
- Test : `test/features/lineup/match_lineup_controller_test.dart`

**Interfaces — Consumes :** Tasks 1–7, `clubMembersProvider(clubId)`, `clubProvider(clubId)`, `clubAccessProvider(clubId)`, flux de l'événement existant (celui de la fiche du match).
**Produces :**
- `typedef MatchLineupArgs = ({String clubId, String eventId, String teamId});`
- `class MatchLineupState { LineupSlots slots; String? selectedId; String? sourceLineupName; String? sourceLineupId; bool dirty; }`
- `final matchLineupControllerProvider = NotifierProvider.autoDispose.family<MatchLineupController, MatchLineupState, MatchLineupArgs>` — méthodes : `tapPlayer(String memberId)` (sélection / désélection ; un absent sur le banc n'est pas sélectionnable), `tapSpot(LineupSpot)` (place la sélection), `drop(String memberId, LineupSpot)`, `load(SavedLineup, ClubEvent) → int emptied`, `Future<void> validate()`, `Future<SaveLineupResult> saveAs(String name)`. À la première valeur de `watchMatch`, l'état est initialisé depuis la compo validée.
- `final savedLineupsProvider = StreamProvider.autoDispose.family<List<SavedLineup>, ({String clubId, String teamId})>`.
- `bool isVolleyballSport(String sport)` (normalisation comme `teamCategoriesForSport`) dans `lineup_logic.dart`.

Écran (composition seulement) : `ViroScaffold` + `ViroAppBar(fallbackRoute: …)`, en-tête titre + match/date + `ViroStatusBadge` `n/6 (+ libéro)` (success à 6/6) ; bouton « Compos enregistrées » + `ViroCountBadge` ; bouton icône Enregistrer (tooltip) ; « Basée sur « … » » ; `LineupCourt` (`CustomPaint` avec `paintVolleyCourt(court: WhiteboardCourt.half)` + `DragTarget` par zone, cases vides = cercle pointillé avec numéro) ; bandeau libéro ; `LineupBench` (`Draggable`/`LongPressDraggable` + tap, absents grisés + `ViroStatusBadge` danger « Absent », non draggables) ; bouton principal « Valider pour ce match ». `ViroHaptics.selection` au dépôt. Feuilles : `LineupSavedSheet` (liste de `MatchLineupListTile`, `ViroEmptyState`, confirmation de suppression sur la ligne) ; `LineupSaveSheet` (champ nom, erreur inline si vide, prérempli avec `sourceLineupName`).

- [ ] **Step 1 : tests controller** (ProviderContainer, service surchargé par un faux en mémoire implémentant les méthodes de Task 3) : tap banc puis tap zone → placé ; tap sur le même joueur → désélection ; tap sur un absent du banc → pas de sélection ; `load` d'une compo contenant un non convoqué → `emptied == 1` et `sourceLineupName` renseigné ; `validate()` avec 0 joueur appelle `validateMatch` avec `LineupSlots.empty` (Review Focus 5) ; un événement dont la réponse d'un titulaire passe à `no` laisse le joueur en place (Review Focus 2).
- [ ] **Step 2 :** FAIL.
- [ ] **Step 3 :** implémenter providers + controller.
- [ ] **Step 4 :** PASS.
- [ ] **Step 5 :** écran, widgets, copy, icônes, flag, route (`fallbackRoute` = accueil), bouton dans la fiche du match (conditions de Global Constraints), entrée CHANGELOG.
- [ ] **Step 6 :** `fvm flutter analyze --no-fatal-infos` puis `fvm flutter test` (garde-fous `badge_usage`, `selection_usage`, `haptics_usage`, `theme_palette_usage`, `member_key_usage`, `sources_encoding`) → PASS.
- [ ] **Step 7 :** vérification manuelle sur `v2-dev` : bouton visible pour le coach sur un match de volley, absent pour un joueur ; glisser, échanger, retirer ; enregistrer, recharger, supprimer ; rouvrir → compo validée rechargée.
- [ ] **Step 8 :** commit `:sparkles: ajoute la compo de match (titulaires volley) côté coach`.
