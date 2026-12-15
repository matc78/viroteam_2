# Vue club : vitrine, matchs à domicile et vestiaire — plan d'implémentation

> **Pour les agents d'exécution :** sous-skill requise : superpowers:subagent-driven-development (recommandé) ou superpowers:executing-plans, tâche par tâche. Les étapes sont des cases à cocher (`- [ ]`).

**But :** remplacer la fiche club de l'app par une page « vie du club » : en-tête centré, carrousel des matchs à domicile, vestiaire de stats ludiques calculées chaque nuit côté serveur, et un menu en surimpression (bouton en bas à droite) qui regroupe toutes les portes selon les droits.

**Architecture :** une Function planifiée (`computeLockerStats` / `computeLockerStatsDev`) calcule des documents `clubs/{clubId}/lockerStats/{teamId}` (lisible par l'équipe), `…/{teamId}/staff/lineups` (coachs + admin) et `…/_club` (gestionnaires). L'app lit un document par périmètre via des providers Riverpod ; le carrousel réutilise `watchClubEventsInRange` / `watchGuardianEventsInRange` filtrés côté client ; le menu est un overlay construit à partir de `ClubAccess`.

**Stack :** Flutter (Riverpod, go_router), Cloud Functions v2 TypeScript (`node --test`), règles Firestore (`@firebase/rules-unit-testing`).

**Spec :** `docs/superpowers/specs/2026-12-15-vue-club-vitrine-vestiaire-design.md` (à lire avant toute tâche). Maquette : https://claude.ai/artifact/SfTSiwTWvJzqEbxz5YxRGG (la carte perso de la maquette montre Titulaire/Banc : la spec l'emporte, la carte ne les montre pas).

## Contraintes globales

- Tout en français (code, commentaires, copy, commits). Commits `:<gitmoji>: <description>` ; **ne committer que si l'utilisateur l'a autorisé pour cette exécution** (sinon laisser les changements en place à chaque étape « Commit »). Travailler sur une branche, jamais directement sur `main`.
- Flutter via FVM : `fvm flutter …`.
- **Tests avec parcimonie (consigne utilisateur, prime sur les étapes ci-dessous)** : on écrit les tests de chaque tâche mais on ne les lance **pas** pour les voir échouer ; les étapes « échec » sont sautées. Par tâche, au plus **un** run ciblé sur les seuls fichiers de test de la tâche une fois le code écrit (Functions : `node --test lib/locker/<fichier>.test.js` après `npm run build`, pas le `npm test` complet). Pas de `fvm flutter test` complet ni de `fvm flutter analyze` du repo entier en cours de route : `fvm flutter analyze <fichiers modifiés>` suffit. Les suites complètes (Flutter, Functions, rules-tests) tournent **une seule fois**, à la tâche 12. Les tests de règles (émulateur, le plus lent) ne tournent qu'à la tâche 12.
- Firestore côté app : `appFirestore` uniquement ; noms de collections dans `ProjectConfig`, champs dans `lib/constants/firestore_fields.dart`.
- Functions : `db` de `functions/src/db.ts`, planification via `onSchedule` + `runWithDatabase(databaseId, …)` comme `functions/src/federation/federationScheduler.ts`, région `europe-west1`, fuseau `Europe/Paris`, export des **deux** variantes depuis `functions/src/index.ts`.
- UI : `ViroScaffold`/`ViroAppBar` (avec `fallbackRoute`), `ViroIcon` + `ViroIcons` (jamais `Icons.*`), `ViroCountBadge` (jamais `Badge`), `ViroRoleBadge`, `ViroEmptyState`, `ViroPressable`, couleurs via `context.viroPalette` / `ViroColors.rank*` / `sport*` / `TeamCategoryTone`, durées via `ViroMotion`, aucun `Color(0x…)` ni nombre magique dans `lib/features`. Pas de `ViroHaptics` sur la navigation ni sur l'ouverture du menu.
- Tout texte via `AppCopy` (nouveau `part 'app_copy_club_locker.dart'` exposé en `AppCopy.clubLocker`), voix « pote de vestiaire », tutoiement.
- 500 lignes max par fichier `.dart` / `.ts`. Une tuile de liste = un fichier `lib/widgets/lists/<nom>_list_tile.dart` + un test widget dans `test/widgets/lists/`.
- Droits : aucune comparaison de rôle (garde-fous `test/permission_usage_test.dart`, `functions/src/permissionUsage.test.ts`) ; clé membre = id de fiche (garde-fous `memberKeyUsage`).
- Valeurs de la spec : fenêtre **30 jours** avant le calcul ; événement compté s'il a **commencé** avant le calcul (sans heure : journée finie), non annulé, ni `allTeams`, avec au moins un convoqué ; seuil de classement **3 convocations** ; calcul **chaque nuit à 4 h** ; carrousel de maintenant à **J+7** ; `lockerSpicyTrophies` absent = **coupé**.

## Points de vigilance (Review Focus)

1. **Équipe sans données** (aucun événement dans la fenêtre, ou personne au-dessus du seuil) : un document vide est écrit et l'app affiche un état vide, jamais un chargement infini ni un podium cassé. Tests : tâche 1 (`computeTeamLocker` sans événement) et tâche 7 (`buildLockerView` sur document vide).
2. **Petit effectif** (une ou deux personnes classées) : le podium montre seulement les marches occupées. Test : tâche 7.
3. **Adversaire au nom approchant** (« LYON BC 2 » contre « Lyon BC ») : jamais un mauvais rang ; pas de correspondance exacte après normalisation, pas de rang. Test : tâche 6.
4. **Joueur parti de l'équipe pendant la fenêtre** : il n'apparaît dans aucun classement (la population est `playerIds` au moment du calcul). Test : tâche 1.
5. **Un compte avec seulement le droit admin** (ni joueur ni coach) : une seule puce « Club », pas de sélecteur, pas de carte perso. Un compte sans équipe ni droit : état vide du vestiaire. Test : tâche 5.

---

### Tâche 1 : calcul des stats d'une équipe (Functions, pur)

**Fichiers :**
- Créer : `functions/src/locker/lockerTypes.ts`, `functions/src/locker/lockerTeamStats.ts`
- Test : `functions/src/locker/lockerTeamStats.test.ts` (déjà couvert par le motif `lib/*/*.test.js` du script `test`)

**Interfaces :**
- Produit (`lockerTypes.ts`) :
  ```ts
  export type RsvpAnswer = "yes" | "maybe" | "no" | "none";
  export interface LockerEvent {
    id: string; type: string; teamIds: string[]; teamMemberIds: string[];
    start: Date; canceled: boolean; allTeams: boolean;
    rsvp: Record<string, RsvpAnswer>;
    score: { us: number; them: number; forfeitByUs: boolean; forfeitByThem: boolean } | null;
  }
  export interface LockerPerson { name: string; photoUrl: string | null }
  export interface LockerTeamInput {
    teamId: string; playerIds: string[]; coachIds: string[]; sparringIds: string[];
    spicy: boolean; people: Record<string, LockerPerson>;
  }
  export interface RankEntry { memberId: string; value: number; rank: number | null }
  export interface LockerPlayerStats { convoked: number; yes: number; absences?: number; streak: number; bestStreak: number }
  export interface TeamLockerDoc {
    teamId: string; windowStart: Date; windowEnd: Date;
    players: Record<string, LockerPerson & LockerPlayerStats>;
    trophies: { presence: RankEntry[]; convocations: RankEntry[]; streak: RankEntry[]; absences?: RankEntry[] };
  }
  export interface TeamLockerStaffDoc { teamId: string; starts: RankEntry[]; bench: RankEntry[] }
  export const LOCKER_WINDOW_DAYS = 30;
  export const LOCKER_MIN_CONVOCATIONS = 3;
  ```
- Produit (`lockerTeamStats.ts`) :
  - `rankEntries(values: Array<{ memberId: string; value: number; eligible: boolean }>, people: Record<string, LockerPerson>): RankEntry[]` — tri valeur décroissante puis nom (`localeCompare` `fr`) ; ex aequo = même rang (rang « compétition » 1, 1, 3) ; non éligibles en fin de liste avec `rank: null`.
  - `pickOfficialLineup(proposals: Array<{ updatedAt: Date | null; memberIds: string[] }>): string[] | null` — la proposition au `updatedAt` le plus récent (les `null` en dernier) ; `null` si aucune.
  - `computeTeamLocker(team: LockerTeamInput, events: LockerEvent[], lineups: Record<string, string[]>, now: Date): { publicDoc: TeamLockerDoc; staffDoc: TeamLockerStaffDoc }`

- [ ] **Étape 1 : écrire les tests qui échouent** (`lockerTeamStats.test.ts`, `node:test` + `assert/strict`, jeu d'exemple construit dans le fichier) :
  - `présence : yes / convoqué arrondi, rang null sous 3 convocations` — 4 convocations, 3 « yes » → `value 75`, rang 1 ; un joueur à 2 convocations → `rank: null`, en fin de liste.
  - `ex aequo : même rang puis ordre alphabétique` — deux joueurs à 90 → rangs `[1, 1, 3]`, « Hugo » avant « Léo ».
  - `fenêtre : événement d'il y a 31 jours, annulé, allTeams ou futur ignorés`.
  - `absences = convocations sans yes (no + maybe + none), absentes du document si spicy false` — `publicDoc.trophies.absences === undefined` et aucun `players[id].absences`.
  - `séries : streak = série de yes en cours (fin chronologique), bestStreak = plus longue`.
  - `coachs exclus, joueur hors playerIds exclu` (point de vigilance 4).
  - `titulaire et banc : seulement matchs avec compo ; banc = convoqué + yes + hors compo ; sparrings exclus du banc et des convocations`.
  - `pickOfficialLineup prend la plus récente, null sans proposition`.
  - `équipe sans événement : trophées vides, players présents à zéro` (point de vigilance 1).
- [ ] **Étape 2 : lancer et voir échouer** — `cd functions; npm test` → échec « Cannot find module './lockerTeamStats' ».
- [ ] **Étape 3 : implémenter `lockerTypes.ts` et `lockerTeamStats.ts`** — fenêtre `[now - 30 j, now)` sur `start` ; événements de l'équipe = `teamIds` contient `teamId`.
- [ ] **Étape 4 : relancer** — `npm test` → PASS.
- [ ] **Étape 5 : commit** — `:sparkles: calcule les stats de vestiaire d'une équipe (Functions)`.

### Tâche 2 : stats « Club » (Functions, pur)

**Fichiers :** Créer `functions/src/locker/lockerClubStats.ts` · Test `functions/src/locker/lockerClubStats.test.ts`

**Interfaces :**
- Consomme : `LockerEvent`, `RankEntry`, `TeamLockerDoc`, `rankEntries` (tâche 1).
- Produit :
  ```ts
  export interface ClubLockerTeam { teamId: string; name: string; rosterSize: number; publicDoc: TeamLockerDoc }
  export interface ClubLockerDoc {
    windowStart: Date; windowEnd: Date;
    teams: Record<string, { name: string }>;
    people: Record<string, LockerPerson & { teamName: string }>;
    trophies: { teamPresence: RankEntry[]; teamAbsence: RankEntry[]; teamWinStreak: RankEntry[]; tribe: RankEntry[]; pillar: RankEntry[] };
  }
  export function computeClubLocker(teams: ClubLockerTeam[], events: LockerEvent[], now: Date): ClubLockerDoc;
  ```
  Dans les `RankEntry` d'équipe, `memberId` porte l'id d'équipe. `teamPresence` = somme des yes / somme des convocations des joueurs de l'équipe (arrondi %) ; `teamAbsence` = 100 − présence ; `teamWinStreak` = victoires consécutives en cours sur les matchs scorés de l'équipe, du plus récent au plus ancien (victoire = `us > them` ou `forfeitByThem` ; nul ou défaite arrête) ; `tribe` = `rosterSize` ; `pillar` = meilleure présence individuelle toutes équipes, seuil 3 convocations, un membre dans plusieurs équipes compté une fois (cumul des convocations).

- [ ] **Étape 1 : tests** — `présence moyenne pondérée par convocations`, `série de victoires s'arrête au premier nul`, `forfait adverse compte comme victoire`, `pilier : membre de deux équipes cumulé une fois`, `équipe sans événement : présence absente du classement (rang null)`.
- [ ] **Étape 2 : `npm test`** → échec attendu.
- [ ] **Étape 3 : implémenter `computeClubLocker`.**
- [ ] **Étape 4 : `npm test`** → PASS.
- [ ] **Étape 5 : commit** — `:sparkles: calcule les trophées du club (Functions)`.

### Tâche 3 : lecture Firestore, écriture et planification (Functions)

**Fichiers :**
- Créer : `functions/src/locker/lockerParse.ts` (+ `lockerParse.test.ts`), `functions/src/locker/lockerScheduler.ts`
- Modifier : `functions/src/index.ts` (export `computeLockerStats, computeLockerStatsDev`)

**Interfaces :**
- Consomme : tâches 1 et 2 ; `parisDateParts` de `functions/src/notifications/deepLinks.ts` si utile pour l'heure de Paris.
- Produit (`lockerParse.ts`, pur, testé) :
  - `parseLockerEvent(id: string, data: FirebaseFirestore.DocumentData): LockerEvent | null` — `start` = `date` (Timestamp, jour à Paris) + `startTime` « HH:mm » heure de Paris ; sans `startTime`, fin de journée à Paris ; `rsvp` lu dans `rsvp`, à défaut dans `attendance` avec la même règle que `ClubEvent._rsvpFromLegacyAttendance` (`present`/`yes` → yes, `maybe`, `absent`/`no` → no, entrée avec `markedBy`/`markedAt` → none) ; `score` depuis `score.us/them/forfeit` comme `FederationMatchScore.fromMap` ; `null` si `date` absent.
  - `lineupMemberIds(data: FirebaseFirestore.DocumentData): string[]` — valeurs de `slots` (clés 1..15) + `liberoId`.
- Produit (`lockerScheduler.ts`) : `computeLockerStatsForClub(clubId: string, now: Date): Promise<void>` et `computeAllLockerStats(now: Date): Promise<void>` ; exports `computeLockerStats` (`"v2-prod"`) et `computeLockerStatsDev` (`"v2-dev"`), `schedule: "0 4 * * *"`, `timeZone: "Europe/Paris"`, `timeoutSeconds: 540`.
  - Par club : 1 requête `events` où `date >= now - 31 j` ; `teams` (dont `lockerSpicyTrophies`, absent ou non booléen = `false`, → `LockerTeamInput.spicy`) ; fiches des joueurs (`members` en lots `in` de 30, pour `name` = prénom + nom, sinon `displayName`, et `photoUrl`) ; pour chaque match commencé de la fenêtre, `matchLineups/{teamId}/coachProposals` de chaque équipe du match.
  - Écrit (batch) `lockerStats/{teamId}` (+ `computedAt` serveur), `lockerStats/{teamId}/staff/lineups`, `lockerStats/_club`. Noms de collections en constantes en tête de fichier (`LOCKER_STATS = "lockerStats"`, `LOCKER_STAFF = "staff"`, `LOCKER_STAFF_LINEUPS = "lineups"`, `LOCKER_CLUB_DOC = "_club"`), mêmes valeurs que `ProjectConfig` (tâche 5).
  - Une erreur sur un club est journalisée et n'arrête pas les autres (comme `syncAllFederationTeams`).

- [ ] **Étape 1 : tests `lockerParse.test.ts`** — `startTime 20:30 le 20/12 → 19:30Z`, `sans startTime → fin de journée Paris`, `attendance v1 marquée par un coach ignorée`, `rsvp prioritaire sur attendance`, `slots + libéro → ids, clés hors 1..15 ignorées`.
- [ ] **Étape 2 : `npm test`** → échec.
- [ ] **Étape 3 : implémenter `lockerParse.ts` puis `lockerScheduler.ts` et les exports `index.ts`.**
- [ ] **Étape 4 : `npm test`** → PASS ; `npm run build` sans erreur.
- [ ] **Étape 5 : commit** — `:sparkles: planifie le calcul nocturne des stats de vestiaire (prod et dev)`.

### Tâche 4 : règles Firestore et tests de règles

**Fichiers :**
- Modifier : `firestore.rules` (fonction `seesWholeClub(clubId)` près de `can()` ; bloc `match /lockerStats/{docId}` dans `match /clubs/{clubId}`)
- Créer : `rules-tests/locker_stats.test.mjs` (environnement autonome sur le modèle de `rules-tests/member_rekey.test.mjs`, données posées avec `withSecurityRulesDisabled`)

**Interfaces :** règles exactes de la spec §9 ; `seesWholeClub` = `can(clubId, 'manageMembers') || can(clubId, 'manageTeams') || can(clubId, 'manageEvents')` avec un commentaire de parité vers `lib/models/club_access.dart` et `portal/src/lib/auth/bureauPermissions.ts`. Aucun changement de règle pour `teams.lockerSpicyTrophies` (déjà couvert par `manageTeams` et `isCoachTeamUpdate`) : le vérifier par test.

- [ ] **Étape 1 : tests** — `un joueur lit lockerStats de son équipe, pas d'une autre`, `parent lit l'équipe de son enfant`, `coach lit son équipe et son staff/lineups, pas ceux d'une autre`, `joueur et parent ne lisent jamais staff/lineups`, `admin lit staff/lineups de toutes les équipes`, `membre simple refusé sur _club, gestionnaire équipes accepté`, `personne n'écrit lockerStats`, `coach de l'équipe et gestionnaire équipes modifient teams.lockerSpicyTrophies, joueur refusé`.
- [ ] **Étape 2 : écrire les règles.** (Pas de run ici : les tests de règles tournent à la tâche 12.)
- [ ] **Étape 5 : commit** — `:lock: règles de lecture des stats de vestiaire`.

### Tâche 5 : modèles, service et périmètres (app)

**Fichiers :**
- Modifier : `lib/config/project_config.dart` (`lockerStatsSubcollection = 'lockerStats'`, `lockerStaffSubcollection = 'staff'`, `lockerStaffLineupsDocId = 'lineups'`, `lockerClubDocId = '_club'`), `lib/constants/firestore_fields.dart` (`lockerSpicyTrophies`, `trophies`, `players`, `windowStart`, `windowEnd`, `rank`, `value`, `starts`, `bench`, `streak`, `bestStreak`, `convoked`, `absences`, `teamPresence`, `teamAbsence`, `teamWinStreak`, `tribe`, `pillar`, `people`, `teamName` — seulement ceux qui n'existent pas), `lib/models/club_team.dart` (champ `lockerSpicyTrophies`, défaut `false`), `lib/providers/service_providers.dart`
- Créer : `lib/models/locker_stats.dart`, `lib/services/locker/locker_stats_service.dart`, `lib/features/club/providers/club_locker_providers.dart`, `lib/features/club/utils/locker_scopes.dart`
- Tests : `test/models/locker_stats_test.dart`, `test/features/club/locker_scopes_test.dart`

**Interfaces :**
- Produit (`locker_stats.dart`) : `LockerRankEntry {memberId, value, int? rank}`, `LockerPerson {name, photoUrl}`, `TeamLockerStats` (miroir de `TeamLockerDoc` + `computedAt`), `TeamLockerStaffStats`, `ClubLockerStats`, chacun avec `static X? fromMap(Map<String, dynamic>? data)` tolérant (champs absents → listes vides).
- Produit (`locker_stats_service.dart`) : `LockerStatsService` avec `Stream<TeamLockerStats?> watchTeam({required String clubId, required String teamId})`, `Stream<TeamLockerStaffStats?> watchTeamStaff({…})`, `Stream<ClubLockerStats?> watchClub({required String clubId})`, `Future<void> setSpicyTrophies({required String clubId, required String teamId, required bool enabled})` ; provider `lockerStatsServiceProvider`.
- Produit (`locker_scopes.dart`) :
  ```dart
  enum LockerScopeKind { playedTeam, coachedTeam, club }
  class LockerScope { final String id; final LockerScopeKind kind; final String? teamId; final String teamName; final bool showsCard; final bool showsLineupTrophies; }
  List<LockerScope> buildLockerScopes({required List<ClubTeam> teams, required String? memberId, required ClubAccess access, required bool childView});
  ```
  Règles : équipes jouées = `team.playerIds` contient `memberId` (`showsCard: true`) ; équipe jouée **et** coachée → une seule puce `coachedTeam` avec `showsCard: true` ; équipes coachées (`access.coachesTeam`) ; `club` si `access.seesWholeClub` ; `showsLineupTrophies = !childView && (access.isAdmin || access.coachesTeam(teamId))` (club : `access.isAdmin`) ; `childView` → seulement les équipes jouées de l'enfant, sans coach ni club. Ordre : jouées, coachées, club ; dans chaque groupe, ordre des équipes de `clubTeamsProvider`.
- Produit (`club_locker_providers.dart`) : `lockerScopesProvider` (`Provider.autoDispose.family<List<LockerScope>, String>` sur clubId, cible = `selectedClubAudienceProvider` pour la vue enfant), `selectedLockerScopeIdProvider` (`NotifierProvider.autoDispose.family<…, String?, String>`, défaut = première puce), `teamLockerStatsProvider`, `teamLockerStaffStatsProvider`, `clubLockerStatsProvider` (`StreamProvider.autoDispose.family`, clé `({String clubId, String teamId})` ou `String`).

- [ ] **Étape 1 : tests** — `fromMap null → null ; champs manquants → listes vides ; absences absentes → null` ; scopes : `joueur pur : une puce équipe, showsCard`, `joueur-coach même équipe : une seule puce coachedTeam avec carte`, `admin seul : une puce club, pas de carte` (vigilance 5), `gestionnaire membres sans admin : club sans trophées compo`, `aucune équipe ni droit : liste vide`, `vue enfant : équipes de l'enfant seulement, jamais showsLineupTrophies`.
- [ ] **Étape 2 : `fvm flutter test test/models/locker_stats_test.dart test/features/club/locker_scopes_test.dart`** → échec.
- [ ] **Étape 3 : implémenter.**
- [ ] **Étape 4 : relancer** → PASS ; `fvm flutter analyze --no-fatal-infos` propre.
- [ ] **Étape 5 : commit** — `:sparkles: lit les stats de vestiaire et calcule les périmètres (app)`.

### Tâche 6 : matchs à domicile (données app)

**Fichiers :** Créer `lib/features/club/providers/club_home_matches_providers.dart`, `lib/features/club/utils/opponent_rank.dart` · Tests `test/features/club/opponent_rank_test.dart`, `test/features/club/club_home_matches_test.dart`

**Interfaces :**
- Consomme : `EventService.watchClubEventsInRange` / `watchGuardianEventsInRange`, `clubTeamsProvider`, `teamStandingsProvider((clubId:, teamId:))`, `selectedClubAudienceProvider`, `MatchVenues.home`.
- Produit :
  - `String normalizeTeamName(String raw)` — minuscules, sans accents, espaces et ponctuation réduits à un espace, trim.
  - `PoolStandingRow? opponentRow(PoolStandings standings, String? opponentName)` — une seule ligne dont le nom normalisé est **égal** ; zéro ou plusieurs → `null`.
  - `class ClubHomeMatch { final ClubEvent event; final ClubTeam team; final int? clubRank; final int? clubPreviousRank; final int? opponentRank; }`
  - `List<ClubHomeMatch> buildClubHomeMatches({required List<ClubEvent> events, required Map<String, ClubTeam> teams, required Map<String, PoolStandings?> standingsByTeam, required DateTime now})` — garde `type == match`, `matchVenue == home`, non annulés, début ≥ now et < now + 7 j ; tri par début ; rang du club via `standings.rowFor(team.federation.teamKey)`.
  - `clubHomeMatchesProvider` (`Provider.autoDispose.family<AsyncValue<List<ClubHomeMatch>>, String>`) : membre → `watchClubEventsInRange` ; parent sans fiche → `watchGuardianEventsInRange` avec les équipes des enfants ; lit `teamStandingsProvider` pour les seules équipes présentes.

- [ ] **Étape 1 : tests** — `« Lyon B » ↔ « LYON  B » apparié`, `« Lyon BC 2 » ≠ « Lyon BC » → null` (vigilance 3), `deux lignes homonymes → null`, `extérieur, annulé, J+8 exclus`, `sans classement : rangs null`, `tri par heure de début`.
- [ ] **Étape 2 : lancer** → échec. **Étape 3 : implémenter.** **Étape 4 : relancer** → PASS.
- [ ] **Étape 5 : commit** — `:sparkles: prépare les matchs à domicile de la fiche club`.

### Tâche 7 : vue du vestiaire (logique app)

**Fichiers :** Créer `lib/features/club/utils/locker_view.dart`, `lib/copy/app_copy_club_locker.dart` (+ `part` et `static const clubLocker = AppCopyClubLocker();` dans `lib/copy/app_copy.dart`) · Test `test/features/club/locker_view_test.dart`

**Interfaces :**
- Consomme : modèles et `LockerScope` (tâche 5).
- Produit :
  ```dart
  enum LockerTrophyKey { presence, absences, convocations, streak, starts, bench, teamPresence, teamAbsence, teamWinStreak, tribe, pillar }
  class LockerRow { final String id; final String name; final String? photoUrl; final int value; final int? rank; final bool isMe; }
  class LockerTrophy { final LockerTrophyKey key; final List<LockerRow> rows; }
  class LockerCardData { final int presencePercent; final int convoked; final int streak; final int bestStreak; final int? rank; final int rankedCount; }
  class LockerView { final LockerTrophy? podium; final List<LockerTrophy> trophies; final LockerCardData? card; final DateTime? computedAt; bool get isEmpty; }
  LockerView buildLockerView({required LockerScope scope, TeamLockerStats? team, TeamLockerStaffStats? staff, ClubLockerStats? club, required String? meId});
  String lockerChallengeLine({required LockerTrophy presence, required String meId});
  ```
  Podium = `presence` (équipe) ou `teamPresence` (club). Ordre des trophées équipe : absences (si présent), starts, bench (si `scope.showsLineupTrophies` et liste non vide), convocations, streak ; club : teamWinStreak, teamAbsence, pillar, tribe. Un trophée sans ligne classée (`rank != null`) est omis. `AppCopy.clubLocker` porte : titres et sous-titres des 11 trophées (« Le métronome », « Le fantôme », « Le chouchou », « La machine », « L'indéboulonnable », « Le roi du banc », « L'équipe la plus assidue », « L'équipe fantôme », « L'équipe en feu », « La tribu », « Le pilier du club »), les unités (`presenceValue(int)` → « 96 % », `absencesValue`, `convocationsValue`, `streakValue`, `startsValue`, `benchValue`, `winsValue`, `playersValue`), les variantes de défi (premier, dernier, ex aequo, « X n'a que N points d'avance »), les libellés de section, de période et « Mis à jour … ».

- [ ] **Étape 1 : tests** — `document vide → isEmpty` (vigilance 1), `deux classés → podium à deux lignes` (vigilance 2), `joueur : pas de starts/bench même si staff fourni quand showsLineupTrophies false`, `coach : starts et bench présents`, `spicy coupé : pas de trophée absences`, `isMe sur ma ligne`, `défi : premier / dernier / ex aequo / écart de 4 points`, `carte absente si showsCard false`.
- [ ] **Étapes 2-4 : échec, implémentation, PASS.**
- [ ] **Étape 5 : commit** — `:sparkles: assemble la vue du vestiaire et ses textes`.

### Tâche 8 : widgets d'en-tête, carrousel et vestiaire (UI)

**Fichiers :**
- Créer : `lib/features/club/widgets/club_showcase_header.dart`, `lib/features/club/widgets/club_home_matches_carousel.dart`, `lib/features/club/widgets/club_home_match_card.dart`, `lib/features/club/widgets/club_locker_section.dart`, `lib/features/club/widgets/locker_scope_selector.dart`, `lib/features/club/widgets/locker_player_card.dart`, `lib/features/club/widgets/locker_podium.dart`, `lib/features/club/widgets/locker_ranking_sheet.dart`, `lib/widgets/lists/locker_trophy_list_tile.dart`, `lib/widgets/lists/locker_ranking_list_tile.dart`
- Modifier : `lib/config/viro_icons.dart` (fantôme, maillot, banc/chaise, avion en papier, éclair, flamme, trophée, couronne, groupe — Phosphor ; réutiliser celles qui existent)
- Tests : `test/widgets/lists/locker_trophy_list_tile_test.dart`, `test/widgets/lists/locker_ranking_list_tile_test.dart`, `test/features/club/club_home_match_card_test.dart`, `test/features/club/locker_podium_test.dart`

**Interfaces :**
- Consomme : `ClubHomeMatch` (tâche 6), `LockerView`, `LockerTrophy`, `LockerRow`, `LockerCardData`, `AppCopy.clubLocker` (tâche 7), `LockerScope` + providers (tâche 5).
- Produit : `ClubShowcaseHeader({required Club club, required List<ClubShowcaseRolePill> pills})` avec `ClubShowcaseRolePill {ViroRole role; String? teamName}` (pastilles centrées, `Wrap(alignment: WrapAlignment.center)`) ; `ClubHomeMatchesCarousel({required String clubId})` (`PageView` avec `viewportFraction`, indicateur de points, masqué si liste vide, tap → `PlanningEventDetailSheet.show`) ; `ClubLockerSection({required String clubId})` (sélecteur masqué si une seule puce ; `ViroEmptyState` si aucune puce ou vue vide) ; `LockerRankingSheet.show(context, {required LockerTrophy trophy, required String scopeLabel})`.
- Rendu fidèle à la maquette (hors Titulaire/Banc sur la carte) ; marches du podium en `ViroColors.rankGold/Silver/Bronze` ; ligne « moi » teintée accent ; fonds des cartes du carrousel via `TeamCategoryTone` de la catégorie.

- [ ] **Étape 1 : tests widget** — tuile trophée : titre, sous-titre, « Hugo · 12 matchs », `semanticLabel` unique, tap appelle `onTap` ; tuile classement : rang, nom, valeur, style « moi » ; carte de match : heure, « vs », adversaire, rangs absents quand null ; podium : 2 marches pour 2 lignes.
- [ ] **Étapes 2-4 : échec, implémentation, PASS** ; `test/badge_usage_test.dart`, `test/theme_palette_usage_test.dart`, `test/selection_usage_test.dart` restent verts.
- [ ] **Étape 5 : commit** — `:lipstick: en-tête centré, carrousel à domicile et vestiaire de la fiche club`.

### Tâche 9 : menu en surimpression

**Fichiers :** Créer `lib/features/club/utils/club_menu_sections.dart`, `lib/features/club/widgets/club_menu_overlay.dart`, `lib/widgets/lists/club_menu_entry_list_tile.dart` · Tests `test/features/club/club_menu_sections_test.dart`, `test/widgets/lists/club_menu_entry_list_tile_test.dart`, `test/features/club/club_menu_overlay_test.dart`

**Interfaces :**
- Consomme : `ClubAccess`, conditions actuelles de `buildMemberShortcuts` (`club_shortcuts_grid.dart`), `ClubManagementList` (`club_management_list.dart`) et du bouton Apparence (`ClubPermission.manageClubSettings`) — **les reprendre à l'identique**.
- Produit :
  ```dart
  enum ClubMenuAction { planning, myTeams, announcements, myFee, myParents, members, activity, attendance, fees, locations, equipment, appearance, settings }
  class ClubMenuEntry { final ClubMenuAction action; final int badgeCount; }
  class ClubMenuSection { final String title; final List<ClubMenuEntry> entries; }
  List<ClubMenuSection> buildClubMenuSections({required ClubAccess access, required ClubMember? member, required bool hasActiveSeason, required bool guardianOnly, required ClubMenuBadges badges});
  class ClubMenuBadges { final int pendingMembers; final int planningNotices; final bool feeDue; }
  ```
  Sections : « Moi » (planning, myTeams, announcements, myFee si saison active, myParents si fiche sans badge d'encadrement) ; « Coach » (entrées que la relation coach ouvre : attendance, members si `canOpenMembers` via coach) ; « Club » (le reste selon `ClubAccess`). Une entrée n'apparaît qu'une fois (la section la plus haute gagne). `guardianOnly` → « Moi » = planning, announcements, myFee (de l'enfant) ; pas de Coach ni Club.
- `ClubMenuOverlay` : bouton `ViroFloatingActionButton` en bas à droite (`semanticLabel` « Ouvrir le menu du club » / « Fermer… », icône + qui pivote via `ViroMotion`), voile `BackdropFilter` + panneau en verre (`palette.surfaceCard` semi-opaque) ancré en bas à droite, défilant si trop haut ; fermeture : voile, bouton, retour système (`PopScope`). `onSelect(ClubMenuAction)` remonté à l'écran.

- [ ] **Étape 1 : tests** — `joueur pur : Moi seulement`, `coach sans droit : Moi + Coach`, `admin : Club complet avec badge membres 3`, `parent sans fiche : Moi réduit`, `aucune entrée dupliquée` ; overlay : `tap sur le bouton ouvre, tap sur le voile ferme, retour ferme`, `entrée tapée → onSelect(action)`.
- [ ] **Étapes 2-4 : échec, implémentation, PASS.**
- [ ] **Étape 5 : commit** — `:sparkles: menu du club en surimpression selon les droits`.

### Tâche 10 : nouvelle fiche club, relogements et nettoyage

**Fichiers :**
- Modifier : `lib/features/club/screens/club_detail_screen.dart` (nouveaux slivers + `ClubMenuOverlay` en `Stack`), `lib/features/planning/screens/club_planning_screen.dart` (avis fédération en tête, reprise de l'accusé / restauration de `ClubDetailScreen`), `lib/features/club/services/club_analytics.dart` (zone `menu`, événements `locker_scope_changed`, `locker_trophy_opened` avec clé du trophée, `home_match_tapped`, `club_menu_opened`), `docs/analytics_events.csv`, `CHANGELOG.md` (`[Unreleased]`)
- Créer : `lib/features/club/widgets/my_parents_sheet.dart` (feuille qui contient `MyParentSection`)
- Supprimer (avec leurs tests s'ils n'ont plus d'usage, vérifier par recherche) : `club_detail_member_slivers.dart`, `club_detail_family_slivers.dart`, `club_family_header.dart`, `club_detail_next_event_todo_slivers.dart`, `club_shortcuts_grid.dart`, `club_management_list.dart`, `club_hero_header.dart`, et les providers devenus orphelins (`clubShortcutsSummaryProvider`… seulement s'ils ne servent plus).

**Interfaces :** consomme tâches 6, 8, 9 ; `ClubAudienceSwitcher` reste sous l'en-tête ; `onSelect` du menu → `context.push(AppRoutes.…)` des routes existantes + `trackActionTapped(zone: ClubAnalytics.zoneMenu)` ; badges : `pendingTeamMembersProvider`, `pendingPlanningNoticesProvider`, résumé de cotisation existant.

- [ ] **Étape 1 : test widget `test/features/club/club_detail_screen_test.dart`** (adapter l'existant s'il y en a un) — l'écran affiche l'en-tête, le vestiaire et le bouton menu, et **n'affiche plus** « prochain événement » ni la liste de gestion ; l'écran Planning affiche un avis fédération en attente.
- [ ] **Étape 2 : lancer** → échec.
- [ ] **Étape 3 : recâbler l'écran, reloger avis et parents, supprimer le code mort, ajouter analytics et CHANGELOG.**
- [ ] **Étape 4 : `fvm flutter analyze --no-fatal-infos` et `fvm flutter test`** → tout vert (garde-fous compris).
- [ ] **Étape 5 : commit** — `:recycle: recompose la fiche club autour de la vitrine et du vestiaire`.

### Tâche 11 : interrupteur « trophée piquant » dans l'équipe

**Fichiers :** Modifier `lib/features/teams/widgets/manage_team_card.dart` (ou la section de réglages de l'équipe qu'elle ouvre), `lib/services/team_service.dart` si `setSpicyTrophies` n'y est pas déjà via `LockerStatsService` · Créer `lib/widgets/lists/team_locker_spicy_list_tile.dart` · Test `test/widgets/lists/team_locker_spicy_list_tile_test.dart`

**Interfaces :** consomme `LockerStatsService.setSpicyTrophies` (tâche 5) ; visible si `access.can(ClubPermission.manageTeams) || access.coachesTeam(team.id)` ; `Switch` (réglage on/off, autorisé par la convention) ; textes `AppCopy.clubLocker.spicyToggleTitle` / `spicyToggleSubtitle` (« Le fantôme : le plus absent de l'équipe, nommé devant tout le monde »).

- [ ] **Étape 1 : test** — état off par défaut, bascule appelle `onChanged(true)`, `semanticLabel` présent.
- [ ] **Étapes 2-4 : échec, implémentation, PASS.**
- [ ] **Étape 5 : commit** — `:sparkles: le coach active le trophée du fantôme pour son équipe`.

### Tâche 12 : vérification finale

- [ ] `cd functions; npm test` → PASS.
- [ ] Tests de règles — PowerShell : `$env:JAVA_HOME = "C:\Program Files\Eclipse Adoptium\jdk-21.0.13.9-hotspot"; $env:Path = "$env:JAVA_HOME\bin;$env:Path"; cd rules-tests; npm test` → PASS (anciens compris).
- [ ] `fvm flutter analyze --no-fatal-infos` et `fvm flutter test` → PASS.
- [ ] Lancer l'app en debug (`fvm flutter run`) sur la base `v2-dev` après avoir déclenché `computeLockerStatsDev` une fois (console Cloud Scheduler ou appel manuel), et vérifier : joueur, coach, admin, parent avec enfant, clair et sombre. Noter ce qui n'a pas pu être vérifié.
