# Compo de match sur le portail — plan d'implémentation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal :** porter la compo de match de l'app (proposition par coach, onglets,
bibliothèque, terrains et formations de 5 sports) sur le portail Next.js, sur
les mêmes données Firestore.

**Architecture :** logique pure portée du Dart en TypeScript sous
`portal/src/lib/lineup/` (testée avec vitest, tests calqués sur ceux de
l'app), accès Firestore client dans `portal/src/lib/firebase/lineupService.ts`,
état de l'écran dans un reducer pur + hook, page dédiée `/lineup` montée par
`DashboardModulePanels`, ouverte par un bouton « Compos » du détail d'un match.

**Tech stack :** Next.js App Router, React, TypeScript, Firebase JS SDK
(Firestore), CSS modules, vitest.

**Spec :** `docs/superpowers/specs/2026-12-11-compo-match-portail-design.md`
(et la spec produit `docs/specs/viroteam_v2_match_lineup_spec.md`). L'app
Flutter est la **source de vérité** du comportement : chaque tâche nomme les
fichiers Dart à porter.

## Global Constraints

- Tout en français (code, commentaires, copy, commits) ; `/** */` en tête de
  chaque fonction / composant exporté.
- Données identiques à l'app : `slots` (map `"1".."N"` → memberId, N ≤ 15),
  `liberoId`, `formation` (`null` au volley ou formation par défaut),
  `sourceLineupId`, `sourceLineupName`, `updatedBy`, `updatedAt`
  (serverTimestamp) ; bibliothèque : `name`, `nameKey`, `createdBy`,
  `createdAt` en plus. Proposition écrite par `setDoc` **sans merge**.
- Chemins : `clubs/{clubId}/events/{eventId}/matchLineups/{teamId}/coachProposals/{coachUid}`
  et `clubs/{clubId}/teams/{teamId}/lineups/{lineupId}` ; noms de
  collections dans `src/lib/firebase/constants.ts` (pas de littéral ailleurs).
- Aucune modification de `firestore.rules`, des Functions, de l'app Flutter.
- Coachs uniquement : admin non coach refusé ; pas d'entrée de sidebar ; pas
  de feature flag.
- Clé membre = id de fiche ; jamais `accountUid ?? memberId`
  (`memberKeyUsage.test.ts`), aucune comparaison de rôle
  (`permissionUsage.test.ts`).
- UI : primitives `src/components/ui/`, `PageHeader`, tokens `globals.css`
  seulement (nouvelles variables `--lineup-*` clair + sombre), pas de hex
  dans les CSS de composant, `StatusBadge` / `CountBadge` (garde-fou
  `badgeUsage.test.ts`), dialogs via `useDialogA11y`, pas de
  `window.confirm`, aucune nouvelle dépendance npm.
- Banc toujours visible à droite du terrain sur grand écran ; sous 768 px,
  banc sous le terrain ; pas de tiroir FUT.
- Commits : `:<gitmoji>: description en français`, **seulement si
  l'utilisateur a autorisé les commits pour cette exécution** ; sinon laisser
  les changements non commités et passer à l'étape suivante.

## Review Focus

1. Compo soumise depuis l'app (formation non par défaut, libéro, cases au-delà
   de 11) relue sur le portail, puis re-soumise sans perte → test aller-retour
   `parse → serialize` dans la tâche 1.
2. Joueur placé qui n'est plus convoqué ou qui a répondu « non » entre deux
   ouvertures : il reste sur le terrain grisé (absent) ou est écarté au
   chargement d'une compo enregistrée (non convoqué) → tests tâches 3 et 5.
3. Proposition d'un collègue qui arrive en temps réel pendant que j'édite :
   mon brouillon ne doit pas être écrasé → test du reducer tâche 5
   (`proposalsChanged` ne touche pas `slots` si `dirty`).
4. Changement de formation foot à 11 → à 8 avec des joueurs en cases 9..11 :
   ils retournent au banc et un message le dit → test tâche 3.
5. Lien profond `/lineup?event=…&team=…` ouvert par un admin non coach, un
   coach d'une autre équipe, sur un entraînement ou un match multi-équipes :
   état « accès refusé », aucune lecture des propositions → test tâche 4
   (`canOpenMatchLineup`).

---

### Task 1 : types et (dé)sérialisation

