# Mode d'emploi — plan de réalisation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal :** depuis le « ? » de l'accueil, une page « Mode d'emploi » native pour les admins et les coachs : 37 fiches illustrées, recherche, et « Y aller » selon les droits réels.

**Architecture :** catalogue statique en Dart (`lib/features/manual/`), textes dans `AppCopy.manual`, images WebP embarquées générées par un script depuis `docs/captures/`. Un seul provider filtre les fiches visibles pour un club ; les trois écrans (page, rubrique, fiche) ne lisent que lui. Les droits passent par `ClubAccess`.

**Tech Stack :** Flutter (Riverpod, go_router), Node + `sharp` (déjà dans `portal/node_modules`) pour les images, PostHog via `AnalyticsService`.

**Spec :** `docs/superpowers/specs/2026-12-22-mode-emploi-design.md`

## Global Constraints

- Tout en français ; commits `:<gitmoji>: description`. Ne committer pendant l'exécution que si l'utilisateur l'a demandé. Ne jamais pousser (dépôt public).
- Flutter via `fvm`, lancé depuis PowerShell (absent du PATH de Git Bash). Gate : `fvm flutter analyze --no-fatal-infos`.
- Fichiers source ≤ 500 lignes ; `///` sur chaque méthode publique ; aucun littéral FR dans un widget ; aucun `Color(0x…)` dans la feature.
- `context.viroPalette`, `ViroSpacing`, `ViroIcon` / `ViroIcons` ; go_router seulement ; cibles ≥ 44 ; écrans avec `fallbackRoute`.
- Aucune comparaison de rôle : `ClubAccess` via `clubAccessProvider(clubId)`.
- Voix « pote de vestiaire », tutoiement ; pas d'humour sur l'annulation, la suppression ni les cotisations.
- Images : WebP qualité 75, largeur 720 px, ≤ 5 Mo au total. Aucun e-mail personnel ni adresse `localhost` visible.
- Tests avec parcimonie : runs ciblés par tâche, suite complète une seule fois en Task 7.

## Review Focus

1. **Coach avec un droit club** (Responsable cotisations) : « Y aller » sur le suivi des cotisations, malgré la pastille Admin. → Task 2.
2. **Fiche masquée ou inconnue ouverte par son URL** (messagerie coupée, id périmé) : état vide avec retour au Mode d'emploi, pas d'écran rouge. → Task 6.
3. **« À la une » dont le choix du jour est masqué** (foot : pas de fédé ; compo indisponible) : on prend la suivante visible. → Task 3.
4. **Grands caractères et petit écran** : le diaporama défile, sans débordement, à 320×568 et texte ×2. → Task 6.
5. **Club pas encore chargé ou sans sport** : les fiches fédé et compo restent masquées, le reste s'affiche. → Task 3.

---

## Structure des fichiers

| Fichier | Rôle |
|---|---|
| `tool/manual_captures.json`, `tool/build_manual_captures.mjs` | correspondance fiche → capture (+ masques), génération WebP |
| `assets/images/manual/<idFiche>_<étape>.webp` | images générées, étapes numérotées dès 1 |
| `lib/models/manual_entry_copy.dart` | textes d'une fiche |
| `lib/copy/app_copy_manual.dart`, `app_copy_manual_entries_play.dart`, `app_copy_manual_entries_club.dart` | libellés de l'interface ; fiches Planning / Équipes / Compo / Vestiaire ; fiches Messages / Membres / Club |
| `lib/features/manual/models/manual_entry.dart` | fiche, rubrique, condition de visibilité, mise en évidence |
| `lib/features/manual/models/manual_requirement.dart` | droit réel demandé et cause du refus |
| `lib/features/manual/data/manual_catalog.dart` | les 37 fiches, « à la une », « les plus utiles » |
| `lib/features/manual/services/manual_search.dart`, `manual_analytics.dart` | recherche ; événements |
| `lib/features/manual/providers/manual_providers.dart` | fiches visibles, à la une, utiles |
| `lib/features/manual/screens/` | `manual_screen.dart`, `manual_category_screen.dart`, `manual_entry_screen.dart` |
| `lib/features/manual/widgets/` | `manual_featured_card.dart`, `manual_category_grid.dart`, `manual_useful_carousel.dart`, `manual_step_slideshow.dart`, `manual_capture_frame.dart`, `manual_access_notice.dart` |
| `lib/widgets/lists/manual_entry_list_tile.dart` | tuile de fiche |
| `lib/config/viro_manual.dart`, `lib/config/routes/route_group_manual.dart` | dimensions ; routes |

