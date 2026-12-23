# Guide de lancement du club — design

Date : 2026-12-21. Statut : validé.

## Intention

Un admin qui vient de créer son club tombe aujourd'hui sur un accueil vide (« Terrain libre… Profite-en pour récupérer » dans l'app, « Rien d'urgent » sur le portail) : rien ne lui dit quoi faire ensuite. Le guide le prend par la main **sur les vrais écrans de l'app** pour qu'il ressorte avec un club en route : une équipe, un code d'équipe envoyé aux joueurs, la maîtrise des événements, et la liaison fédé quand son sport s'y prête.

Second objectif : **mesurer** où les admins décrochent entre `club_created` et `invitation_sent` (aujourd'hui aveugle), étape par étape.

## Objectifs

- Proposer le guide juste après la création du club (app), sautable à tout moment.
- Six étapes, chacune sur le vrai bouton, l'admin fait l'action lui-même :
  1. **Accueil** — une bulle sur le planning de l'accueil ; l'ouverture du club est le premier passage de l'étape Équipe.
  2. **Équipe** — créer sa première équipe.
  3. **Code d'équipe** — générer le code et le partager aux joueurs (feuille de partage système).
  4. **Événement** — poser un entraînement d'exemple via le « + » du planning.
  5. **Annuler / supprimer** — lire la fiche de cet événement (« Suivant »), l'annuler, puis le supprimer.
  6. **Fédé** — lier l'équipe à sa poule (calendrier + classement), **seulement** si `FederationProvider.forSport(club.sport)` n'est pas nul ; sinon l'étape est sautée sans être affichée.
  - Écran de fin : bravo + « le guide est rejouable ».
- Rejouable à volonté.
- Un événement analytics par étape (vue, faite, passée) + début / fin / rejeu.

## Non-objectifs

- Pas de guide coach (chantier 3 séparé : raccourcis coach sur l'accueil).
- Pas d'aide illustrée de toutes les fonctionnalités (chantier 2 séparé ; elle accueillera l'entrée « Rejouer le guide »).
- Pas de guide sur le portail.
- Pas de changement des règles d'invitation (e-mail obligatoire, durée du code : laissés tels quels).

## Anti-objectifs (échec même si ça marche)

- L'événement d'exemple **notifie** des joueurs (création, annulation, rappel, convocation) ou reste traîner dans les plannings.
- Le guide bloque l'admin (impossible de sortir, ou d'agir hors du bouton ciblé quand il veut arrêter).
- Le guide casse silencieusement quand un écran change : une cible absente doit se dégrader proprement (étape sautée + log), pas figer l'overlay.
- Ton infantilisant : voix « pote de vestiaire », mais sobre ; pas d'humour sur les actions destructives (annuler / supprimer).

## Public

Admins uniquement (droit `admin` via `ClubAccess`). Rejouable par tout admin.

**Proposition automatique** (décidé) : à l'ouverture de l'accueil de l'app, à tout admin dont le club actif **n'a aucune équipe** et qui **n'a aucun état de guide** pour ce club (`users/{uid}.guides.clubLaunch.{clubId}` absent). Couvre les clubs créés dans l'app, ceux créés sur le portail, et les clubs existants restés vides ; les clubs actifs ne voient rien à la mise en ligne. Condition calculée par un provider de l'accueil, pas un drapeau transmis par l'assistant de création.

## Approches considérées

- **A. Overlay maison (retenue).** Un `ViroGuideTarget` enveloppe chaque bouton visé ; un overlay commun assombrit l'écran, découpe la cible et affiche une bulle ; un contrôleur Riverpod avance quand l'action réelle est faite. Plein contrôle du thème (palette, dark mode, `AppCopy`, `ViroHaptics`, `ViroMotion`), traversée d'écrans via go_router, brique réutilisable pour l'aide et un futur guide coach. Plus de code à écrire.
- **B. Paquet `showcaseview`.** Démarrage plus rapide, mais style contraint face à nos conventions de thème, et l'enchaînement multi-écrans + la progression sur action réelle restent à coder. Écartée.
- **C. Carte-checklist sur l'accueil sans overlay.** La plus robuste et la plus légère, mais perd le « on te prend par la main ». Écartée comme guide ; reprise comme **rappel** (voir plus bas).

## Le comment, tel que décidé

### Déroulé et progression

- Quand la condition de proposition est remplie (voir Public), l'accueil affiche une bulle d'invitation : **C'est parti** / **Plus tard**. « Plus tard » enregistre l'état `skipped` (la carte de rappel prend le relais).
- Chaque étape : overlay sombre, découpe sur la cible, bulle (titre + une phrase) ; barre persistante avec « Passer l'étape » et « Quitter le guide ».
- Les étapes d'action (2 à 6) **avancent quand l'action est réellement constatée** (équipe créée, code généré/partagé, événement créé, annulé, supprimé, équipe liée), pas sur un simple tap de la bulle.
- Étape 3 (code) : **générer le code suffit** pour valider l'étape ; le partage est encouragé mais non exigé (la feuille de partage système ne dit pas fiablement si l'envoi a eu lieu). *Choix de conception.*
- Étape 6 (fédé) au rejeu : si l'équipe est **déjà liée**, l'étape devient explicative (« c'est ici ») ; sinon la liaison est réelle, y compris si l'équipe a des joueurs — les matchs importés sont de vrais matchs voulus. *Choix de conception.*
- Le guide navigue lui-même vers l'écran de l'étape (go_router) quand la cible n'est pas sur l'écran courant.
- Rejeu sur un club qui a déjà des équipes : l'étape 2 propose de **choisir une équipe existante** (« Tu as déjà des équipes — on part de celle-ci ») au lieu d'en recréer une ; les étapes suivantes utilisent cette équipe.

### Rappel tant que ce n'est pas fini

- Si le guide a été remis à plus tard ou quitté avant la fin, une carte discrète sur l'accueil admin propose de le reprendre (là où il s'est arrêté). Elle disparaît une fois le guide terminé ou fermée explicitement (« Ne plus afficher »).

