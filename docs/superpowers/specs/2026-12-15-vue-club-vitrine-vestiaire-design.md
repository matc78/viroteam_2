# Vue club : vitrine, matchs à domicile et vestiaire — conception

Date : 2026-12-15 · Statut : à valider

Maquette de référence (canevas) : https://claude.ai/artifact/SfTSiwTWvJzqEbxz5YxRGG (écran interactif, menu ouvert, classement d'un trophée).

## Intention

La fiche club de l'app (`ClubDetailScreen`) « ne donne pas envie d'y aller » : elle répète l'accueil (prochain événement, convocations à répondre) puis se termine en menu de navigation (raccourcis, puis liste « Gestion » qu'il faut aller chercher en scrollant). Elle n'a pas de raison d'être à elle.

On en fait **la page de la vie du club** : on y vient pour se tenir au courant (les matchs à domicile des autres équipes) et pour s'amuser à se comparer entre coéquipiers sur des stats « de vestiaire » (le plus présent, le fantôme, le roi du banc…). Toutes les portes (planning, équipes, gestion) passent dans **un menu qui s'ouvre en un tap**, en surimpression, façon menu « + » d'iMessage (iOS 26), filtré par les droits.

Succès : les joueurs ouvrent la page d'eux-mêmes (pas seulement pour naviguer), en parlent au vestiaire ; un coach ou un admin atteint n'importe quelle page de gestion en deux taps sans scroller.

## Objectifs

1. **En-tête centré** : logo du club, nom, saison et chiffres clés (membres, équipes), puis une pastille par casquette du compte, centrées (« Joueur · Seniors M », « Coach · U11 M », « Admin », « Parent »…).
2. **Carrousel « À domicile »** : les prochains matchs à domicile de **toutes** les équipes du club, une carte par match, swipable : AS Viro vs adversaire, jour et heure de début, lieu, et le rang des deux équipes quand le classement fédé le permet.
3. **Le vestiaire** : stats ludiques sur 30 jours glissants, avec un sélecteur de périmètre :
   - « Ta carte » (tes chiffres et ton rang) quand le périmètre est une équipe où tu joues ;
   - un **podium** (or, argent, bronze) du trophée phare ;
   - une **liste de trophées**, chacun avec son détenteur et sa valeur ; un tap ouvre le **classement complet** de l'équipe, ta ligne surlignée.
4. **Menu en surimpression** : bouton flottant en bas à droite ; panneau en verre dépoli ancré en bas à droite, sections Moi / Coach · <équipe> / Club, entrées filtrées par les droits, compteurs « à traiter ».
5. Les stats sont **calculées côté serveur** (approche B) et lues en **un document par périmètre**.

## Non-objectifs

