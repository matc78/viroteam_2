# Vestiaire : réactivité, usage et clicker — plan d'implémentation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ajouter au vestiaire les trophées de réactivité (l'éclair, le retardataire), d'usage en opt-in (le plus accro, le plus fidèle) et le clicker caché « Le doigt d'or ».

**Architecture:** Réactivité et usage s'ajoutent au calcul de nuit `computeLockerStats` (fonctions pures testées dans `functions/src/locker/`). Le clicker passe par deux callables doublées (`startLockerClicker`, `submitLockerClicker`) qui tiennent la limite hebdo et le record de l'équipe en direct. L'app mesure l'usage (seulement après opt-in) dans `users/{uid}/usageDays`, lit les nouveaux champs et affiche les trophées, la feuille d'opt-in et le jeu.

**Tech Stack:** Flutter (FVM 3.44.8, Riverpod, go_router), Cloud Functions TypeScript (`defineDualCallable`, `onSchedule`, `runWithDatabase`), Firestore rules + `rules-tests/`, portail Next.js (une écriture RSVP).

**Spec:** `docs/superpowers/specs/2026-12-16-vestiaire-reactivite-usage-clicker-design.md` (suite de `docs/superpowers/specs/2026-12-15-vue-club-vitrine-vestiaire-design.md`).

## Global Constraints

