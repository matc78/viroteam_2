# Guide de lancement du club — plan de réalisation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal :** un guide sur les vrais écrans de l'app, proposé aux admins d'un club sans équipe, qui fait créer une équipe, générer son code, poser / annuler / supprimer un événement d'exemple et lier la poule fédé, avec analytics par étape.

**Architecture :** une brique d'overlay réutilisable (`lib/widgets/guide/`) posée au-dessus du `Navigator` via `MaterialApp.router(builder:)`, pilotée par un contrôleur Riverpod. Les écrans existants enveloppent leurs boutons dans `ViroGuideTarget` et signalent les actions réelles au contrôleur (appels explicites, sans effet hors guide). L'événement d'exemple porte `guideExample: true`, ignoré par tous les consommateurs serveur et masqué des autres comptes côté clients.

**Tech Stack :** Flutter (Riverpod, go_router), Firestore, Cloud Functions TypeScript (node:test), portail Next.js (vitest).

**Spec :** `docs/superpowers/specs/2026-12-21-guide-lancement-club-design.md`

## Global Constraints

- Tout en français (code, commentaires, copy, commits `:<gitmoji>: description`). Ne committer que si l'utilisateur l'a demandé pour l'exécution du plan.
- Flutter via `fvm` ; gate : `fvm flutter analyze --no-fatal-infos`.
- `appFirestore`, jamais `FirebaseFirestore.instance`. Noms de champs dans `lib/constants/firestore_fields.dart`.
- Fichiers source ≤ 500 lignes ; `///` sur chaque méthode publique ; pas de littéral FR dans un widget (tout via `AppCopy`).
- Thème : `context.viroPalette`, `ViroSpacing`, `ViroMotion`, `ViroHaptics` ; jamais `ViroColors.gray*/primary*/surface*` dans `lib/features|widgets|screens`, jamais `HapticFeedback`, jamais `Icons.*` (→ `ViroIcon` + `ViroIcons`), pas de `Navigator.push` (go_router), cibles ≥ `ViroSpacing.minTouchTarget` (44).
- Aucune comparaison de rôle : admin = `ClubAccess.isAdmin` via `clubAccessProvider(clubId)`.
- Toute nouvelle Function en double prod/dev (`x` / `xDev`) exportée depuis `functions/src/index.ts`.
- Analytics : `AnalyticsService`, sans PII, rien sans consentement (déjà géré par le service).
- Voix « pote de vestiaire », tutoiement ; **pas d'humour** sur l'annulation / suppression.
- Fichier UTF-8 (garde-fou `test/sources_encoding_test.dart`).
- Tests avec parcimonie : runs ciblés par tâche, suites complètes une seule fois en Task 13.

## Review Focus

1. **Rejeu avec un club peuplé** : l'événement d'exemple ne doit notifier personne ni apparaître chez les joueurs, ni dans le journal d'activité, ni dans les stats du vestiaire. → tests Task 1 (Functions) et Task 4 (filtre app).
2. **Cible absente** (écran modifié, card repliée, droit manquant) : l'overlay ne doit jamais figer ; l'étape est sautée avec `reason: target_missing` après `ClubGuideTiming.targetTimeout`. → test Task 10.
3. **Guide quitté en plein milieu avec un exemple en base** : l'app le supprime à la sortie ; à défaut, le job serveur le supprime après 24 h. → tests Task 2 et Task 10.
4. **Admin multi-clubs / club actif changé** : la proposition et le rappel visent un club précis (`clubId`), jamais « le club actif » implicite ; un club avec équipes ne déclenche rien. → tests Task 7.
5. **Annuler puis supprimer** : un événement annulé disparaît du planning ; le guide doit rouvrir lui-même la fiche de l'exemple annulé pour l'étape « supprimer ». → test Task 10.

---

## Structure des fichiers