- Le portail : rien dans cette itération (les documents d'agrégats lui seront réutilisables plus tard).
- Répéter l'accueil : plus de prochain événement, de « à répondre » ni de « à faire » sur cette page.
- Stats en temps réel : un recalcul quotidien suffit.
- Historique des saisons, badges permanents, notifications « tu as perdu ton trophée » : non.
- Nouveaux réglages de gestion : le menu regroupe les écrans existants, il n'en crée pas.

## Anti-objectifs (échec même si ça marche)

- La page redevient une liste de raccourcis ou de tâches.
- Un joueur voit des stats d'une équipe dont il n'est pas membre, ou les stats « Club » sans en avoir le droit.
- Le client télécharge les événements de tout le club pour calculer (N+1, coût, lenteur).
- Un joueur ou un parent devine une compo (titulaire / banc), même agrégée.
- Une stat compare des gens qui n'ont pas eu les mêmes occasions (ex. un joueur arrivé hier en tête à 100 %).
- Les couleurs et dimensions recodées en dur dans la feature (voir Contraintes).

## Contraintes

- Conventions du repo (CLAUDE.md, `PROJECT_CONVENTIONS.md`) : `ViroScaffold`/`ViroAppBar` avec `fallbackRoute`, `ViroIcon` + `ViroIcons` (ajouter les icônes manquantes : fantôme, maillot, banc, éclair, flamme, trophée, couronne…), `ViroCountBadge` pour les compteurs, `ViroRoleBadge` pour les pastilles de casquette, couleurs via `context.viroPalette` / `ViroColors.rank*` et `sport*`, tons d'équipe via `TeamCategoryTone`, textes dans `AppCopy` (nouveau `app_copy_club_locker.dart` ou extension de `app_copy_club`), voix « pote de vestiaire ». Écrans = composition, calcul dans les providers ; tuiles de liste dans `lib/widgets/lists/` avec un test widget chacune ; 500 lignes max par fichier.
- Interdit : bandeau ou fond plein bleu opaque. L'en-tête garde le fond blanc et les formes décoratives de `ViroScaffold` ; la couleur du club ne sert qu'au logo (et à l'accent via `ClubAccentTheme`).
- Dark mode : chaque élément passe par la palette (la maquette n'est qu'en clair).
- Functions : nouvelle fonction en double (`name` / `nameDev`) via les helpers de `db.ts` (`runWithDatabase` pour un `onSchedule`, comme `federationScheduler.ts`), exportée deux fois depuis `index.ts`, `db` de `db.ts`.
- Droits : aucune comparaison de rôle ; `ClubAccess` côté app, `can()` / `coachesAny()` côté règles, `permissions.ts` côté Functions. Garde-fous `permissionUsage`, `memberKeyUsage` à respecter (clé membre = id de fiche).
- Règles Firestore simples ; scénarios ajoutés dans `rules-tests/`.

## Approches envisagées

- **A · Tout calculé dans l'app** : charger 30 jours d'événements et calculer sur le téléphone, comme la page Présences. Écartée : les compos (titulaire / banc) ne sont lisibles que par les coachs et l'admin, et la vue Club chargerait tous les événements du club à chaque ouverture.
- **B · Agrégats calculés par une Function (retenue)** : une fonction planifiée calcule un document de stats par équipe et un pour le club. L'app lit un seul document. Les compos sont lues côté serveur sans ouvrir les règles ; le réglage « trophées piquants » s'applique côté serveur (les noms ne sortent pas). Prix : backend, règles et tests en plus, stats avec jusqu'à un jour de retard (acceptable pour du vestiaire).
- **C · Hybride** (présences dans l'app, titulaire/banc côté serveur) : écartée, deux mécanismes à maintenir et vue Club toujours lourde.

Choix de l'utilisateur : **B**.

## Décisions prises avec l'utilisateur

- Un seul écran commun, enrichi selon les relations du compte (pas de vues séparées joueur / coach / parent).
- Périmètre des stats : **joueur → son équipe ; coach → ses équipes ; admin → le club entier**. Un compte qui cumule voit une puce par périmètre.
- Le menu s'ouvre en un tap, en surimpression, **en bas à droite**, avec les portes selon les droits.
- On retire de la page la répétition des prochains événements.
- Carrousel des prochains matchs à domicile du club, swipable, format « équipe A vs équipe B », date, heure de début, classements s'il y en a.
- Direction visuelle validée sur la maquette (en-tête centré, carrousel en cartes teintées par équipe, carte perso à 4 chiffres, podium à marches, trophées en liste à grosses icônes).

## Conception

### 1. Structure de l'écran

`ClubDetailScreen` garde son rôle (route, synchro du club actif, `ClubAccentTheme`, pull-to-refresh) mais ses slivers deviennent :

1. `ClubShowcaseHeader` (en-tête centré).
2. `ClubHomeMatchesCarousel` (masqué s'il n'y a aucun match à domicile à venir).
3. `ClubLockerSection` : titre, sous-titre de période, sélecteur de périmètre (masqué s'il n'y en a qu'un), carte perso, podium, trophées, mention « Mis à jour <jour> » discrète.
4. Le bouton flottant du menu, en bas à droite, au-dessus du contenu (le scroll laisse une marge basse pour ne rien masquer).

Disparaissent de la page : stats du héros actuel (membres / équipes / taux de présence en pastilles cliquables), `buildClubDetailNextEventTodoSlivers`, `ClubShortcutsGrid`, `ClubManagementList`, `MyParentSection` en ligne, et la vue famille séparée (`buildClubDetailFamilySlivers`, `ClubFamilyHeader`, bannière de contexte). Les widgets qui ne servent plus nulle part sont supprimés avec leurs tests.

Ce qui vivait seulement ici et doit être relogé :
- **Avis de planning fédération** (`PlanningNotice`, accusé / restauration) : déplacés en tête de l'écran Planning du club ; l'entrée Planning du menu porte un `ViroCountBadge` du nombre d'avis non traités. *(appel du concepteur)*
- **« Mon parent »** (`MyParentSection`) : entrée « Mes parents » dans la section Moi du menu, qui ouvre une feuille contenant la section existante ; mêmes conditions d'affichage qu'aujourd'hui (fiche sans badge d'encadrement). *(appel du concepteur)*
- **Cotisation due** : l'entrée « Ma cotisation » du menu porte un badge quand il reste un montant dû.

### 2. Parent et sélecteur Moi / enfant

Le `ClubAudienceSwitcher` reste, sous l'en-tête, pour les parents. Quand un enfant est sélectionné : les puces du vestiaire deviennent les équipes de l'enfant, « Ta carte » devient la carte de l'enfant (« Sa saison », prénom de l'enfant), et sa ligne est surlignée dans les classements. Le menu garde les entrées du compte connecté. Compte parent sans fiche membre : section Moi réduite aux entrées de la vue famille d'aujourd'hui (Planning, Annonces, Cotisation de l'enfant sélectionné), sans section Coach ni Club. *(appel du concepteur)*

### 3. En-tête centré

Logo (photo du club si présente, sinon initiales sur la couleur du club), nom, ligne « Saison X · N membres · N équipes », puis une rangée centrée et qui passe à la ligne de pastilles `ViroRoleBadge` : une par équipe jouée (« Joueur · <équipe> »), une par équipe coachée (« Coach · <équipe> »), « Admin » si droit admin, « Parent » si liens parent, « Membre » sinon. Le bouton « Apparence » d'aujourd'hui passe dans le menu (section Club).

### 4. Carrousel « À domicile »

- Source : événements du club `type == match`, `matchVenue == home` (`FirestoreFields.matchVenue`), non annulés, qui commencent entre maintenant et **J+7**, triés par date puis heure. Une requête unique (index composite si nécessaire, à ajouter dans `firestore.indexes.json`). Les membres du club peuvent les lire (règle `events` existante). Provider dédié, stream.
- Compte parent sans fiche membre : la règle `events` ne lui ouvre que les équipes de ses enfants (`guardianCanSeeTeams`), une requête club entière serait refusée. Pour lui, le carrousel se limite aux matchs à domicile des équipes de ses enfants (`teamIds array-contains-any`) ; aucune règle n'est ouverte. *(appel du concepteur)*
- Carte : jour (« Sam. 20 déc »), puce de l'équipe du club (ton `TeamCategoryTone` de sa catégorie pour le fond de la carte), logo + « nom court du club », heure de début en gros, « vs », initiales + nom de l'adversaire (`opponentName` ; « Adversaire à venir » si absent), lieu en bas.
- Classements : lus dans `teams/{teamId}/federation/standings` (un document par équipe présente dans le carrousel, lus groupés, pas de N+1 au-delà du nombre de cartes). Rang du club : `PoolStandings.rowFor(federation.teamKey)`, avec la flèche de progression si `previousRank` existe. Rang de l'adversaire : ligne dont le nom correspond à `opponentName` après normalisation (casse, accents, espaces) ; pas de correspondance sûre → pas de rang affiché pour l'adversaire. Pas de classement → la carte s'affiche sans rangs.
- Tap sur une carte → `PlanningEventDetailSheet` du match (feuille existante). Indicateur de page (points) sous le carrousel. Une seule carte → pas de points.
- Le titre suit la fenêtre : « À domicile cette semaine ».

### 5. Le vestiaire : périmètres

Calculés par un provider à partir de `ClubAccess` et de la fiche :
- une puce par équipe de `teamIds` où le membre est joueur (`teams.playerIds`), libellé = nom de l'équipe ;
- une puce par équipe coachée (`coachTeamIds`), libellé « <équipe> · coach » ;
- une puce « Club » si `ClubAccess.seesWholeClub` (même règle que le portail : gestion des membres, des équipes ou des événements, admin inclus).

Les équipes jouées viennent de `teams.playerIds` (les `teamIds` de la fiche incluent aussi les équipes coachées). Un joueur-coach de la même équipe n'a qu'une puce, « <équipe> · coach », avec sa carte perso. *(appel du concepteur)* Ordre : équipes jouées, puis coachées, puis Club. Puce par défaut : la première. Aucun périmètre (membre sans équipe et sans droit) → la section vestiaire est remplacée par un `ViroEmptyState` court et drôle (« Rejoins une équipe pour entrer dans le vestiaire »). Le choix de puce est un état local de l'écran.

### 6. Les trophées : définitions

Fenêtre : les 30 jours qui précèdent le moment du calcul. Événements comptés : non annulés, commencés avant le moment du calcul (même règle que `attendance_stats.dart`, pour le test de parité), d'équipe (`training` ou `match`) de l'équipe concernée. Population : joueurs actuels de l'équipe (`teams.playerIds`), coachs exclus. Réutiliser les définitions de `attendance_stats.dart` / page Présences portail (convoqué, oui, peut-être, non, sans réponse) en les portant côté Functions, avec un test de parité sur un jeu d'exemple.

Seuil : un joueur n'est classé dans un trophée de présence que s'il a été convoqué au moins **3 fois** dans la fenêtre ; les autres apparaissent en fin de classement complet, sans rang, avec « Pas assez de matchs ». Égalités : même rang, ordre alphabétique. *(appels du concepteur)*

Par équipe :

| Trophée | Mesure | Valeur affichée |
|---|---|---|
| Le métronome (podium) | oui / convoqué | « 96 % » |
| Le fantôme | convocations sans « oui » (non + sans réponse + peut-être) | « 9 absences » |
| Le chouchou | nombre de convocations | « 14 convocs » |
| La machine | plus longue série de « oui » consécutifs sur la fenêtre | « 11 d'affilée » |
| L'indéboulonnable | matchs où le joueur est dans la compo | « 12 matchs » |
| Le roi du banc | matchs où le joueur est convoqué, a répondu « oui » et n'est pas dans la compo | « 7 fois » |

**L'indéboulonnable et le roi du banc sont réservés aux coachs de l'équipe et à l'admin** (décision utilisateur : la spec compo interdit qu'un joueur ou un parent devine une compo). Un joueur, un parent ou un gestionnaire non admin ne les voit pas ; un coach les voit dans la puce de son équipe, l'admin dans toutes. Ils ne portent que sur les matchs **qui ont une compo**. Compo d'un match = la proposition `events/{eventId}/matchLineups/{teamId}/coachProposals/{coachUid}` au `updatedAt` le plus récent (le code n'a pas de compo « validée » distincte ; avec deux coachs, la dernière modifiée fait foi). *(appel du concepteur)* Les joueurs `sparringIds` sont exclus du chouchou et du roi du banc. Une équipe sans aucune compo dans la fenêtre n'a pas ces deux trophées (ils disparaissent de la liste). *(appels du concepteur)*

Club (`seesWholeClub`) :

| Trophée | Mesure |
|---|---|
| L'équipe la plus assidue (podium) | taux de présence moyen de l'équipe |
| L'équipe en feu | série de victoires en cours (scores `events.score`) |
| L'équipe fantôme | taux d'absence le plus haut |
| Le pilier du club | membre au meilleur taux de présence, toutes équipes (seuil de 3 convocations) |
| La tribu | équipe au plus grand effectif |

Carte perso (périmètre équipe jouée) : présence %, convocations, série en cours, meilleure série — jamais titulaire ni banc, à la différence de la maquette — et le rang au métronome (« 5e sur 8 »), et une phrase de défi générée côté app à partir du classement (« X n'a que N points d'avance… »), dans `AppCopy`, avec des variantes : premier, dernier, ex aequo.

### 7. Trophée piquant (le fantôme)

Nouveau champ `teams/{teamId}.lockerSpicyTrophies` (bool, **absent = coupé**, décision utilisateur : la catégorie d'équipe est un texte libre, on ne sait pas reconnaître les jeunes). Un interrupteur dans les réglages de l'équipe dans l'app l'active. Modifiable par qui peut déjà modifier l'équipe (`manageTeams`, ou tout coach de l'équipe via la règle existante `isCoachTeamUpdate`), sans nouvelle restriction. *(appel du concepteur)*

Coupé → la Function n'écrit **aucune** donnée d'absence dans le document lisible par l'équipe (ni classement, ni champ par joueur) : le fantôme disparaît de la liste. Le roi du banc n'est pas concerné : il n'est déjà visible que des coachs et de l'admin. Côté Club, « l'équipe fantôme » reste (elle ne nomme personne).

### 8. Agrégats serveur

- Fonction planifiée `computeLockerStats` / `computeLockerStatsDev`, chaque nuit à 4 h (Europe/Paris), pour tous les clubs, équipe par équipe, puis le document club. Écrit dans :
  - `clubs/{clubId}/lockerStats/{teamId}` : ce que toute l'équipe peut lire (présence, convocations, séries, et absences si le fantôme est activé) ;
  - `clubs/{clubId}/lockerStats/{teamId}/staff/lineups` : titularisations et banc, lus par les coachs de l'équipe et l'admin seulement ;
  - `clubs/{clubId}/lockerStats/_club`
- Forme d'un document d'équipe (à affiner par le constructeur, champs dans `ProjectConfig` / `firestore_fields.dart` et l'équivalent TS) :
  ```
  { computedAt, windowStart, windowEnd, teamId,
    players: { <memberId>: { name, photoUrl?, convoked, yes, absences?, streak, bestStreak } },
    trophies: { presence: [ {memberId, value, rank} ], absences?: [...], convocations: [...], streak: [...] } }
  staff/lineups : { computedAt, starts: [ {memberId, value, rank} ], bench: [...] }
  ```
  Les noms et photos sont dénormalisés au calcul (pas de lecture des fiches côté app). Les classements sont complets (toute l'équipe), triés.
- Document club : classements d'équipes (présence, absence, série de victoires, effectif) et du pilier.
- Coût : lecture des événements terminés du club sur 30 jours (une requête par club) et des propositions de compo de ces matchs. Pas de lecture par membre.
- Club sans équipe ou sans événement : document écrit vide (l'app affiche un état vide plutôt qu'un chargement sans fin).

### 9. Règles Firestore

```
match /lockerStats/{docId} {
  allow read: if docId == '_club'
      ? seesWholeClub(clubId)
      : (myMember(clubId).get('teamIds', []).hasAny([docId])
         || coachesAny(clubId, [docId])
         || guardianCanSeeTeams(clubId, [docId])
         || seesWholeClub(clubId));
  allow write: if false;

  match /staff/{staffDocId} {
    // Même public que les compos : coachs de l'équipe et admin.
    allow read: if docId != '_club'
      && (can(clubId, 'admin') || coachesAny(clubId, [docId]));
    allow write: if false;
  }
}
```
(`seesWholeClub` n'existe pas dans les règles : l'écrire avec `can()` sur exactement les droits de `ClubAccess.seesWholeClub` (`lib/models/club_access.dart`) et de `bureauPermissions.ts`, avec un commentaire de parité.) Plus la règle de mise à jour du nouveau champ `lockerSpicyTrophies` dans `teams`. Scénarios dans `rules-tests/` : un joueur lit son équipe et pas une autre, un joueur et un parent ne lisent jamais `staff/lineups`, un coach lit celui de son équipe et pas celui d'une autre, un parent lit l'équipe de son enfant, un coach lit son équipe, un membre simple ne lit pas `_club`, un gestionnaire le lit, personne n'écrit.

### 10. Menu en surimpression

- Widget `ViroClubMenu` (ou nom dans le style de `lib/widgets/common/`) : `ViroFloatingActionButton` en bas à droite (icône +, qui pivote en × à l'ouverture, `tooltip` obligatoire) ; à l'ouverture, voile flouté sur la page et panneau en verre (`BackdropFilter`, couleur de surface de la palette semi-opaque), ancré en bas à droite, qui grandit depuis le bouton (`ViroMotion`, pas de slide lourd). Fermeture : tap sur le voile, bouton ×, retour système.
- Sections et entrées : **exactement les entrées et conditions d'aujourd'hui** (`buildMemberShortcuts`, `ClubManagementList`, bouton Apparence), regroupées :
  - Moi : Planning, Mes équipes, Annonces, Ma cotisation (si saison active), Mes parents (si applicable).
  - Coach · <équipe> (une section par équipe coachée, ou une seule section « Coach » si plusieurs, *appel du constructeur selon la longueur*) : les entrées de gestion accessibles par la relation coach (Présences, Membres si `canOpenMembers`…).
  - Club : Membres (badge des demandes en attente), Activité, Présences, Cotisations, Lieux, Matériel, Apparence, Réglages, selon `ClubAccess`.
- Chaque entrée : icône colorée (fond doux + icône du même ton, palette), libellé, `ViroCountBadge` optionnel. Analytics : on garde `trackActionTapped` avec une nouvelle zone `menu`.
- Le panneau tient dans l'écran : au-delà de la hauteur disponible, il défile à l'intérieur.

### 11. Analytics

Nouveaux événements (plan `docs/analytics_events.csv`) : ouverture du menu club, changement de périmètre du vestiaire, ouverture d'un classement de trophée (clé du trophée, jamais de nom), tap sur une carte « À domicile ». Propriétés via `analytics_identity.dart`.

## Laissé au constructeur

- Découpage exact des widgets et providers, noms des fichiers.
- Animation du menu et du carrousel (dans les courbes `ViroMotion`).
- Forme exacte des documents d'agrégats et de leurs champs, et la parité Dart/TS des définitions de présence.
- L'icône choisie pour chaque trophée dans Phosphor.
- Les textes exacts (voix de l'app), y compris les variantes de la phrase de défi.

## Questions tranchées après relecture

1. **Titulaire / banc** : visibles des coachs de l'équipe et de l'admin seulement, jamais des joueurs ni des parents (cohérent avec la spec compo du 2026-12-09). Ni sur la carte perso ni dans la liste des trophées côté joueur.
2. **Trophée piquant (le fantôme)** : coupé par défaut partout ; le coach l'active pour son équipe.