- Tout en français (code commenté, tests, commits gitmoji `:<emoji>: description`), `///` / `/** */` sur les membres publics, **500 lignes max** par fichier source.
- Droits purs via `ClubAccess` (app), `permissions.ts` (Functions), `can()` (règles) — aucune comparaison de rôle (garde-fous `permission_usage_test`, `permissionUsage.test.ts`).
- Clé membre = id de `members/{id}` ; l'uid d'une fiche = son `accountUid` ; jamais de repli `accountUid ?? memberId`.
- `appFirestore` seulement ; noms de collections dans `ProjectConfig`, champs dans `lib/constants/firestore_fields.dart` (+ équivalent TS).
- Toute callable : `defineDualCallable`, exportée prod **et** `Dev` depuis `functions/src/index.ts` ; l'app l'appelle via `cloudCallableName`.
- Textes via `AppCopy` (voix pote de vestiaire ; pas d'humour sur le consentement refusé, les erreurs, un score refusé) ; palette, `ViroIcons`, `ViroHaptics`, `ViroPressable`, tuiles dans `lib/widgets/lists/` avec test.
- Fenêtre 30 jours, seuil 3 convocations (comme le vestiaire existant) ; réactivité classée sur le **délai médian** convocation → première réponse ; sans réponse = délai maximal (début − `createdAt`) ; affichage de l'**avance moyenne** avant l'événement (« 2 j 4 h », « 5 h 20 », « 12 min »).
- Piquant coupé (`teams.lockerSpicyTrophies` absent/false) : pas de retardataire, éclair réduit aux 3 premiers, pas de `medianDelaySec` ni `unanswered` par joueur.
- Usage : seulement les comptes `users/{uid}.usageStatsOptIn == true` **et** dans aucune équipe de moins de 15 ans du club ; ouverture = premier plan après ≥ 30 s d'arrière-plan ou démarrage à froid ; session plafonnée à 2 h ; bornes d'écriture ≤ 86 400 s et ≤ 500 ouvertures par jour ; purge > 60 jours.
- Clicker : une partie par semaine ISO (lundi 0 h Europe/Paris) par compte et par club ; `durationMs` ∈ [9 500, 12 000] ; `taps ≤ 200` ; partie lancée = semaine consommée ; record absolu par clé de saison = `seasonEndDate` du club (`yyyy-mm-dd`, ou `none`).
- Copy du bandeau analytics à la **première personne** : « Tu me files un coup de main ? », « Tu m'aides à améliorer l'app. Rien n'est revendu, rien ne sert à de la pub. »
- **Tests avec parcimonie (consigne utilisateur)** : pas de run « pour voir échouer » ; un run ciblé par tâche (les fichiers de test touchés + garde-fous concernés) ; suites complètes, `rules-tests` et `flutter analyze` du projet entier **une seule fois** à la tâche 12. `fvm` se lance depuis PowerShell.

## Review Focus

1. **Réponse modifiée après coup** : un joueur qui a répondu « oui » dès la convocation puis passe à « non » la veille doit rester rapide (première réponse), pas devenir retardataire.
2. **Événement sans `createdAt`** (données anciennes) ou créé après son début : ignoré pour la réactivité, jamais de délai négatif.
3. **Équipe où moins de 2 comptes ont opté** : les trophées d'usage affichent « Rejoins la course », pas un podium d'une personne ni un faux vide.
4. **Joueur d'une équipe U15 qui avait opté** (ou qui est ajouté à une U15 après) : plus de feuille d'opt-in, et son usage n'apparaît plus au calcul suivant.
5. **Partie lancée puis app tuée** : la semaine reste consommée, l'écran du trophée dit « Prochaine partie lundi », aucun score fantôme.

---

### Task 1: première réponse `rsvpFirstAt` (écrivains)

**Files:**
- Modify: `lib/constants/firestore_fields.dart` (`rsvpFirstAt`), `lib/models/club_event.dart` (`Map<String, DateTime> rsvpFirstAt`, `DateTime? firstRsvpAtForUser(String memberId)` = `rsvpFirstAt[id] ?? rsvpUpdatedAt[id]`), `lib/services/event/event_rsvp_operations.dart` (écrit `rsvpFirstAt.{id}` = `serverTimestamp()` seulement si l'événement chargé n'en a pas pour cet id ; suppression de réponse : ne touche pas `rsvpFirstAt`), `portal/src/lib/firebase/eventRsvpWrite.ts` (même règle ; le champ dans `Fields`), `functions/src/guardians/events.ts` (même règle côté Admin SDK, lecture préalable de l'événement déjà faite), `functions/src/eventConvocationsUtils.ts` (`PER_MEMBER_EVENT_MAPS` + `"rsvpFirstAt"`), `functions/src/memberRekeyPlan.ts` / `memberRekeyReferences.ts` / `functions/src/eventAudienceMigrate.ts` (déplacer `rsvpFirstAt` comme `rsvpUpdatedAt` ; au re-clé, garder le plus ancien des deux)
- Test: `functions/src/eventConvocationsUtils.test.ts`, `functions/src/memberRekeyPlan.test.ts`, `test/models/club_event_test.dart` (ou le test existant du modèle), `portal` : test vitest existant de `eventRsvpWrite` s'il y en a un

**Interfaces:**
- Produces: champ d'événement `rsvpFirstAt.{memberId}` (Timestamp, écrit une fois) ; `ClubEvent.firstRsvpAtForUser`.

- [ ] **Step 1: tests** — `PER_MEMBER_EVENT_MAPS` purge aussi `rsvpFirstAt.{id}` ; re-clé : `rsvpFirstAt` déplacé vers l'id canonique et le plus ancien gagne ; modèle : `firstRsvpAtForUser` retombe sur `rsvpUpdatedAt` ; écriture app : patch contient `rsvpFirstAt.{id}` à la première réponse, pas à la deuxième.
- [ ] **Step 2: implémenter.**
- [ ] **Step 3: run ciblé** — fichiers de test ci-dessus (Functions : `npm run build` + `node --test` sur les fichiers compilés ; Flutter via PowerShell ; portail `npx vitest run <fichier>`), + `test/member_key_usage_test.dart`, `functions/src/memberKeyUsage.test.ts`.
- [ ] **Step 4: commit** — `:sparkles: enregistre l'heure de la première réponse à une convocation`.

### Task 2: règles Firestore (première réponse, usage, clicker)

**Files:**
- Modify: `firestore.rules` — `onlyOwnAudienceUpdate` (clé `rsvpFirstAt` autorisée, `ownServerTimestampOk('rsvpFirstAt')`, et écriture seulement si `!(request.auth.uid in resource.data.get('rsvpFirstAt', {}))`), `noForeignRsvpWrite`, `partialCoachAudienceSyncOk`, `staffEventUpdateOk` (`rsvpFirstAt` traité comme `rsvpUpdatedAt`) ; `users/{uid}/usageDays/{dayId}` (lecture/écriture propriétaire, clés `seconds`/`opens` seulement, entiers ≥ 0, ≤ 86 400 et ≤ 500, `delete` propriétaire) ; `users/{uid}` : `usageStatsOptIn` booléen modifiable par le propriétaire (vérifier la règle existante) ; `clubs/{clubId}/lockerClicker/{memberId}` (lecture si `memberId == request.auth.uid`, écriture `false`) ; `match /clicker/{docId}` imbriqué dans `lockerStats/{docId}` (même lecture que le document d'équipe, jamais `_club`, écriture `false`)
- Create: `rules-tests/locker_reactivity_usage.test.mjs` (modèle : `rules-tests/locker_stats.test.mjs`)

- [ ] **Step 1: tests** — `membre pose rsvpFirstAt à request.time à sa première réponse`, `rsvpFirstAt refusé s'il existe déjà`, `rsvpFirstAt d'un autre refusé`, `horodatage client arbitraire refusé`, `usageDays : propriétaire écrit seconds/opens bornés, autre compte refusé, 90000 s refusé, clé inconnue refusée`, `lockerClicker : propriétaire lit, autre refusé, personne n'écrit`, `clicker/records : joueur de l'équipe lit, autre équipe refusée, personne n'écrit`, `usageStatsOptIn : propriétaire bascule, autre refusé`.
- [ ] **Step 2: écrire les règles** (pas de run : les tests de règles tournent à la tâche 12).
- [ ] **Step 3: commit** — `:lock: règles de la première réponse, de l'usage et du clicker`.

### Task 3: réactivité (calcul pur, Functions)

**Files:**
- Modify: `functions/src/locker/lockerTypes.ts` (`LockerEvent.createdAt: Date | null`, `LockerEvent.firstRsvpAt: Record<string, Date>` ; `LockerPlayerStats.reactivity?: { medianDelaySec?: number; avgLeadSec: number | null; unanswered?: number }` ; `TeamLockerDoc.trophies.quickest: RankEntry[]`, `slowest?: RankEntry[]`), `functions/src/locker/lockerParse.ts` (lire `createdAt`, `rsvpFirstAt`, repli `rsvpUpdatedAt`), `functions/src/locker/lockerTeamStats.ts` (appel du nouveau module)
- Create: `functions/src/locker/lockerReactivity.ts`, `functions/src/locker/lockerReactivity.test.ts`

**Interfaces:**
- Produces: `computeReactivity(events: LockerEvent[], memberIds: string[], spicy: boolean): { perPlayer: Record<string, LockerPlayerStats["reactivity"]>; quickest: RankEntry[]; slowest?: RankEntry[] }` — `events` déjà filtrés sur la fenêtre et l'équipe ; `memberIds` = joueurs classables (coachs exclus). `quickest` : délai médian croissant (valeur = `medianDelaySec`) ; piquant coupé → 3 premières entrées classées seulement. `slowest` : décroissant, seulement si `spicy`. Réutiliser `rankEntries` (seuil 3 convocations comptées).

- [ ] **Step 1: tests** — `première réponse tôt puis changement la veille : reste rapide` (vigilance 1), `sans réponse = début − createdAt`, `événement sans createdAt ignoré` (vigilance 2), `réponse avant createdAt bornée à 0`, `médiane et non moyenne`, `avgLeadSec = moyenne des débuts − premières réponses`, `piquant coupé : quickest à 3 entrées, pas de slowest, pas de medianDelaySec ni unanswered`, `moins de 3 convocations : rang null`, parse : `rsvpFirstAt prioritaire, repli rsvpUpdatedAt`.
- [ ] **Step 2: implémenter** ; `computeTeamLocker` remplit `players.<id>.reactivity` et les trophées.
- [ ] **Step 3: run ciblé** — `lockerReactivity`, `lockerTeamStats`, `lockerParse` (build + `node --test`).
- [ ] **Step 4: commit** — `:sparkles: calcule la réactivité aux convocations (Functions)`.

### Task 4: usage et rattrapage du clicker au calcul de nuit (Functions)

**Files:**
- Create: `functions/src/locker/lockerUsage.ts`, `functions/src/locker/lockerUsage.test.ts`, `functions/src/locker/youthTeamCategory.ts` (+ test) — port fidèle de `lib/utils/youth_team_category.dart` (`isUnder15TeamCategory`, `memberHasUnder15Team({teams, sport})`, mêmes catégories par sport ; commentaire de parité)
- Modify: `functions/src/locker/lockerTypes.ts` (`LockerPlayerStats.usage?: { seconds: number; opens: number }`, `trophies.mostTime?: RankEntry[]`, `trophies.mostOpens?: RankEntry[]`, `usageOptedCount: number`), `functions/src/locker/lockerScheduler.ts` (lit `users/{accountUid}.usageStatsOptIn` des joueurs de l'équipe ayant un compte, en lots, et leurs `usageDays` des 30 derniers jours en parallèle ; exclut les comptes d'une équipe U15 du club ; supprime les `usageDays` de plus de 60 jours des comptes lus ; recopie les records de saison `lockerClicker/{memberId}` dans `lockerStats/{teamId}/clicker/records` des équipes où le membre joue et retire les absents)

**Interfaces:**
- Produces: `computeUsage(days: Record<string, { seconds: number; opens: number }[]>, eligibleIds: string[]): { perPlayer; mostTime: RankEntry[]; mostOpens: RankEntry[]; optedCount: number }` — `eligibleIds` = membres ayant opté et hors U15 ; seuil 1 jour mesuré ; tout le monde classé (pas de seuil 3) ; `optedCount < 2` → listes vides.
- Produces (records) : `buildClickerRecords(records: Record<string, { best: number; at: Date; seasonKey: string }>, playerIds: string[], seasonKey: string, people): { entries: Record<string, { best; at; name; photoUrl }> }`.

- [ ] **Step 1: tests** — `seuls les comptes éligibles`, `moins de 2 ayant opté : listes vides` (vigilance 3), `joueur U15 exclu même s'il a opté` (vigilance 4), `U15 : catégories identiques à la version Dart` (table de cas copiée du test Dart), `records : saison différente ignorée, joueur arrivé après son record recopié, joueur parti retiré`.
- [ ] **Step 2: implémenter** (le scheduler reste mince ; requêtes bornées, `Promise.all` par lots).
- [ ] **Step 3: run ciblé** — `lockerUsage`, `youthTeamCategory`, build OK.
- [ ] **Step 4: commit** — `:sparkles: calcule l'usage de l'app en opt-in et rattrape les records du clicker`.

### Task 5: callables du clicker et de l'opt-in (Functions)

**Files:**
- Create: `functions/src/locker/lockerClicker.ts` (handlers + logique pure), `functions/src/locker/lockerClicker.test.ts`, `functions/src/locker/lockerUsageOptOut.ts`
- Modify: `functions/src/index.ts` (exports prod + Dev), `functions/src/deleteAccount.ts` (purge `users/{uid}/usageDays`)

**Interfaces:**
- Produces: callables `startLockerClicker` / `Dev` `{ clubId } → { gameId }` ; `submitLockerClicker` / `Dev` `{ clubId, gameId, taps, durationMs } → { accepted: boolean; best: number; rank: number | null }` ; `setUsageStatsOptIn` / `Dev` `{ enabled: boolean } → {}` (écrit `usageStatsOptIn` ; `false` → supprime tous les `usageDays`).
- Pure : `parisIsoWeekKey(now: Date): string` (« 2026-W51 », lundi 0 h Paris), `seasonKeyOf(seasonEndDate: Date | null): string`, `validateClickerScore({ taps, durationMs }): boolean`, `nextRecord(current, score, seasonKey)`.
- Documents : `clubs/{clubId}/lockerClicker/{memberId}` `{ lastWeek, gameId, gameSubmitted, best, bestAt, seasonKey, plays }` ; `clubs/{clubId}/lockerStats/{teamId}/clicker/records` `{ seasonKey, entries: { <memberId>: { best, at, name, photoUrl } } }`.
- Règles métier : appelant = joueur (`teams.playerIds`, sparrings compris) d'au moins une équipe du club, via sa fiche `members/{uid}` ; start refusé si `lastWeek` = semaine courante ; submit refusé si `gameId` différent ou déjà soumis ; score invalide → `accepted: false`, semaine consommée ; record mis à jour seulement s'il progresse (ou nouvelle saison), en transaction, dans chaque équipe où il joue ; rang = rang dans la première équipe jouée (ordre des équipes du club).

- [ ] **Step 1: tests** — `semaine ISO Paris : dimanche 23 h 59 et lundi 0 h 01`, `seasonKey`, `score 201 refusé, 200 accepté`, `durée 9 499 refusée`, `record seulement s'il progresse`, `nouvelle saison repart de zéro`, `partie déjà jouée cette semaine refusée`, `gameId déjà soumis refusé` (vigilance 5).
- [ ] **Step 2: implémenter** (handlers minces, logique pure testée) ; exports ; purge à la suppression de compte.
- [ ] **Step 3: run ciblé** — `lockerClicker.test`, build OK, `permissionUsage.test`, `memberKeyUsage.test`.
- [ ] **Step 4: commit** — `:sparkles: callables du clicker et de l'opt-in d'usage (prod et dev)`.

### Task 6: modèles et services (app)

**Files:**
- Modify: `lib/models/locker_stats.dart` (réactivité, usage, `quickest`, `slowest`, `mostTime`, `mostOpens`, `usageOptedCount`), `lib/config/project_config.dart` (`usageDaysSubcollection`, `lockerClickerSubcollection`, `lockerClickerDocId = 'records'`), `lib/constants/firestore_fields.dart`, `lib/providers/service_providers.dart`
- Create: `lib/models/locker_clicker.dart` (`LockerClickerRecords`, `LockerClickerState { String? lastWeek; int best; bool gameSubmitted }`), `lib/services/locker/locker_clicker_service.dart` (`watchRecords({clubId, teamId})`, `watchMyState({clubId, memberId})`, `start(clubId)`, `submit(...)`), `lib/services/usage/usage_tracking_service.dart` (cycle de vie, ouverture ≥ 30 s, plafond 2 h, `FieldValue.increment` sur `usageDays/{yyyymmdd}` jour Paris, inactif sans opt-in), `lib/services/usage/usage_opt_in_service.dart` (`watchOptIn(uid)`, `setOptIn(bool)` via la callable)
- Test: `test/models/locker_stats_test.dart` (étendu), `test/models/locker_clicker_test.dart`, `test/services/usage_tracking_service_test.dart` (logique de session pure : horloge injectée)

- [ ] **Step 1: tests** — `fromMap` tolérants (champs absents → null / listes vides) ; session : `retour après 20 s : pas d'ouverture`, `retour après 31 s : ouverture`, `session de 3 h comptée 2 h`, `jour Paris à minuit`, `sans opt-in : aucune écriture`.
- [ ] **Step 2: implémenter** ; le service d'usage démarre depuis le bootstrap de l'app (là où `AnalyticsService` s'initialise) et suit le compte connecté.
- [ ] **Step 3: run ciblé** — tests ci-dessus + `test/sources_encoding_test.dart`, `test/member_key_usage_test.dart`.
- [ ] **Step 4: commit** — `:sparkles: lit la réactivité, l'usage et le clicker, mesure l'usage après opt-in (app)`.

### Task 7: vue du vestiaire et textes (app)

**Files:**
- Modify: `lib/features/club/utils/locker_view.dart` (clés `quickest`, `slowest`, `mostTime`, `mostOpens`, `goldenFinger` ; ordre équipe : absences, slowest, starts, bench, quickest, convocations, streak, mostTime, mostOpens, goldenFinger ; `LockerTrophy.joinRace` (bool) quand `usageOptedCount < 2` ; trophées d'usage masqués pour un compte U15 sauf en lecture ; carte perso : « Tu réponds en moyenne 2 j 4 h avant »), `lib/copy/app_copy_club_locker.dart` (titres « L'éclair », « Le retardataire », « Le plus accro », « Le plus fidèle », « Le doigt d'or » ; sous-titres ; `leadValue(Duration)` → « 2 j 4 h » / « 5 h 20 » / « 12 min » ; `unansweredValue(int)` ; `timeValue(int seconds)` → « 14 h 20 » ; `opensValue(int)` ; textes d'opt-in, de U15 « Réservé aux 15 ans et plus », du jeu, « Prochaine partie lundi », « Score non retenu »), `lib/copy/app_copy_settings.dart` (bandeau analytics à la première personne, verbatim des Global Constraints), `lib/features/club/providers/club_locker_providers.dart` (`lockerClickerRecordsProvider`, opt-in et U15 injectés dans la vue)
- Test: `test/features/club/locker_view_test.dart` (étendu)

- [ ] **Step 1: tests** — `piquant coupé : éclair à 3 lignes, pas de retardataire`, `moins de 2 ayant opté : trophées d'usage en joinRace` (vigilance 3), `doigt d'or présent même sans record`, `leadValue : 2 j 4 h / 5 h 20 / 12 min`, `ordre des trophées`.
- [ ] **Step 2: implémenter.**
- [ ] **Step 3: run ciblé** — `locker_view_test`, `sources_encoding_test`.
- [ ] **Step 4: commit** — `:sparkles: nouveaux trophées du vestiaire et leurs textes`.

### Task 8: opt-in d'usage (UI)

**Files:**
- Create: `lib/features/club/widgets/locker_usage_opt_in_sheet.dart` (feuille montrée une fois, deux boutons de même poids ; refus mémorisé localement — `SharedPreferences` ou le service de préférences existant — pour ne jamais redemander), `lib/widgets/lists/usage_stats_opt_in_list_tile.dart` (interrupteur des réglages) + test
- Modify: `lib/features/settings/screens/privacy_settings_screen.dart` (interrupteur « Apparaître dans les stats d'usage », masqué/désactivé avec explication pour un compte U15), `lib/features/club/widgets/club_locker_section.dart` (tap sur un trophée d'usage : feuille si jamais proposée et non U15, sinon classement)
- Test: `test/widgets/lists/usage_stats_opt_in_list_tile_test.dart`, `test/features/club/locker_usage_opt_in_sheet_test.dart`

- [ ] **Step 1: tests** — `feuille : deux boutons, accepter appelle setOptIn(true)`, `refus : ne se rouvre pas au tap suivant`, `U15 : pas de feuille, message réservé` (vigilance 4), tuile : état, bascule, libellé sémantique.
- [ ] **Step 2: implémenter.**
- [ ] **Step 3: run ciblé** — ces tests + `selection_usage_test`, `haptics_usage_test`, `theme_palette_usage_test`.
- [ ] **Step 4: commit** — `:sparkles: opt-in honnête des stats d'usage`.

### Task 9: tuiles des nouveaux trophées (UI)

**Files:**
- Modify: `lib/features/club/utils/locker_trophy_display.dart` (icônes et tons des 5 trophées), `lib/config/viro_icons.dart` (éclair, sablier, téléphone, porte, main — réutiliser l'existant), `lib/widgets/lists/locker_trophy_list_tile.dart` (état « Rejoins la course »), `lib/features/club/widgets/locker_ranking_sheet.dart` (valeurs formatées des nouveaux trophées), `lib/features/club/widgets/locker_player_card.dart` (ligne d'avance moyenne)
- Test: `test/widgets/lists/locker_trophy_list_tile_test.dart` (étendu)

- [ ] **Step 1: tests** — `joinRace : pas de gagnant, libellé Rejoins la course`, `valeur d'avance affichée`.
- [ ] **Step 2: implémenter.**
- [ ] **Step 3: run ciblé** — ce test + `badge_usage_test`, `theme_palette_usage_test`.
- [ ] **Step 4: commit** — `:lipstick: tuiles de l'éclair, du retardataire et des stats d'usage`.

### Task 10: le jeu « Le doigt d'or » (UI)

**Files:**
- Create: `lib/features/club/widgets/locker_clicker_sheet.dart` (états : prêt / déjà joué « Prochaine partie lundi » / non joueur (classement seul) / compte à rebours 3-2-1 / 10 s de taps / fin : score, record, rang, « Score non retenu » ; classement complet accessible), `lib/features/club/providers/locker_clicker_providers.dart` (contrôleur de partie : `start` au lancement, chrono, comptage, `submit` à la fin ; app tuée = semaine consommée côté serveur), `lib/widgets/lists/locker_clicker_record_list_tile.dart` + test
- Modify: `lib/features/club/widgets/club_locker_section.dart` (tap sur « Le doigt d'or » → la feuille du jeu ; vue enfant → classement seul)
- Test: `test/features/club/locker_clicker_controller_test.dart` (horloge et service factices), `test/widgets/lists/locker_clicker_record_list_tile_test.dart`

- [ ] **Step 1: tests** — `taps comptés pendant 10 s seulement`, `start appelé avant le compte à rebours, submit à la fin avec durationMs`, `déjà joué cette semaine : pas de bouton jouer` (vigilance 5), `réponse accepted false : Score non retenu`, tuile de record.
- [ ] **Step 2: implémenter** (`ViroPressable` sur la cible, `ViroHaptics.selection` par tap, cible ≥ 44, `ViroMotion`, palette ; aucun `Navigator.push`).
- [ ] **Step 3: run ciblé** — ces tests + `haptics_usage_test`, `theme_palette_usage_test`, `sources_encoding_test`.
- [ ] **Step 4: commit** — `:sparkles: le doigt d'or, clicker caché du vestiaire`.

### Task 11: analytics, CHANGELOG, documentation

**Files:**
- Modify: `lib/features/club/services/club_analytics.dart` (`locker_usage_optin` `{accepted}`, `locker_clicker_played` `{score, personal_best}` — jamais de nom ni d'id de membre), `docs/analytics_events.csv`, `docs/ANALYTICS.md` si les événements y sont listés, `CHANGELOG.md` `[Unreleased]` (Ajouté : réactivité, stats d'usage en opt-in, le doigt d'or ; Modifié : bandeau analytics), politique de confidentialité si elle est versionnée dans le repo (mention du suivi d'usage opt-in) — vérifier par recherche
- Test: test existant de `club_analytics` s'il y en a un (étendu)

- [ ] **Step 1: brancher les événements** aux points d'acceptation / refus de l'opt-in et de fin de partie.
- [ ] **Step 2: run ciblé** — test analytics touché.
- [ ] **Step 3: commit** — `:memo: analytics et changelog des nouveaux trophées`.

### Task 12: vérification finale

- [ ] `cd functions; npm test` → PASS.
- [ ] Tests de règles — PowerShell : `$env:JAVA_HOME = "C:\Program Files\Eclipse Adoptium\jdk-21.0.13.9-hotspot"; $env:Path = "$env:JAVA_HOME\bin;$env:Path"; cd rules-tests; npm test` → PASS (anciens compris).
- [ ] Portail : `cd portal; npm test` et `npm run lint` → PASS (écriture RSVP modifiée).
- [ ] `fvm flutter analyze --no-fatal-infos` et `fvm flutter test` → PASS.
- [ ] Noter ce qui n'a pas pu être vérifié à la main (déploiement dev nécessaire : calcul de nuit, callables, mesure d'usage sur un vrai appareil).