| Fichier | Rôle |
|---|---|
| `functions/src/guideExample.ts` (+ `.test.ts`) | `isGuideExampleEvent(data)` + sélection des exemples à purger |
| `functions/src/guideExampleCleanup.ts` | job planifié `cleanupGuideExamples` / `cleanupGuideExamplesDev` |
| `lib/models/club_guide_progress.dart` | état persistant par club |
| `lib/services/guide/club_guide_service.dart` | lecture / écriture `users/{uid}.guides.clubLaunch` |
| `lib/services/guide/club_guide_flow.dart` | logique pure : étapes, proposition, rappel |
| `lib/features/guide/services/club_guide_analytics.dart` | événements analytics |
| `lib/features/guide/providers/club_guide_controller.dart` | contrôleur de session (Notifier) |
| `lib/features/guide/providers/club_guide_providers.dart` | providers proposition / rappel / ancres |
| `lib/features/guide/widgets/club_guide_host.dart` | hôte au-dessus du Navigator |
| `lib/features/guide/widgets/club_guide_offer_card.dart`, `club_guide_reminder_card.dart` | cartes de l'accueil |
| `lib/widgets/guide/viro_guide_target.dart`, `viro_guide_overlay.dart`, `viro_guide_spotlight.dart` | brique d'overlay réutilisable |
| `lib/config/viro_guide.dart` | dimensions / durées du guide |
| `lib/copy/app_copy_guide.dart` | textes |

---

### Task 1 : Functions — ignorer l'événement d'exemple partout

**Files :**
- Create : `functions/src/guideExample.ts`, `functions/src/guideExample.test.ts`
- Modify : `functions/src/notifications/triggers.ts` (`handleEventWritten` L93), `functions/src/notifications/schedulers.ts` (`processEventReminder` L71, digest L146), `functions/src/locker/lockerScheduler.ts` (filtre L222), `functions/src/eventConvocations.ts` (L23)

**Interfaces :**
- Produces : `export const GUIDE_EXAMPLE_FIELD = "guideExample";` ; `export function isGuideExampleEvent(data: DocumentData | undefined): boolean` (true seulement si `data?.guideExample === true`).

- [ ] **Step 1 : tests** dans `guideExample.test.ts` : `isGuideExampleEvent({guideExample:true}) === true` ; `false` pour `{}`, `undefined`, `{guideExample:"true"}`, `{guideExample:false}`.
- [ ] **Step 2 :** `cd functions && npm test` → FAIL (module absent).
- [ ] **Step 3 : implémenter** `guideExample.ts`, puis :
  - `handleEventWritten` : tout premier test, `if (isGuideExampleEvent(before) || isGuideExampleEvent(after)) return;` (avant suppression, création, `captureClubEvent`, annulation, restauration) — `before`/`after` = `data()` des snapshots existants.
  - `processEventReminder` et la boucle du digest : `continue`/`return` sur `isGuideExampleEvent(data)` à côté du test `canceled`.
  - `lockerScheduler` : exclure à côté de `canceled` (L222).
  - `updateEventConvocations` : rejeter comme un événement annulé (`failed-precondition`).
- [ ] **Step 4 :** `npm test` → PASS ; `npm run build` sans erreur.
- [ ] **Step 5 : commit** `:sparkles: functions : l'événement d'exemple du guide ne notifie ni ne compte nulle part`

### Task 2 : Functions — purge planifiée des exemples oubliés

**Files :**
- Create : `functions/src/guideExampleCleanup.ts`
- Modify : `functions/src/guideExample.ts` (+ test), `functions/src/index.ts`, `firestore.indexes.json`

**Interfaces :**
- Consumes : `GUIDE_EXAMPLE_FIELD` (Task 1).
- Produces : `export const GUIDE_EXAMPLE_MAX_AGE_MS = 24 * 60 * 60 * 1000;` ; `export function isStaleGuideExample(data: DocumentData, nowMs: number): boolean` (exemple dont `createdAt` est un Timestamp antérieur à `nowMs - GUIDE_EXAMPLE_MAX_AGE_MS` ; `createdAt` absent → true) ; exports `cleanupGuideExamples` / `cleanupGuideExamplesDev`.