**Files :**
- Create : `portal/src/lib/lineup/lineupTypes.ts`
- Modify : `portal/src/lib/firebase/constants.ts` (collections `lineups`,
  `matchLineups`, `coachProposals` ; champs `slots`, `liberoId`,
  `formation`, `nameKey`, `sourceLineupId`, `sourceLineupName` si absents)
- Test : `portal/src/lib/lineup/lineupTypes.test.ts`

Porter de `lib/models/match_lineup.dart`.

**Interfaces — Produces :**
- `LINEUP_MAX_SLOT_KEY = 15`
- `type LineupSlots = { zones: Record<number, string>; liberoId: string | null; formationId: string | null }`
- `EMPTY_LINEUP_SLOTS: LineupSlots`
- `lineupMemberIds(slots): Set<string>`, `isLineupEmpty(slots): boolean`,
  `lineupSlotsEqual(a, b): boolean`
- `parseLineupSlots(data: Record<string, unknown>): LineupSlots`
- `lineupSlotsToFirestore(slots): { slots: Record<string, string>; liberoId: string | null; formation: string | null }`
- `type SavedLineup = { id: string; name: string; nameKey: string; slots: LineupSlots; updatedAt: Date | null }`
- `type MatchLineup = { coachUid: string; slots: LineupSlots; sourceLineupId: string | null; sourceLineupName: string | null; submittedAt: Date | null }`
- `parseSavedLineup(id, data)`, `parseMatchLineup(coachUid, data)` (dates :
  `Timestamp` → `Date`, sinon `null`)

- [ ] **Step 1 : écrire les tests** (portés de `test/models/match_lineup_test.dart`) :
  `parseLineupSlots` ignore les clés hors 1..15, non numériques et les
  valeurs non-string / vides ; `liberoId: ""` → `null` ;
  `lineupSlotsToFirestore` produit des clés `"1"`… ; aller-retour
  `parseLineupSlots(lineupSlotsToFirestore(s))` égal à `s` pour
  `{ zones: {1:"a", 9:"b", 15:"c"}, liberoId: "l", formationId: "foot11_442" }`.
- [ ] **Step 2 :** `cd portal && npx vitest run src/lib/lineup/lineupTypes.test.ts` → FAIL (module absent).
- [ ] **Step 3 :** implémenter `lineupTypes.ts` et les constantes.
- [ ] **Step 4 :** relancer → PASS.
- [ ] **Step 5 :** commit `:sparkles: ajoute le modèle de compo de match au portail`.

### Task 2 : formations et parité avec l'app

**Files :**
- Create : `portal/src/lib/lineup/lineupFormations.ts`
- Test : `portal/src/lib/lineup/lineupFormations.test.ts`

Porter **intégralement** `lib/services/lineup/lineup_formations.dart`
(ids, `slot`, `role`, `x`, `y`, `number` identiques) et les abréviations /
noms complets des postes de `lib/copy/app_copy_lineup.dart`.

**Interfaces — Produces :**
- `type LineupSport = "volleyball" | "football" | "rugby" | "handball" | "basketball"`
- `type LineupPositionRole` (union des 41 rôles de l'enum Dart, même
  orthographe camelCase)
- `type LineupPosition = { slot: number; role: LineupPositionRole; x: number; y: number; number: number | null }`
- `type LineupFormation = { id: string; sport: LineupSport; positions: LineupPosition[] }`
- `lineupSportFor(clubSport: string | null | undefined): LineupSport | null`
  (normalisation comme `sportEmoji` : minuscules, sans accents ni tirets)
- `lineupStandardStarters(sport): number` (6, 11, 15, 7, 5)
- `lineupFormationsFor(sport): LineupFormation[]` (vide au volley ; la
  première est la formation par défaut)