## Table des fiches

Référence des Tasks 1 et 2. Droit : `staff` = aucun de plus ; `P(x)` = droit club ; `F(flag, x)` = droit de coach ou droit club x ; `C` = coach d'équipe ; `C(x)` = coach d'équipe ou droit club x. « Y aller » : méthode de `AppRoutes`. Captures sans le `.png`, une par étape.

| id | Droit | Captures | Y aller |
|---|---|---|---|
| **planning** | | | |
| `create_event` | F(canCreateEvents, manageEvents) | planning_02_semaine, planning_12b_types, planning_08_creer_evenement | clubPlanningPath |
| `important_event` | idem | planning_09_plus_d_options, planning_10_important_et_recurrence | clubAddEventPath |
| `recurring_event` | idem | planning_09_plus_d_options, planning_11_recurrence_options | clubAddEventPath |
| `convocations` | C(manageEvents) | planning_05_fiche_evenement, planning_06_convoques, planning_13_match | clubPlanningPath |
| `notify_late` | C(manageEvents) | planning_15_fiche_entrainement_coach, planning_07_notifier | clubPlanningPath |
| `calendar_sync` | staff | planning_04_synchro_agenda | clubCalendarSyncPath |
| `planning_views` | staff | planning_01_jour, planning_02_semaine, planning_03_mois | clubPlanningPath |
| `cancel_event` | F(canCreateEvents, manageEvents) | planning_05_fiche_evenement (×2 : annuler, supprimer) | clubPlanningPath |
| **teams** | | | |
| `create_team` | P(manageTeams) | equipes_05_gestion | clubManageTeamsPath |
| `team_code` | F(canInvitePlayers, manageMembers) | equipes_06_gestion_carte, equipes_11_code_equipe | clubManageTeamsPath |
| `add_player` | F(canManageTeamRoster, manageTeams) | equipes_07_gestion_carte_suite, equipes_09_ajouter_joueur | clubManageTeamsPath |
| `sparring` | idem | equipes_07_gestion_carte_suite, equipes_08_passer_en_sparring, planning_13_match | clubManageTeamsPath |
| `federation_link` (fédé) | C(manageTeams) | equipes_06_gestion_carte, equipes_10_lien_fede | clubManageTeamsPath |
| `standings` (fédé) | staff | equipes_02_carte_depliee, equipes_03_classement | clubMyTeamsPath |
| **lineup** | | | |
| `match_lineup` (compo) | C | planning_16_fiche_match, compo_01, compo_02_remplie | clubPlanningPath |
| `saved_lineups` (compo) | C | compo_02_remplie, compo_03_compos_enregistrees, compo_04_compo_de_julie | clubPlanningPath |
| `prepare_session` | C | planning_15_fiche_entrainement_coach, entrainement_01_preparer, entrainement_02_ajouter_exercice, entrainement_05_preparation_avec_exercice | clubPlanningPath |
| `draw_drill` | C | entrainement_02_ajouter_exercice, entrainement_03_schema_tableau, entrainement_04_schema_dessine | clubPlanningPath |
| `session_library` | C | entrainement_01_preparer, entrainement_06_bibliotheque | clubPlanningPath |
| **locker** | | | |
| `trophies` | staff | club_01_page_club, vestiaire_05_suite | clubLockerPath |
| `spicy_trophies` | C(manageTeams) | vestiaire_03_trophees_piquants_coupes, vestiaire_02_trophees_piquants_info, vestiaire_01_trophees_piquants_actives | clubLockerPath |
| `trophy_ranking` | staff | vestiaire_05_suite, vestiaire_04_classement_trophee | clubLockerPath |
| **messages** | | | |
| `chats` (chat) | staff | chat_01_discussions, chat_04_nouvelle_discussion, chat_02_conversation | conversations |
| `create_channel` (chat) | P(manageChat) | chat_01_discussions, chat_03_creer_canal | conversations |
| `publish_announcement` | F(canPublishTeamAnnouncements, manageAnnouncements) | annonces_01, annonces_02_nouvelle, annonces_03_destinataires_equipes | clubAnnouncementsPath |
| **members** | | | |
| `import_members` | P(manageMembers) | membres_01_liste, membres_02_import_csv_vers_portail (masque URL) | clubMembersPath |
| `invite_unregistered` | P(manageMembers) | membres_01_liste | clubMembersPath |
| `member_permissions` | P(admin) | membres_03_plus_actions, membres_04_droits, membres_05_droits_suite, membres_06_droits_detail | clubMembersPath |
| `invite_parent` | P(manageMembers) | membres_03_plus_actions, membres_08_fiche_membre | clubMembersPath |
| `member_sheet` | P(manageMembers) | membres_07_filtre_joueurs, membres_08_fiche_membre | clubMembersPath |
| **club** | | | |
| `fees_tracking` | P(viewFees) | club_02_menu, club_05_suivi_cotisations | clubFeesPath |
| `fees_setup` | P(manageFees) | club_05c_cotisations_configuration, club_05d_cotisations_configuration_suite | clubFeesPath |
| `attendance` | staff | club_04_presences, club_04c_presences_detail_equipe | clubAttendancePath |
| `activity_log` | P(viewActivity) | club_03_dernieres_actions (masque les 4 e-mails) | clubActivityPath |
| `club_look` | P(manageClubSettings) | club_06_apparence, club_07_lieux | clubAppearancePath |
| `equipment` | P(manageEquipment) | club_08_equipements | clubEquipmentPath |
| `coach_rights` | P(manageClubSettings) | club_09_parametres, club_09b_parametres_suite | clubSettingsPath |