- [ ] **Step 1 : tests** `isStaleGuideExample` : créé il y a 25 h → true ; il y a 1 h → false ; sans `createdAt` → true ; `guideExample` absent → false.
- [ ] **Step 2 :** `npm test` → FAIL.
- [ ] **Step 3 : implémenter.** Job sur le modèle `lockerScheduler.ts` L327-343 : `function defineCleanupGuideExamplesSchedule(databaseId)` → `onSchedule({schedule: "15 4 * * *", timeZone: "Europe/Paris", region: REGION, timeoutSeconds: 300}, () => runWithDatabase(databaseId, run))`. `run` : `db().collectionGroup("events").where(GUIDE_EXAMPLE_FIELD, "==", true).get()`, filtre `isClubEventDoc` (`notifications/clubEvents.ts:18`) + `isStaleGuideExample`, suppression par `BulkWriter`. Ajouter dans `firestore.indexes.json` un `fieldOverrides` `events.guideExample` avec index ASCENDING en portée `COLLECTION_GROUP` (et COLLECTION). Exporter les deux variantes dans `index.ts`.
- [ ] **Step 4 :** `npm test` → PASS.
- [ ] **Step 5 : commit** `:wastebasket: functions : purge quotidienne des événements d'exemple oubliés`

### Task 3 : App — marqueur `guideExample` dans le modèle et les mutations

**Files :**
- Modify : `lib/constants/firestore_fields.dart` (bloc events L117-154), `lib/models/club_event.dart` (constructeur L49, `fromFirestore` L256), `lib/services/event/event_mutations.dart` (L23, L147, L165), `lib/services/event_service.dart` (L212, L278, L321), `lib/features/planning/widgets/planning_event_detail_lifecycle.dart` (L69, L119)
- Test : `test/models/club_event_guide_example_test.dart`

**Interfaces :**
- Produces :
  - `FirestoreFields.guideExample = 'guideExample'`.
  - `ClubEvent.isGuideExample` (`bool`, défaut false) et `ClubEvent.creatorId` (`String?`) lus dans `fromFirestore`.
  - `createEvents({…, bool guideExample = false})` : écrit `guideExample: true` seulement si vrai, force la non-récurrence (ignore `recurrenceEndDate`), **n'appelle pas** `_activity.appendToBatch`.
  - `cancelEvent({…, bool guideExample = false})` / `deleteEvent({…, bool guideExample = false})` : pas d'écriture au journal si vrai. Les façades `EventService` relaient le paramètre ; `cancelPlanningEvent` / `deletePlanningEvent` passent `event.isGuideExample`.
  - `Future<String?> EventService.findGuideExampleEventId({required String clubId, required String creatorId})` : requête `guideExample == true` + `creatorId == creatorId`, `limit(1)`.
  - `Future<ClubEvent?> EventService.getEvent({required String clubId, required String eventId})`.

- [ ] **Step 1 : test** `fromFirestore` sur un doc `{…, guideExample: true, creatorId: 'u1'}` → `isGuideExample` true, `creatorId` 'u1' ; sans champ → false / null. (Construire le snapshot avec un faux `DocumentSnapshot` maison, sur le modèle des helpers de `test/helpers/`.)
- [ ] **Step 2 :** `fvm flutter test test/models/club_event_guide_example_test.dart` → FAIL.
- [ ] **Step 3 : implémenter** les points ci-dessus.
- [ ] **Step 4 :** test → PASS ; `fvm flutter analyze --no-fatal-infos` propre.
- [ ] **Step 5 : commit** `:sparkles: événements : marqueur d'exemple du guide, sans journal d'activité`

### Task 4 : App — masquer l'exemple aux autres comptes

**Files :**
- Create : `lib/services/event/guide_example_visibility.dart`, `test/services/event/guide_example_visibility_test.dart`
- Modify : `lib/services/event/event_day_queries.dart` (filtres `canceled` L16, L54, L95), `lib/services/event/event_date_helpers.dart` (`filterUpcomingWindow` L63), le constructeur d'`EventService` pour fournir l'uid courant