### Points d'entrée pour rejouer

- Entrée « Rejouer le guide » dans l'aide (chantier 2). En attendant qu'elle existe : une entrée dans les paramètres du club (ou le menu profil — au choix du builder, l'important est qu'elle soit visible des admins seulement).
- La carte de rappel de l'accueil.

### État persistant

- Par utilisateur et par club : `users/{uid}.guides.clubLaunch.{clubId}` = `{ status: 'in_progress' | 'skipped' | 'completed' | 'dismissed', step, startedAt, updatedAt, completedAt?, teamId? }`. Le client écrit déjà `users/{uid}` (règle `update` du titulaire, `guides` n'est pas dans la liste interdite) : pas de changement de règles nécessaire pour cet état. Nom du champ dans `firestore_fields.dart`.

### Événement d'exemple

- Créé par le vrai formulaire du « + » du planning, pré-rempli (titre « Entraînement d'exemple », date à J+1, équipe du guide), **non récurrent**.
- Porte un marqueur `guideExample: true` (constante dans `firestore_fields.dart` et côté Functions).
- **Aucune notification** : le trigger `onEventWrittenForPush` (`functions/src/notifications/triggers.ts`) ignore toute écriture d'un événement `guideExample` (création, modification, annulation, suppression). Idem pour les rappels (`schedulers.ts`, `reminderSlots.ts`), les convocations (`eventConvocations.ts`), le vestiaire (`locker/lockerScheduler.ts`) et les captures analytics d'événement (`event_created` ne doit pas compter l'exemple).
- **Pas d'entrée au journal d'activité du club** : `EventMutations.createEvents` / `cancelEvent` / `deleteEvent` n'écrivent pas leurs entrées (`eventsCreated`, `eventCancelled`, `eventDeleted`) pour un `guideExample`. *Choix de conception.*
- **Invisible des autres** : filtré côté client dans les flux d'événements (app et portail) pour tout autre compte que son créateur. Les règles Firestore ne changent pas (lecture `isClubMember`), le filtre est d'affichage.
- **Nettoyage** : si le guide est quitté avec un exemple encore présent, l'app le supprime ; filet de sécurité serveur : un job planifié supprime les `guideExample` de plus de 24 h.

### Brique d'overlay (réutilisable)

- `lib/widgets/guide/` : `ViroGuideTarget` (enregistre une clé d'ancre par identifiant d'étape), `ViroGuideOverlay` (découpe + bulle, thème via `context.viroPalette`, `ViroMotion`, haptique `ViroHaptics.selection` à l'avance d'étape), dimensions dans `lib/config/` (pas de magic numbers).
- Contrôleur : `lib/features/guide/providers/` (Riverpod), logique de constat des actions dans `lib/services/guide/`.
- Textes : `lib/copy/app_copy_guide.dart`.
- Accessibilité : la bulle est lue par le lecteur d'écran, « Passer » / « Quitter » sont des cibles ≥ 44, le guide reste utilisable sans voir la découpe.
- Une cible introuvable après un court délai → étape marquée sautée (analytics `reason: target_missing`) et on continue.

### Cibles dans l'app (à envelopper)

| Étape | Écran / widget |
|---|---|
| Accueil | `lib/features/home/screens/home_member_screen.dart` (blocs principaux) |
| Équipe | `lib/features/teams/widgets/manage_teams_body.dart` → `create_team_dialog.dart` |
| Code | `lib/features/teams/widgets/invite_team_sheet.dart` |
| Événement | `ClubPlanningFab` (`club_planning_chrome.dart`) → formulaire d'ajout |
| Annuler / supprimer | `lib/features/planning/widgets/planning_event_detail_sheet.dart` |
| Fédé | `lib/features/teams/widgets/team_federation_section.dart` → `team_federation_link_sheet.dart` |

### Analytics

Via `AnalyticsService`, avec consentement, sans PII, groupe `club` :
`club_guide_started`, `club_guide_step_viewed {step}`, `club_guide_step_completed {step}`, `club_guide_step_skipped {step, reason: user|target_missing|not_applicable}`, `club_guide_exited {step}`, `club_guide_completed`, `club_guide_replayed`. À ajouter dans `docs/analytics_events.csv` et à intégrer au funnel d'activation de `docs/ANALYTICS.md`.

## Contraintes

- Conventions du repo (`PROJECT_CONVENTIONS.md`, `CLAUDE.md`) : `ViroScaffold`, `ViroIcon`, `AppCopy`, palette, pas de `Navigator.push`, fichiers ≤ 500 lignes, `///` sur les méthodes publiques, tests des tuiles éventuelles.
- Toute nouvelle Function (job de nettoyage) en double `name` / `nameDev` via `db.ts`, exportée depuis `functions/src/index.ts`.
- Le marqueur `guideExample` doit être ignoré par **tous** les consommateurs serveur d'événements ; un test Functions doit le garantir.
- `CHANGELOG.md` `[Unreleased]`.

## Laissé au builder

- Forme visuelle exacte de la bulle et de la découpe (dans le style existant).
- Mécanisme de constat de chaque action (écoute de stream, retour de méthode de service…).
- Emplacement provisoire de « Rejouer le guide » tant que l'aide n'existe pas.
- Découpage fichiers / providers et ordre des tâches du plan.
- Liste exhaustive des flux d'événements à filtrer (app + portail), à établir par recherche.