- `resolveLineupFormation(sport, formationId): LineupFormation | null`
- `formationSlotCount(f): number`, `positionOf(f, slot): LineupPosition | null`
- `positionShortLabel(role): string`, `positionFullLabel(role): string`
- `formationLabel(formation): string` (libellé de la pastille, comme l'app)

- [ ] **Step 1 : tests.** (a) Portage de `test/services/lineup/lineup_formations_test.dart`.
  (b) **Parité** : lire `../lib/services/lineup/lineup_formations.dart`
  (`readFileSync`, chemin relatif au test comme `permissions.test.ts`),
  extraire par regex les ids de formation (`_foot('…'`, `id: '…'`) dans
  l'ordre, et vérifier qu'ils égalent `lineupFormationsFor(s).map(f => f.id)`
  concaténés pour les 4 sports ; vérifier aussi que chaque valeur de l'enum
  `LineupPositionRole` Dart a un `positionShortLabel` non vide.
- [ ] **Step 2 :** `npx vitest run src/lib/lineup/lineupFormations.test.ts` → FAIL.
- [ ] **Step 3 :** implémenter.
- [ ] **Step 4 :** → PASS.
- [ ] **Step 5 :** commit `:sparkles: porte les formations de compo (foot, rugby, hand, basket) sur le portail`.

### Task 3 : logique de placement

**Files :**
- Create : `portal/src/lib/lineup/lineupLogic.ts`
- Test : `portal/src/lib/lineup/lineupLogic.test.ts`

Porter `lib/services/lineup/lineup_logic.dart` fonction par fonction.

**Interfaces — Consumes :** tâche 1 (`LineupSlots`, `SavedLineup`),
`ClubEventView` (`teamMemberIds`, `excludedMemberIds`, `rsvpByMemberId`) de
`src/lib/firebase/eventService.ts`.
**Produces :**
- `type LineupPlayerStatus = "present" | "maybe" | "unanswered" | "absent" | "notConvoked"`
- `type LineupSpot = { kind: "zone"; zone: number } | { kind: "libero" } | { kind: "bench" }`
- `type LineupEvent = Pick<ClubEventView, "teamMemberIds" | "excludedMemberIds" | "rsvpByMemberId">`
- `lineupPlayerStatus(event: LineupEvent, memberId): LineupPlayerStatus`
  (RSVP `yes`/`maybe`/`no`, absent du map → `unanswered` ; lire la même
  source que le portail utilise ailleurs pour le RSVP)
- `lineupBenchIds(event, placed): string[]` (tri par statut puis comme l'app)
- `lineupSpotOf(slots, memberId): LineupSpot | null`
- `placePlayer(slots, memberId, to: LineupSpot): LineupSlots`
- `loadSavedLineup(saved, event): { slots: LineupSlots; emptied: number }`
- `lineupWarnings(slots, event): { unavailable: number; unconfirmed: number }`
- `lineupNameKey(name): string`
- `isVolleyballSport(sport): boolean`
- `benchDisplayNameParts(...)`, `formatBenchDisplayName(...)` (mêmes
  paramètres que le Dart ; la mesure de texte peut être remplacée par un
  nombre max de caractères — appel de l'implémenteur, tester le résultat)
- `applyLineupFormation(slots, { formationId, slotCount }): { slots: LineupSlots; benched: number }`

- [ ] **Step 1 :** porter tous les cas de `test/services/lineup/lineup_logic_test.dart`,
  plus : `applyLineupFormation` foot11 → `foot8_331` avec joueurs en 9, 10,
  11 → `benched === 3`, cases 1..8 conservées ; `loadSavedLineup` d'une
  compo dont un joueur n'est plus dans `teamMemberIds` et le libéro exclu →
  `emptied === 2`.
- [ ] **Step 2 :** → FAIL. **Step 3 :** implémenter. **Step 4 :** → PASS.
- [ ] **Step 5 :** commit `:sparkles: porte la logique de placement de la compo sur le portail`.

### Task 4 : accès et service Firestore

**Files :**
- Create : `portal/src/lib/lineup/lineupAccess.ts`, `portal/src/lib/firebase/lineupService.ts`
- Test : `portal/src/lib/lineup/lineupAccess.test.ts`

**Interfaces — Produces :**
- `canOpenMatchLineup(event: Pick<ClubEventView, "type" | "teamIds" | "allTeams">, coachTeamIds: ReadonlySet<string>, clubSport: string | null | undefined): boolean`
  — vrai si `type === "match"`, `!allTeams`, `teamIds.length === 1`,
  `coachTeamIds.has(teamIds[0])`, `lineupSportFor(clubSport) !== null`.
- `matchLineupHref(eventId, teamId): string` → `/lineup?event=…&team=…`
  (`encodeURIComponent`).
- `watchSavedLineups({ clubId, teamId }, onNext, onError): Unsubscribe`
  (tri `updatedAt` desc)
- `findSavedLineupByNameKey({ clubId, teamId, nameKey }): Promise<SavedLineup | null>`
- `saveNamedLineup({ clubId, teamId, uid, name, slots }): Promise<"created" | "updated">`
  — mêmes champs que `saveNamed` Dart (update si `nameKey` existe :
  `name`, slots, `updatedBy`, `updatedAt` ; sinon `addDoc` avec `nameKey`,
  `createdBy`, `createdAt` en plus)
- `deleteSavedLineup({ clubId, teamId, lineupId }): Promise<void>`
- `watchMatchLineupProposals({ clubId, eventId, teamId }, onNext, onError): Unsubscribe`
- `submitMatchLineupProposal({ clubId, eventId, teamId, uid, slots, sourceLineupId, sourceLineupName }): Promise<void>` (`setDoc` sans merge)

Utiliser l'instance Firestore du portail (même import que
`trainingService.ts`).

- [ ] **Step 1 :** tests `canOpenMatchLineup` : coach d'un match d'une équipe
  de foot → true ; entraînement → false ; `allTeams` → false ; deux équipes
  → false ; non coach (admin) → false ; sport `tennis` → false ; sport
  `"Volley-ball"` normalisé → true selon `lineupSportFor`. Test
  `matchLineupHref("e 1","t")` → `/lineup?event=e%201&team=t`.
- [ ] **Step 2 :** → FAIL. **Step 3 :** implémenter les deux fichiers.
  **Step 4 :** → PASS + `npx tsc --noEmit -p .`.
- [ ] **Step 5 :** commit `:sparkles: ajoute le service des compos de match au portail`.

### Task 5 : état de l'écran (reducer pur)

**Files :**
- Create : `portal/src/lib/lineup/matchLineupState.ts`
- Test : `portal/src/lib/lineup/matchLineupState.test.ts`

Porter `MatchLineupState`, `MatchLineupController` (`showCoach`, `clear`,
`swapWithStarter`, `tapPlayer`, `benchSelected`, `tapSpot`, `drop`, partir
de la compo d'un collègue, chargement d'une compo enregistrée, changement de
formation, fin de soumission), `buildMatchLineupCoachTabs` et
`buildSavedLineupTileData` de
`lib/features/lineup/providers/match_lineup_providers.dart`.

**Interfaces — Produces :**
- `type MatchLineupState = { slots; selectedId: string | null; sourceLineupId; sourceLineupName; dirty: boolean; submitting: boolean; viewedCoachUid: string | null; submittedSlots: LineupSlots | null }`
- `type MatchLineupAction` (union discriminée par `type`) couvrant les
  méthodes ci-dessus + `proposalsChanged` (mes données soumises arrivent) ;
  messages éventuels (cases vidées, joueurs renvoyés au banc) renvoyés dans
  `state.notice: { kind: "emptied" | "benched"; count: number } | null`.
- `matchLineupReducer(state, action, ctx: { event: LineupEvent; myUid: string; formationSlotCount: number | null }): MatchLineupState`
- `initialMatchLineupState(myProposal: MatchLineup | null): MatchLineupState`
- `type MatchLineupCoachTab = { coachUid; label; isMe; proposal: MatchLineup | null }`
- `buildMatchLineupCoachTabs({ coaches: { uid: string; firstName: string }[]; myUid; proposals }): MatchLineupCoachTab[]` (« Toi » en premier même hors `coachIds`, collègues triés par prénom, coachs sans compte exclus en amont, onglets seulement si ≥ 2 coachs)
- `type SavedLineupTileData = { lineup: SavedLineup; warnings: { unavailable; unconfirmed }; formation: LineupFormation | null }`
- `buildSavedLineupTileData(lineup, event, sport): SavedLineupTileData`

- [ ] **Step 1 :** porter les cas pertinents de
  `test/features/lineup/match_lineup_controller_test.dart` et
  `lineup_coach_tabs_test.dart` (ignorer ce qui est purement widget), plus :
  `proposalsChanged` avec `dirty === true` ne modifie pas `slots` ; partir
  de la compo d'un collègue → `dirty === true`, `viewedCoachUid === null`,
  joueurs non convoqués écartés et `notice.kind === "emptied"`.
- [ ] **Step 2 :** → FAIL. **Step 3 :** implémenter. **Step 4 :** → PASS.
- [ ] **Step 5 :** commit `:sparkles: ajoute l'état de l'écran de compo au portail`.

### Task 6 : copy et terrains SVG

**Files :**
- Create : `portal/src/lib/copy/lineupCopy.ts` (tous les textes de
  `lib/copy/app_copy_lineup.dart` utiles au portail, mêmes formulations,
  tutoiement)
- Create : `portal/src/components/lineup/LineupPitchSvg.tsx` (+ `.module.css`)
  — dessin du terrain par sport (porter `lineup_pitch_painter.dart` et le
  demi-terrain volley de `lineup_court.dart` ; réutiliser les proportions de
  `WhiteboardSvg` pour le volley si identiques), prop `compact` pour le
  mini-terrain de la bibliothèque.
- Modify : `portal/src/app/globals.css` (variables `--lineup-pitch-*`,
  `--lineup-court-*`, `--lineup-line` en clair et sombre)
- Test : `portal/src/components/lineup/LineupPitchSvg.test.tsx`

**Interfaces — Produces :** `LineupPitchSvg({ sport, formation, compact?, children? })`
(viewBox normalisé, `children` = calque des cases en coordonnées 0..1
converties) ; `lineupCopy` objet de textes / fonctions.

- [ ] **Step 1 :** le portail n'a ni jsdom ni testing-library (ne pas en
  ajouter) : test de rendu via `renderToStaticMarkup` de `react-dom/server`
  (environnement node) — un `<svg>` par sport ; aucune couleur hexa dans le
  module CSS (lecture du fichier, regex `#[0-9a-f]{3,6}`).
- [ ] **Step 2 → 4 :** FAIL, implémenter, PASS.
- [ ] **Step 5 :** commit `:sparkles: dessine les terrains de compo sur le portail`.

### Task 7 : plateau de compo (terrain, banc, onglets, glisser-déposer)

**Files :**
- Create sous `portal/src/components/lineup/` : `LineupBoard.tsx`
  (terrain + cases + banc côte à côte), `LineupPlayerToken.tsx` (initiales,
  nom abrégé, poste abrégé, point de réponse, absent grisé),
  `LineupBench.tsx` (en-tête « Disponibles » + « Au banc »),
  `LineupCoachTabs.tsx` (marques d'état), `useLineupDrag.ts` (Pointer
  Events, case survolée, échange au dépôt) + modules CSS.
- Test : `portal/src/components/lineup/LineupBoard.test.tsx`

Porter le comportement de `lineup_court.dart`, `lineup_pitch.dart`,
`lineup_bench*.dart`, `lineup_player_chip.dart`, `lineup_coach_tabs.dart`
et la description au lecteur d'écran de `test/features/lineup/lineup_semantics_test.dart`.
Le plateau ne connaît que `state` + `dispatch` (tâche 5).

Sous 768 px : banc sous le terrain (CSS seulement), clic et glisser
conservés.

- [ ] **Step 1 : tests** (pas de jsdom : extraire en fonctions pures
  `lineupSlotLabel(...)`, `lineupBoardDescription(...)` dans
  `src/lib/lineup/lineupA11y.ts`, et rendre le plateau avec
  `renderToStaticMarkup`) : libellé accessible d'une case occupée et vide
  identiques à l'app (`lineup_semantics_test.dart`) ; en onglet collègue le
  balisage ne contient aucun `<button` de case (lecture seule) ; en mon
  onglet chaque case est un `<button type="button"`. Les interactions
  clic / glisser sont couvertes par le reducer (tâche 5) et la vérification
  navigateur (tâche 9).
- [ ] **Step 2 → 4 :** FAIL, implémenter, PASS.
- [ ] **Step 5 :** commit `:sparkles: ajoute le plateau de compo (terrain, banc, onglets) au portail`.

### Task 8 : dialogs (enregistrer, compos enregistrées, formation, effacer)

**Files :**
- Create sous `portal/src/components/lineup/` : `LineupSaveDialog.tsx`
  (nom 1..40, nom déjà pris → confirmation d'écraser),
  `SavedLineupsDialog.tsx` (mini-terrain `LineupPitchSvg compact` avec
  pastilles, alertes « X non dispo / Y non confirmés » en `StatusBadge`,
  charger, supprimer avec confirmation), `LineupFormationDialog.tsx`,
  `LineupClearDialog.tsx` (« Effacer, ne plus demander » → `localStorage`
  clé `viro.lineup.skipClearConfirm`).
- Test : `portal/src/components/lineup/lineupDialogs.test.tsx`

Porter `lineup_save_sheet.dart`, `lineup_saved_sheet.dart`,
`match_lineup_list_tile.dart`, `lineup_formation_sheet.dart`. Tous via
`useDialogA11y`.

- [ ] **Step 1 : tests** (fonctions pures dans `src/lib/lineup/lineupDialogs.ts`) :
  `isValidLineupName("")`, `("   ")`, 41 caractères → false, 40 → true ;
  `skipClearConfirm(storage)` / `setSkipClearConfirm(storage)` lisent et
  écrivent `viro.lineup.skipClearConfirm` sur un faux `Storage` ;
  `savedLineupWarningLabels({ unavailable: 0, unconfirmed: 0 })` → `[]`,
  `({1, 2})` → libellés de l'app.
- [ ] **Step 2 → 4 :** FAIL, implémenter, PASS.
- [ ] **Step 5 :** commit `:sparkles: ajoute les dialogs de la compo au portail`.

### Task 9 : page `/lineup`, accès et bouton « Compos »

**Files :**
- Create : `portal/src/app/(dashboard)/lineup/page.tsx` (metadata,
  `return null`), `portal/src/app/(dashboard)/lineup/LineupPageClient.tsx`
  (+ `page.module.css`), `portal/src/lib/lineup/useMatchLineup.ts` (hook :
  événement via `getClubEvent`, équipe + coachs (`coachIds` → fiches avec
  `accountUid`), abonnements `watchMatchLineupProposals` /
  `watchSavedLineups`, `useReducer(matchLineupReducer)`, soumission,
  enregistrement ; avertissement `beforeunload` si `dirty`).
- Modify : `portal/src/components/dashboard/DashboardModulePanels.tsx`
  (module `lineup`), `portal/src/lib/auth/bureauPermissions.ts` (`"/lineup"`
  dans `navHrefs` si `access.isTeamCoach` — n'apparaît pas dans la sidebar
  car absent de `NAV_ITEMS`), `portal/src/lib/auth/postAuthRedirect.ts`
  (`"/lineup"` dans `BUREAU_ROUTE_ROOTS`),
  `portal/src/components/dashboard/PlanningEventDetailPanel.tsx` (prop
  `lineupHref?: string | null`, bouton « Compos » au même endroit et style
  que « Préparer la séance »),
  `portal/src/app/(dashboard)/planning/PlanningPageClient.tsx` et
  `portal/src/components/dashboard/PersonalPlanningClient.tsx` (passer
  `lineupHref` si `canOpenMatchLineup(...)`).
- Test : compléter `PlanningEventDetailPanel.test.ts`,
  `bureauPermissions.test.ts`, `postAuthRedirect` (test existant s'il y en a).

Page : `PageHeader` (titre du match, date, retour flèche vers le planning
comme les vues équipe), onglets, plateau (tâche 7), barre d'actions
(Formation, Compos enregistrées, Enregistrer, gomme, Soumettre / Mettre à
jour), états chargement / erreur / accès refusé (`canOpenMatchLineup` faux
ou événement introuvable) / « Pas encore soumise ».

- [ ] **Step 1 : tests :** `isBureauRouteAllowed("/lineup", caps)` vrai pour
  un coach, faux pour un admin non coach ; le panneau de détail affiche
  « Compos » seulement si `lineupHref` est fourni.
- [ ] **Step 2 → 4 :** FAIL, implémenter, PASS.
- [ ] **Step 5 :** vérification navigateur (dev server du portail sur la base
  `v2-dev`, compte coach) : ouvrir un match, « Compos », placer au clic et au
  glisser, soumettre, recharger, vérifier la relecture ; capture d'écran.
- [ ] **Step 6 :** commit `:sparkles: ajoute la page Compo de match au portail (bouton Compos du détail d'un match)`.

### Task 10 : docs et vérification finale

**Files :**
- Modify : `portal/CHANGELOG.md` (`[Unreleased]` › Ajouté + rappel de
  l'ordre de déploiement : `firestore-v*` → app `v*` → `portal-v*`),
  `docs/specs/viroteam_v2_match_lineup_spec.md` (section « Portail »),
  `docs/superpowers/specs/2026-12-09-compo-match-volley-design.md` (le
  non-objectif « Portail web » est levé le 11/12).

- [ ] **Step 1 :** mettre à jour les trois documents.
- [ ] **Step 2 :** `cd portal && npm run lint` → 0 erreur.
- [ ] **Step 3 :** `npm test` → tout vert (garde-fous badge, permissions, clés
  membre compris).
- [ ] **Step 4 :** `npm run build` → succès.
- [ ] **Step 5 :** commit `:memo: documente la compo de match du portail`.