**Interfaces :**
- Produces : `bool isHiddenGuideExample(ClubEvent event, {required String? viewerUid})` → true si `event.isGuideExample && event.creatorId != viewerUid`. L'uid vient d'un `String? Function() currentUid` injecté dans `EventService` (défaut : `FirebaseAuth.instance.currentUser?.uid`) et transmis aux helpers.

- [ ] **Step 1 : tests** : exemple créé par u1 vu par u1 → visible ; vu par u2 → masqué ; vu sans uid → masqué ; événement normal → jamais masqué.
- [ ] **Step 2 :** run → FAIL.
- [ ] **Step 3 : implémenter** et appliquer le filtre partout où `canceled` est déjà filtré.
- [ ] **Step 4 :** run → PASS.
- [ ] **Step 5 : commit** `:see_no_evil: planning : l'exemple du guide n'est visible que de son créateur`

### Task 5 : Portail — ne jamais afficher l'exemple

**Files :**
- Modify : `portal/src/lib/firebase/constants.ts` (`Fields.guideExample`), `portal/src/lib/firebase/eventParsing.ts` (`parseClubEvent` L115)
- Test : test vitest voisin de `eventParsing` (créer `eventParsing.guideExample.test.ts` si le fichier de test existant dépasse 500 lignes)

- [ ] **Step 1 : test** `parseClubEvent` d'un doc `guideExample: true` → `null` ; sans champ → événement parsé.
- [ ] **Step 2 :** `cd portal && npx vitest run <fichier>` → FAIL.
- [ ] **Step 3 : implémenter** (retour `null` comme pour `canceled`).
- [ ] **Step 4 :** → PASS.
- [ ] **Step 5 : commit** `:see_no_evil: portail : masque l'événement d'exemple du guide`

### Task 6 : État persistant du guide

**Files :**
- Create : `lib/models/club_guide_progress.dart`, `lib/services/guide/club_guide_service.dart`, `test/models/club_guide_progress_test.dart`
- Modify : `lib/constants/firestore_fields.dart` (`guides`, `clubLaunch`), `lib/models/viro_user.dart` (`fromFirestore` L76), `lib/providers/service_providers.dart`

**Interfaces :**
- Produces :
  - `enum ClubGuideStatus { inProgress, skipped, completed, dismissed }` (valeurs stockées : `in_progress`, `skipped`, `completed`, `dismissed`).
  - `class ClubGuideProgress { final ClubGuideStatus status; final ClubGuideStep step; final String? teamId; final DateTime? startedAt, updatedAt, completedAt; Map<String, Object?> toMap(); factory ClubGuideProgress.fromMap(Map<String, dynamic>); }` (`ClubGuideStep` défini Task 7 ; valeur inconnue → `ClubGuideStep.home`).
  - `ViroUser.clubLaunchGuides` : `Map<String, ClubGuideProgress>` (clé = clubId), vide par défaut.
  - `ClubGuideService({FirebaseFirestore? firestore})` : `Future<void> saveProgress({required String uid, required String clubId, required ClubGuideProgress progress})` — `set({guides: {clubLaunch: {clubId: progress.toMap()}}}, SetOptions(merge: true))` ; provider `clubGuideServiceProvider`.

- [ ] **Step 1 : tests** aller-retour `toMap`/`fromMap` pour chaque statut ; statut inconnu → `skipped` ; `ViroUser` sans `guides` → map vide.
- [ ] **Step 2 :** run → FAIL.
- [ ] **Step 3 : implémenter.**
- [ ] **Step 4 :** run → PASS.
- [ ] **Step 5 : commit** `:card_file_box: guide : état de progression par club dans users/{uid}`

> Ordre : Task 7 définit `ClubGuideStep` ; l'implémenteur peut créer l'enum dès cette tâche dans `club_guide_flow.dart`.

### Task 7 : Logique pure du guide

**Files :**
- Create : `lib/services/guide/club_guide_flow.dart`, `test/services/guide/club_guide_flow_test.dart`