Titres : ceux de la spec. À la une (rotation) : `sparring`, `important_event`, `spicy_trophies`, `team_code`, `match_lineup`. Les plus utiles, dans l'ordre : `important_event`, `team_code`, `sparring`, `convocations`, `notify_late`, `prepare_session`.

---

### Task 1 : images du mode d'emploi

**Files :** Create `tool/manual_captures.json`, `tool/build_manual_captures.mjs`, `assets/images/manual/*.webp` ; Modify `pubspec.yaml` (ajouter `- assets/images/manual/`), `docs/captures/README.md`.

**Interfaces :** Produces `assets/images/manual/<id>_<n>.webp` ; JSON : `{ "<id>": [ { "source": "planning_05_fiche_evenement", "masks": [[x, y, w, h]] } ] }`, `masks` facultatif, en pixels de la capture source.

- [ ] **Step 1 :** écrire le JSON depuis la table. Relever les masques en ouvrant `club_03` (texte après « Par », 4 cartes) et `membres_02` (les deux lignes d'URL).
- [ ] **Step 2 :** écrire le script. `sharp` est chargé par `createRequire` depuis `portal/`. Pour chaque étape : aplats des masques, à la couleur du pixel situé juste à gauche du masque ; recadrage de 130 px en haut et 60 px en bas (sources 1080×2424) ; largeur 720 ; WebP qualité 75. Le script vide d'abord les `.webp` du dossier, échoue si une source manque ou si ses dimensions diffèrent, et affiche nombre et poids total.
- [ ] **Step 3 :** `node tool/build_manual_captures.mjs` → une image par capture de la table, total < 5 Mo.
- [ ] **Step 4 :** ouvrir `activity_log_1.webp` et `import_members_2.webp` : ni e-mail ni `localhost` lisible. Ouvrir une feuille modale et une page à bouton bas : rien d'utile coupé.
- [ ] **Step 5 :** ajouter la commande au README des captures. Commit `:camera_flash: mode d'emploi : images des fiches générées depuis les captures`

### Task 2 : modèle, droits, textes et catalogue

**Files :** Create `lib/models/manual_entry_copy.dart`, les 3 fichiers de copy, `manual_entry.dart`, `manual_requirement.dart`, `manual_catalog.dart` ; Modify `lib/copy/app_copy.dart` ; Test `test/features/manual/manual_requirement_test.dart`, `manual_catalog_test.dart`.

**Interfaces :** Produces
```dart
class ManualEntryCopy { const ManualEntryCopy({required String title, required String summary, required List<String> steps, List<String> keywords = const []}); }
enum ManualDenial { adminOnly, closedByClub, coachOnly }
class ManualRequirement {
  const ManualRequirement.staff();
  const ManualRequirement.permission(ClubPermission permission);
  const ManualRequirement.coachFlag(CoachFlag flag, {required ClubPermission or});
  const ManualRequirement.coach({ClubPermission? or});
  bool get isAdminOnly;                      // vrai pour .permission seulement
  ManualDenial? denialFor(ClubAccess access); // null = autorisé
}
enum ManualCategory { planning, teams, lineup, locker, messages, members, club } // + id, icon, tone (TeamCategoryTone distinct)
enum ManualVisibility { always, chat, federation, lineup }
class ManualHighlight { const ManualHighlight(double left, double top, double width, double height); } // fractions 0..1 de l'image recadrée
class ManualEntry { String id; ManualCategory category; ManualEntryCopy copy; ManualRequirement requirement; ManualVisibility visibility; String Function(String clubId) destination; Map<int, ManualHighlight> highlights; String imageAsset(int stepIndex); } // stepIndex dès 0 → <id>_<stepIndex+1>.webp
final List<ManualEntry> manualCatalog; const List<String> manualFeaturedIds; const List<String> manualUsefulIds;
```

- [ ] **Step 1 : tests des droits** (`denialFor`) :
  - coach avec `{viewFees}` sur `.permission(viewFees)` → `null` ; coach sans droit → `adminOnly` ;
  - coach, `canCreateEvents: false`, sur `.coachFlag(canCreateEvents, or: manageEvents)` → `closedByClub` ; même coach avec `{manageEvents}` → `null` ;
  - admin sans équipe sur `.coach()` → `coachOnly` ; sur `.coach(or: manageTeams)` → `null`.
- [ ] **Step 2 : tests du catalogue** : 37 ids uniques ; 1 à 4 étapes ; chaque `imageAsset` existe ; aucun `.webp` orphelin ; total du dossier ≤ 5 × 1024 × 1024 octets ; mises en évidence dans [0, 1] et sur une étape existante ; ids « à la une » et « utiles » connus ; chaque `destination('c1')`, sans sa query, correspond à un chemin de `clubRoutes()`, `planningRoutes()`, `teamsRoutes()` ou à `AppRoutes.conversations`.
- [ ] **Step 3 :** `fvm flutter test test/features/manual` → FAIL (types absents).
- [ ] **Step 4 :** implémenter les types et rédiger les fiches. Un texte par étape, ≤ 140 caractères, qui nomme le bouton exact visible sur la capture. L'étape 1 des fiches `lineup` dit d'ouvrir l'événement depuis le planning. `import_members` dit que l'import se fait sur le site. Mots-clés : synonymes courants (« convoquer », « relance », « CSV », « Excel », « remplaçant »). Poser une mise en évidence partout où l'étape demande de toucher un bouton.
- [ ] **Step 5 :** mêmes tests → PASS. Commit `:sparkles: mode d'emploi : catalogue des fiches et droits demandés`

### Task 3 : fiches visibles, à la une et recherche

**Files :** Create `manual_providers.dart`, `manual_search.dart` ; Test `test/features/manual/manual_providers_test.dart`, `manual_search_test.dart`.

**Interfaces :**
- Consumes : `manualCatalog`, `chatMessagingLiveProvider`, `clubProvider(clubId)`, `FederationProvider.forSport`, `lineupSportFor`, `FeatureFlags.matchLineupLive`, `searchKey` (`lib/utils/search_key.dart`).
- Produces :
```dart
List<ManualEntry> visibleManualEntries({required bool chatLive, required String? sport});
ManualEntry? pickFeaturedEntry(List<ManualEntry> visible, DateTime day);
List<ManualEntry> searchManualEntries(List<ManualEntry> entries, String query);
final manualEntriesProvider = Provider.family<List<ManualEntry>, String>;   // clubId
final manualFeaturedProvider = Provider.family<ManualEntry?, String>;
final manualUsefulProvider = Provider.family<List<ManualEntry>, String>;
```

- [ ] **Step 1 : tests de visibilité** : `chatLive: false` → ni `chats` ni `create_channel`, mais `publish_announcement` ; `sport: 'Football'` → ni `federation_link` ni `standings`, mais `match_lineup` ; `'Volley-ball'` → les deux fiches fédé ; `null` et `''` → ni fédé ni compo, `create_event` présent.
- [ ] **Step 2 : tests « à la une »** : même jour → même fiche ; lendemain → suivante de la liste ; choix du jour absent de `visible` → prochaine visible en bouclant ; aucune → `null`.
- [ ] **Step 3 : tests de recherche** : `'EVENEMENT'` trouve `important_event` ; `'excel'` trouve `import_members` ; `'sparring joueur'` trouve `sparring` (tous les mots exigés, ordre libre) ; requête blanche → liste entière ; `'zzz'` → vide.
- [ ] **Step 4 :** run → FAIL, implémenter, run → PASS. « À la une » : index = jour de l'année modulo la taille de la liste éditoriale.
- [ ] **Step 5 : commit** `:sparkles: mode d'emploi : fiches visibles selon le club et recherche`

### Task 4 : le « ? » pour les coachs, routes et analytics

**Files :** Create `route_group_manual.dart`, `manual_analytics.dart`, coquilles des 3 écrans (`ViroScaffold` + titre) ; Modify `app_routes.dart`, `router_providers.dart`, `club_guide_providers.dart`, `club_guide_help_button.dart`, `docs/analytics_events.csv`, `docs/ANALYTICS.md` ; Test `club_guide_help_button_test.dart` (étendu), `test/features/guide/help_club_id_test.dart`, `test/features/manual/manual_analytics_test.dart`.

**Interfaces :** Produces
- `AppRoutes.clubManual` = `/club/:clubId/manual`, `clubManualCategory` = `/club/:clubId/manual/category/:categoryId`, `clubManualEntry` = `/club/:clubId/manual/entry/:entryId`, et `clubManualPath(clubId)`, `clubManualCategoryPath(clubId, categoryId)`, `clubManualEntryPath(clubId, entryId)`.
- `ManualScreen({clubId})`, `ManualCategoryScreen({clubId, categoryId})`, `ManualEntryScreen({clubId, entryId})`.
- `ManualAnalytics` + `manualAnalyticsProvider` : `opened()` → `manual_opened` ; `entryOpened(id)` → `manual_entry_opened` ; `goTapped(id)` → `manual_go_tapped` ; `searchEmpty()` → `manual_search_empty`. Seule propriété : `feature_id` (jamais le texte cherché, qui peut contenir un nom).

- [ ] **Step 1 : tests.** `clubGuideHelpClubIdProvider` : coach non admin → son club ; joueur → `null` ; club actif où il n'est que joueur → premier club où il est admin ou coach ; club non licencié (parent) ignoré. Feuille : un coach voit « Mode d'emploi » sans « Rejouer le guide », un admin voit les deux ; toucher « Mode d'emploi » ferme la feuille et ouvre `/club/c1/manual`. Analytics : noms et propriétés exacts.
- [ ] **Step 2 :** run → FAIL. Implémenter : critère `isAdmin || isTeamCoach` ; le rejeu dépend de `clubAccessProvider(clubId).isAdmin`. Les 3 routes sont sous `ClubAccessGuard` avec ce même critère.
- [ ] **Step 3 :** run → PASS ; ajouter les 4 événements au CSV et une ligne à `ANALYTICS.md`.
- [ ] **Step 4 : commit** `:sparkles: mode d'emploi : entrée depuis le « ? » pour les admins et les coachs`

### Task 5 : page magazine et rubriques

**Files :** Modify `manual_screen.dart`, `manual_category_screen.dart` ; Create `viro_manual.dart`, `manual_capture_frame.dart`, `manual_featured_card.dart`, `manual_category_grid.dart`, `manual_useful_carousel.dart`, `manual_entry_list_tile.dart` ; Test `test/features/manual/manual_screen_test.dart`, `test/widgets/lists/manual_entry_list_tile_test.dart`.

**Interfaces :** Produces `ManualEntryListTile({required ManualEntry entry, required VoidCallback onTap})` ; `ManualCaptureFrame({required String asset, ManualHighlight? highlight, String? semanticLabel})` : cadre arrondi, mise en évidence dessinée par-dessus, `semanticLabel` nul = décoratif.

- [ ] **Step 1 : tests de la page** : à la une, recherche, rubriques et carrousel présents ; une rubrique sans fiche visible n'apparaît pas ; compteur = fiches visibles ; pastille Admin sur Membres, absente de Club et de Planning ; saisir `excel` remplace grille et carrousel par la tuile `import_members` ; `zzz` → `ViroEmptyState` et un seul `manual_search_empty` après une pause de saisie de 600 ms ; effacer ramène la page.
- [ ] **Step 2 : tests rubrique et tuile** : tuile avec titre, résumé, pastille Admin si `isAdminOnly`, tap → route de la fiche ; `categoryId` inconnu → état vide avec retour au Mode d'emploi.
- [ ] **Step 3 :** run → FAIL. Implémenter selon la maquette A (`.superpowers/brainstorm/1070-1797946136/content/page-fonctionnalites.html`). Pastille : `ViroStatusBadge`. Images décodées à la taille affichée (`cacheWidth`). `manual_opened` envoyé une fois par ouverture.
- [ ] **Step 4 :** run → PASS. Commit `:sparkles: mode d'emploi : page magazine, rubriques et recherche`

### Task 6 : fiche en diaporama

**Files :** Modify `manual_entry_screen.dart` ; Create `manual_step_slideshow.dart`, `manual_access_notice.dart` ; Test `test/features/manual/manual_entry_screen_test.dart`.

- [ ] **Step 1 : tests du diaporama** : étape 1 affichée avec son texte ; flèche suivante → étape 2 et indicateur à jour ; pas de flèche précédente au début ni suivante à la fin ; ni flèche ni indicateur pour une fiche d'une seule étape ; avec `disableAnimations`, le changement est immédiat ; capture libellée par le texte de l'étape, sans double lecture ; flèches avec tooltip.
- [ ] **Step 2 : tests d'accès** : coach + `{viewFees}` sur `fees_tracking` → « Y aller » ouvre `/club/c1/fees` et envoie `manual_go_tapped` ; coach simple → encadré `adminOnly`, pas de bouton ; `closedByClub` et `coachOnly` → leur texte (spec, « Fiche »).
- [ ] **Step 3 : tests de robustesse** : id inconnu et `chats` avec messagerie coupée → état vide avec retour au Mode d'emploi, aucun `manual_entry_opened` ; surface 320×568 et texte ×2 → `tester.takeException()` nul.
- [ ] **Step 4 :** run → FAIL. Implémenter selon la maquette E (`page-detail.html`). « Y aller » : `context.push(entry.destination(clubId))`.
- [ ] **Step 5 :** run → PASS. Commit `:sparkles: mode d'emploi : fiche en diaporama et « Y aller » selon les droits`

### Task 7 : documentation et vérification finale

**Files :** Modify `CHANGELOG.md` (`[Unreleased]` › Ajouté), `CLAUDE.md` et `PROJECT_CONVENTIONS.md` (ligne « Fiche du mode d'emploi » : catalogue, script d'images, « un écran modifié = capture et fiche à jour » ; journal des décisions), `.cursor/rules/reuse-and-ui.mdc`.

- [ ] **Step 1 :** mettre à jour les documents.
- [ ] **Step 2 :** `fvm flutter analyze --no-fatal-infos` → aucune erreur ; `fvm flutter test` → tout passe.
- [ ] **Step 3 :** dans l'app sur émulateur, en clair et en sombre : ouvrir le « ? », la page, une fiche par rubrique ; vérifier que chaque mise en évidence tombe sur le bon bouton et que chaque « Y aller » arrive au bon écran. Refaire en coach non admin.
- [ ] **Step 4 : commit** `:memo: mode d'emploi : changelog et conventions`