**Interfaces :**
- Produces :
  - `enum ClubGuideStep { home, team, teamCode, event, cancelEvent, deleteEvent, federation, done }`.
  - `List<ClubGuideStep> clubGuideSteps({required bool federationAvailable})` → toujours `home, team, teamCode, event, cancelEvent, deleteEvent`, puis `federation` si `federationAvailable`, puis `done`.
  - `bool isFederationStepExplanatory({required bool teamAlreadyLinked})` → `teamAlreadyLinked` (l'étape montre où ça se trouve, bouton « Suivant », sans action réelle).
  - `bool isTeamStepAChoice({required int existingTeamCount})` → `existingTeamCount > 0` (rejeu : choisir une équipe existante → action `teamChosen`).
  - `ClubGuideStep? nextClubGuideStep(ClubGuideStep current, List<ClubGuideStep> steps)`.
  - `String? pickClubGuideOffer({required List<String> clubIds, required bool Function(String clubId) isAdmin, required Map<String, int> teamCountByClub, required Map<String, ClubGuideProgress> guides})` → premier club admin, 0 équipe, sans état.
  - `String? pickClubGuideReminder({…mêmes params sans teamCount})` → premier club admin dont l'état est `skipped` ou `inProgress`.

- [ ] **Step 1 : tests** :
  - sport sans fédé → pas de `federation` ; avec → `federation` avant `done` ;
  - `nextClubGuideStep(deleteEvent)` → `federation` ou `done` ;
  - offre : club admin sans équipe ni état → retenu ; club avec 1 équipe → null ; club non admin → null ; état `dismissed`/`skipped`/`completed` → null ; deux clubs éligibles → le premier de `clubIds` ;
  - rappel : `skipped` → retenu ; `completed`/`dismissed` → null ; non admin → null.
- [ ] **Step 2 :** run → FAIL.
  - `isFederationStepExplanatory(teamAlreadyLinked: true)` → true ; `isTeamStepAChoice(existingTeamCount: 0)` → false, `2` → true.
- [ ] **Step 3 : implémenter.**
- [ ] **Step 4 :** run → PASS.
- [ ] **Step 5 : commit** `:sparkles: guide : enchaînement des étapes, proposition et rappel`

### Task 8 : Analytics du guide

**Files :**
- Create : `lib/features/guide/services/club_guide_analytics.dart`, `test/features/guide/club_guide_analytics_test.dart`
- Modify : `docs/analytics_events.csv`, `docs/ANALYTICS.md` (funnel d'activation)

**Interfaces :**
- Produces : `class ClubGuideAnalytics(AnalyticsService)` sur le modèle de `ClubSetupAnalytics`, provider `clubGuideAnalyticsProvider` ; méthodes `started({required bool replay})`, `stepViewed(ClubGuideStep)`, `stepCompleted(ClubGuideStep)`, `stepSkipped(ClubGuideStep, ClubGuideSkipReason)`, `exited(ClubGuideStep)`, `completed()`. `enum ClubGuideSkipReason { user, targetMissing, notApplicable }` → `user`, `target_missing`, `not_applicable`. Événements : `club_guide_started` (`replay` bool), `club_guide_step_viewed`, `club_guide_step_completed`, `club_guide_step_skipped` (`step`, `reason`), `club_guide_exited` (`step`), `club_guide_completed`, `club_guide_replayed` (émis par `started(replay: true)` en plus de `club_guide_started`). `step` = nom snake_case de l'enum (`team_code`, `cancel_event`…).

- [ ] **Step 1 : tests** avec `RecordingAnalyticsClient` : noms et propriétés exacts ci-dessus.
- [ ] **Step 2 :** run → FAIL.
- [ ] **Step 3 : implémenter** + lignes CSV (format `;`, guillemets, BOM conservé) + funnel dans `ANALYTICS.md`.
- [ ] **Step 4 :** run → PASS.
- [ ] **Step 5 : commit** `:chart_with_upwards_trend: guide : événements analytics par étape`

### Task 9 : Brique d'overlay réutilisable

**Files :**
- Create : `lib/config/viro_guide.dart`, `lib/widgets/guide/viro_guide_target.dart`, `lib/widgets/guide/viro_guide_overlay.dart`, `lib/widgets/guide/viro_guide_spotlight.dart`, `test/widgets/guide/viro_guide_overlay_test.dart`

**Interfaces :**
- Produces :
  - `abstract final class ViroGuide { holePadding (ViroSpacing.sm), holeRadius (ViroSpacing.cardRadius), bubbleMaxWidth (320), scrimOpacity (0.6) }` et `abstract final class ClubGuideTiming { targetTimeout = Duration(seconds: 3) }`.
  - `final viroGuideAnchorsProvider = NotifierProvider<ViroGuideAnchors, Map<String, GlobalKey>>` ; `ViroGuideTarget({required String anchorId, required Widget child})` s'y enregistre (`initState`) et se retire (`dispose`).
  - `ViroGuideOverlay({required Rect? hole, required String title, required String body, String? primaryLabel, VoidCallback? onPrimary, required VoidCallback onSkipStep, required VoidCallback onExit, required int stepIndex, required int stepCount})` : voile `palette` assombri hors du trou, taps **traversants dans le trou** et absorbés ailleurs (hit-test personnalisé dans `viro_guide_spotlight.dart`), bulle placée au-dessus ou au-dessous du trou selon la place, barre « Passer l'étape » / « Quitter le guide » (cibles ≥ 44), bulle annoncée au lecteur d'écran (`Semantics(liveRegion: true)`), `hole == null` → bulle centrée sans découpe.

- [ ] **Step 1 : tests widget** : un `ElevatedButton` sous le trou reçoit le tap ; un bouton hors du trou ne le reçoit pas ; « Passer l'étape » et « Quitter le guide » appellent leurs callbacks ; `hole: null` affiche la bulle sans erreur ; taille des boutons ≥ 44.
- [ ] **Step 2 :** run → FAIL.
- [ ] **Step 3 : implémenter** (textes reçus en paramètres : la brique ne lit pas `AppCopy` ; libellés « Passer » / « Quitter » passés par l'hôte).
- [ ] **Step 4 :** run → PASS ; tests garde-fous thème / haptique ciblés → PASS.
- [ ] **Step 5 : commit** `:sparkles: brique d'overlay de guide (découpe, bulle, barre de sortie)`

### Task 10 : Contrôleur, hôte et textes

**Files :**
- Create : `lib/features/guide/providers/club_guide_controller.dart`, `lib/features/guide/providers/club_guide_providers.dart`, `lib/features/guide/widgets/club_guide_host.dart`, `lib/copy/app_copy_guide.dart`, `test/features/guide/club_guide_controller_test.dart`
- Modify : `lib/copy/app_copy.dart` (`part` + `static const guide = AppCopyGuide();`), `lib/app/viro_app.dart` (`MaterialApp.router(builder:)` enveloppe l'enfant dans `ClubGuideHost`)

**Interfaces :**
- Consumes : Tasks 3, 6, 7, 8, 9.
- Produces :
  - `class ClubGuideSession { final String clubId; final List<ClubGuideStep> steps; final ClubGuideStep step; final String? teamId; final String? exampleEventId; final bool replay; }`.
  - `final clubGuideControllerProvider = NotifierProvider<ClubGuideController, ClubGuideSession?>` avec :
    - `Future<void> start({required String clubId, required bool replay})` (calcule les étapes depuis `club.sport` → `FederationProvider.forSport` et les équipes ; reprend `step`/`teamId` d'un état `inProgress`) ;
    - `void reportAction(ClubGuideAction action, {String? teamId})` — `enum ClubGuideAction { teamCreated, teamChosen, teamCodeGenerated, exampleEventCreated, exampleEventCanceled, exampleEventDeleted, federationLinked }` ; ignoré si aucune session ou si l'action ne correspond pas à l'étape courante ;
    - Étape `home` : sous-bulles successives sur `ClubGuideAnchors.homeAnchors` (liste ordonnée), bouton « Suivant » (`onPrimary`) ; la dernière passe à `team`.
    - `void next()` : avance une étape explicative (sous-bulle `home`, `federation` déjà liée, `done`).
    - `Future<void> skipStep()`, `Future<void> exit()` (supprime l'exemple s'il existe, via `findGuideExampleEventId` puis `deleteEvent(guideExample: true)`), `Future<void> later()` (statut `skipped` sans session), `Future<void> dismiss()` (statut `dismissed`).
    - Chaque transition : `saveProgress` + analytics (Task 8) + `ViroHaptics.selection()` à l'avance ; `ViroHaptics.success()` à `done`.
    - Après `exampleEventCreated` : résout l'id via `findGuideExampleEventId`, navigue vers `clubPlanningPath(clubId, date:, eventId:)`.
    - Après `exampleEventCanceled` : récupère l'événement par `getEvent` et rouvre lui-même `PlanningEventDetailSheet.show` sur l'exemple annulé (il a disparu du planning).
  - `ClubGuideHost` : lit la session, résout `GlobalKey` de l'ancre de l'étape (`ClubGuideAnchors.<step>` : constantes `String` dans `club_guide_providers.dart`), navigue au besoin (go_router : `clubManageTeamsPath`, `clubPlanningPath`, `AppRoutes.home`), et si l'ancre reste introuvable après `ClubGuideTiming.targetTimeout` → `skipStep` avec `ClubGuideSkipReason.targetMissing`.
  - `AppCopyGuide` : titres + phrase par étape, `offerTitle`, `offerStart` (« C'est parti »), `offerLater` (« Plus tard »), `skipStep`, `exitGuide`, `reminderTitle`, `reminderResume`, `reminderDismiss` (« Ne plus afficher »), `replayGuide` (« Rejouer le guide »), `doneTitle`, `doneBody` (mentionne que le guide est rejouable), `chooseTeamTitle` (rejeu), `federationAlreadyLinked`. Ton sobre sur `cancelEvent` / `deleteEvent`.

- [ ] **Step 1 : tests contrôleur** (`ProviderContainer` + faux `ClubGuideService`, faux `EventService` maison, `RecordingAnalyticsClient`) :
  - `start` → étape `home`, état `inProgress` sauvegardé, `club_guide_started` ;
  - `reportAction(teamCreated, teamId: 't1')` à l'étape `team` → `teamCode`, `teamId` = t1 ; la même action à l'étape `event` → ignorée ;
  - `exampleEventCanceled` → étape `deleteEvent` et `getEvent` appelé ;
  - `exit()` avec un exemple existant → `deleteEvent(guideExample: true)` appelé, `club_guide_exited` ;
  - dernière étape → `completed` sauvegardé, `club_guide_completed` ;
  - `later()` → statut `skipped` ;
  - hôte : ancre absente plus de `targetTimeout` (`tester.pump(ClubGuideTiming.targetTimeout)`) → étape sautée, `reason: target_missing`.
- [ ] **Step 2 :** run → FAIL.
- [ ] **Step 3 : implémenter.**
- [ ] **Step 4 :** run → PASS.
- [ ] **Step 5 : commit** `:sparkles: guide : contrôleur de session, hôte d'overlay et textes`

### Task 11 : Brancher les vraies cibles et actions

**Files (Modify) :**
- `lib/features/home/screens/home_member_screen.dart` (cibles `home.*` sur l'en-tête, le bloc événements / `HomeQuietContent`, la barre de clubs)
- `lib/features/teams/widgets/manage_teams_body.dart` (`createClubTeam` L25 renvoie l'id → `Future<String?>` ; cible sur le bouton d'état vide L143-152) et `teams_hub_screen.dart` (cible sur le FAB L69-85)
- `lib/features/teams/widgets/manage_team_card.dart` (déplier d'office la carte de l'équipe du guide ; cible sur le bouton inviter de `TeamQuickActions` ; cible sur la section fédé ~L240)
- `lib/features/teams/widgets/invite_team_sheet.dart` (`reportAction(teamCodeGenerated)` quand `_load()` obtient un code)
- `lib/features/planning/widgets/club_planning_chrome.dart` (cible sur `ClubPlanningFab`) ; `AppRoutes.clubAddEventPath(clubId, {date, bool guide = false})` → `?guide=1`
- `lib/features/planning/screens/add_event_screen.dart` + `add_event_form_controller.dart` : mode guide = titre `AppCopy.guide.exampleEventTitle` (« Entraînement d'exemple »), date J+1, `teamId` de la session, type entraînement, `isRecurring` false et non modifiable, `guideExample: true` transmis à `createEvents`, puis `reportAction(exampleEventCreated)`
- `planning_event_detail_sheet.dart` (cibles sur Annuler L403 et Supprimer L422) et `planning_event_detail_lifecycle.dart` (`reportAction(exampleEventCanceled|exampleEventDeleted)` si `event.isGuideExample` ; pas de dialogue de portée série pour un exemple)
- `team_federation_section.dart` (cible sur le bloc L201-219 ; `reportAction(federationLinked)` si `showTeamFederationLinkSheet` renvoie true)

- [ ] **Step 1 : test widget** `test/features/guide/club_guide_targets_test.dart` : `AddEventScreen` en mode guide → titre pré-rempli, interrupteur de récurrence absent/désactivé ; `ManageTeamCard` de l'équipe du guide → dépliée.
- [ ] **Step 2 :** run → FAIL.
- [ ] **Step 3 : implémenter** (chaque `reportAction` est un no-op hors guide ; ne rien changer au comportement normal).
- [ ] **Step 4 :** run → PASS ; tests existants des fichiers touchés → PASS.
- [ ] **Step 5 : commit** `:sparkles: guide : cibles et signalement des actions sur les vrais écrans`

### Task 12 : Proposition, rappel et « Rejouer le guide »

**Files :**
- Create : `lib/features/guide/widgets/club_guide_offer_card.dart`, `lib/features/guide/widgets/club_guide_reminder_card.dart`, `test/features/guide/club_guide_cards_test.dart`
- Modify : `lib/features/guide/providers/club_guide_providers.dart` (`clubGuideOfferProvider`, `clubGuideReminderProvider` : `Provider<String?>` fondés sur `userClubsProvider`, `clubAccessProvider`, `homeClubTeamsProvider`, `viroUserProvider` + Task 7), `home_member_screen.dart` (`SliverToBoxAdapter` après `FeeReminderBanner` ~L323 : l'offre si présente, sinon le rappel), `club_settings_screen.dart` (ligne « Rejouer le guide », admins seulement → `start(replay: true)`)

- [ ] **Step 1 : tests widget** : offre → « C'est parti » appelle `start(replay: false)`, « Plus tard » appelle `later()` ; rappel → « Reprendre » appelle `start`, « Ne plus afficher » appelle `dismiss()` ; ligne de paramètres absente pour un non-admin.
- [ ] **Step 2 :** run → FAIL.
- [ ] **Step 3 : implémenter** (`ViroCard`, `ViroIcon`, `AppCopy.guide`).
- [ ] **Step 4 :** run → PASS.
- [ ] **Step 5 : commit** `:sparkles: guide : proposition sur l'accueil, rappel et entrée pour le rejouer`

### Task 13 : Documentation et vérification finale

**Files :** `CHANGELOG.md` (`[Unreleased]`), `PROJECT_CONVENTIONS.md` + `CLAUDE.md` (ligne du tableau « Réutiliser » : guide / overlay → `ViroGuideTarget` + `ViroGuideOverlay`)

- [ ] **Step 1 :** CHANGELOG + conventions (les deux fichiers).
- [ ] **Step 2 :** `fvm flutter analyze --no-fatal-infos` → aucun warning/erreur.
- [ ] **Step 3 :** `fvm flutter test` → tout vert.
- [ ] **Step 4 :** `cd functions && npm test` → vert ; `cd portal && npm test && npm run lint` → vert.
- [ ] **Step 5 :** parcours manuel sur la base dev (`fvm flutter run`) avec un club neuf de volley : les 7 étapes, puis rejeu sur ce club peuplé d'un 2e compte joueur → aucune notification reçue par le joueur, exemple invisible chez lui.
- [ ] **Step 6 : commit** `:memo: guide de lancement : changelog et conventions`
