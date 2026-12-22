# Mode d'emploi — fiches des fonctionnalités dans l'app

Date : 22/12/2026 · Statut : en relecture

## Intention

Les admins et les coachs qui arrivent sur ViroTeam ne savent pas tout ce que l'app sait faire (mettre un joueur en sparring, marquer un événement important, activer les trophées piquants, importer les membres depuis le site…). Le guide de lancement couvre les premiers pas du club ; il manque un endroit où retrouver, à tout moment et en quelques secondes, **comment faire** une chose précise, avec des captures des vrais écrans.

Succès : un coach qui se demande « comment je fais pour… » tape sur « ? », trouve la fiche en moins de trois gestes (rubrique ou recherche) et voit en images où taper ; un bouton l'emmène sur l'écran.

## Décisions prises avec l'utilisateur

- **Point d'entrée** : le « ? » de la barre de l'accueil. La feuille propose deux boutons : « Rejouer le guide » (existant) et **« Mode d'emploi »** (nouveau ; le mot « guide » est déjà pris par le guide de lancement).
- **Public** : admins **et** coachs. Les coachs voient toutes les fiches ; celles réservées aux admins portent la pastille « Admin » et une mention dans la fiche. Joueurs et parents : pas de « ? ».
- **Page Mode d'emploi, style « magazine »** (maquette A) : une fiche « à la une » en haut, une recherche, les rubriques en grille de cartes colorées (icône, nom, nombre de fiches), puis un carrousel « Les plus utiles » avec captures. Pas une simple liste de tuiles.
- **Fiche d'une fonctionnalité, style « diaporama »** (maquette E) : titre, une phrase d'explication, puis une capture par étape qu'on fait glisser, avec le texte de l'étape sous la capture et un indicateur de position ; mention Admin si besoin ; bouton « Y aller ».
- **Contenu embarqué dans l'app** : textes via `AppCopy`, captures en images compressées dans les assets. Approches écartées : contenu en ligne (Firestore + Storage, rendu natif) — corrigeable sans version mais demande un outil d'édition, un cache hors ligne, et peut se désynchroniser des écrans installés ; pages web du portail ouvertes depuis l'app — on perd le rendu natif, le diaporama et « Y aller ». Coût accepté : une nouvelle version pour corriger une fiche, et quelques Mo de plus.

Maquettes : `.superpowers/brainstorm/1070-1797946136/content/page-fonctionnalites.html` (A) et `page-detail.html` (E).

## Objectifs / non-objectifs

Objectifs
- Une page Mode d'emploi native, au style A, en clair comme en sombre (palette de l'app).
- Une trentaine de fiches couvrant ce qu'un admin ou un coach fait dans l'app, rangées par rubrique, chacune avec 1 à 4 étapes illustrées.
- Recherche locale instantanée dans les fiches.
- « Y aller » ouvre l'écran de départ de la fonctionnalité, avec un bouton par club où l'utilisateur a le droit de s'en servir.

Non-objectifs
- Pas de fiches pour les joueurs ou les parents, pas de « ? » pour eux.
- Pas d'édition du contenu sans nouvelle version, pas de contenu téléchargé.
- Pas de vidéos ni d'animations des écrans.
- Pas de version portail des fiches (le portail a son propre fonctionnement ; une fiche peut seulement renvoyer vers le site, ex. import CSV).
- Pas de remplacement du guide de lancement.

Anti-objectifs (échec même si ça marche)
- Une page qui ressemble à une liste de réglages.
- Des captures qui montrent un écran qui n'existe plus, ou une adresse e-mail personnelle.
- Un coach qui suit une fiche et tombe sur une action qu'il n'a pas le droit de faire sans avoir été prévenu.

## Contenu

### Rubriques et fiches (proposition, à ajuster en rédigeant)

Chaque fiche : `id`, rubrique, titre, résumé d'une phrase, étapes (texte + capture), public (`staff` = admins et coachs, `admin` = admins seulement), mots-clés de recherche, destination « Y aller ».

- **Planning** : créer un événement ; événement important ; répéter un événement (récurrence) ; choisir les convoqués ; relancer les retardataires (Notifier) ; synchroniser avec son agenda ; vues jour / semaine / mois ; annuler ou supprimer un événement.
- **Équipes** : créer une équipe (admin) ; inviter avec le code d'équipe ; ajouter un joueur ; mettre un joueur en sparring ; lier le calendrier et le classement de la fédé ; voir le classement ; être prévenu des résultats.
- **Compo & séance** : faire la compo d'un match ; retrouver ses compos enregistrées ; préparer une séance ; dessiner un exercice ; reprendre une séance passée (bibliothèque).
- **Vestiaire** : les trophées ; les trophées piquants ; le classement d'un trophée.
- **Messages** : les discussions ; créer un canal ; publier une annonce.
- **Membres** (admin) : importer une liste de membres (sur le site) ; inviter les non-inscrits ; donner des droits ; inviter un parent ; la fiche d'un membre.
- **Club** : suivre les cotisations ; configurer les cotisations ; les présences (ouvertes aux coachs) ; les dernières actions ; apparence et lieux ; équipements (droit distinct) ; les droits des coachs.

**Accès réel, pas seulement l'étiquette** (choix du rédacteur, après relecture). Chaque fiche déclare ce qu'il faut pour l'utiliser : un droit club (`ClubPermission`, ex. `viewFees`, `manageMembers`), ou un droit de coach réglé par le club (`clubs.coachPermissions`), ou rien de plus qu'être admin ou coach. La pastille « Admin » reste une étiquette d'affichage, posée sur les fiches qui demandent un droit club. L'encadré « pas pour toi » et l'absence de « Y aller » viennent du droit réel, évalué via `ClubAccess` dans chacun de ses clubs. Un coach « Responsable cotisations » voit donc « Y aller » sur le suivi des cotisations. Un coach dont le club a fermé « Créer des événements » lit « Ton club ne t'a pas ouvert cette action, demande à un admin », sans « Y aller ».

**Fiches masquées quand la fonctionnalité n'existe pas pour l'utilisateur** (choix du rédacteur) :
- Fiches de discussions et de canaux : seulement si `chatMessagingLiveProvider` est vrai. Sinon, elles disparaissent du catalogue, de la recherche, des compteurs, de « À la une » et de « Les plus utiles ». « Publier une annonce » reste.
- Fiches liées à la fédé (lien calendrier/classement, voir le classement, être prévenu des résultats) : seulement si le sport d'au moins un de ses clubs a un fournisseur fédéral (`FederationProvider.forSport`, aujourd'hui volley, handball et rugby).
- Fiches de compo : seulement si l'app sait dessiner la compo du sport du club (`lineupSportFor`).
- Règle générale : une fiche peut porter une condition de visibilité. Le filtrage se fait dans un seul provider, utilisé par toute la page.

### « À la une » et « Les plus utiles »

- À la une : une fiche choisie par le jour de l'année parmi une courte liste éditoriale (sparring, événement important, trophées piquants, code d'équipe, compo), filtrée par le public de l'utilisateur.
- Les plus utiles : liste fixe de 5 à 6 fiches, dans cet ordre.

### Captures

- **Choix de l'utilisateur (22/12/2026) : réutiliser les captures actuelles**, sans club de démonstration. Les données de test (« Claire AdminTest », « Test compo »…), le nom et la photo du compte et le classement FFVB réel restent donc visibles dans l'app publiée.
- Exception (choix du rédacteur) : l'e-mail personnel du journal d'activité (`club_03`) et l'adresse `localhost` de l'import (`membres_02`) sont masqués par un aplat à la préparation des images.
- Aucune capture à refaire : « annuler ou supprimer » s'appuie sur `planning_05`, qui montre les deux boutons.
- Source : les captures de `docs/captures/` (émulateur, thème sombre), recadrées sans barre d'état ni barre de navigation, redimensionnées (largeur ≈ 720 px), converties en WebP (qualité ≈ 75), dans `assets/images/manual/` ; nommées `<idFiche>_<étape>.webp`.
- Présentées dans un cadre arrondi façon écran de téléphone, pour qu'en thème clair on les lise comme des captures et non comme l'interface.
- Budget : ≈ 50 Ko par image, ≈ 5 Mo au total au maximum ; un test le vérifie.
- Une capture peut porter une mise en évidence (cercle, flèche) dessinée **par l'app** par-dessus l'image (coordonnées relatives dans la fiche), jamais incrustée dans l'image.
- Les captures sont reprises à chaque changement visible de l'écran concerné ; un test vérifie que chaque fiche a ses images et que chaque image sert.

## Comportement

### Le « ? » et la feuille d'aide

- Le « ? » apparaît si l'utilisateur est admin **ou** coach d'équipe (`ClubAccess.isAdmin || ClubAccess.isTeamCoach`) d'au moins un club sous licence. Le mode d'emploi est commun à tous ses clubs : aucun club n'est « visé », tous ses rôles comptent (retour du 22/12/2026).
- La feuille montre « Mode d'emploi » pour tous, et « Rejouer le guide » si l'utilisateur est admin d'au moins un club : le club actif s'il y est admin, sinon le premier où il l'est.

### Page Mode d'emploi

- Routes go_router `/manual`, `/manual/category/:id`, `/manual/entry/:id`, avec `fallbackRoute` (atteignables sans pile).
- Composition : en-tête, carte « À la une », champ de recherche, grille des rubriques (2 colonnes), carrousel « Les plus utiles ».
- Rubrique touchée : la liste de ses fiches (carte avec la première capture en vignette, titre, résumé, pastille Admin).
- Recherche : filtre local sur titre, résumé, texte des étapes et mots-clés, insensible à la casse et aux accents ; la grille et le carrousel laissent place aux résultats ; état vide avec `ViroEmptyState`.
- Pastille « Admin » sur les fiches réservées, et sur une rubrique si toutes ses fiches le sont ; un coach les voit toujours.

### Fiche

- Diaporama horizontal : une page par étape (capture + numéro + texte), indicateur de position, glisser ou toucher les flèches. Respecter la réduction des animations du système.
- Fiche que l'utilisateur ne peut utiliser dans **aucun** de ses clubs : pas de « Y aller », et un encadré avec la cause la plus proche d'un accès, dans cet ordre : droit de coach fermé par le club (« Ton club ne t'a pas ouvert cette action, demande à un admin »), pas d'équipe dans le club, il faut entraîner une équipe, droit club manquant (« Réservé aux admins du club — demande à un admin si tu en as besoin »).
- « Y aller » : un seul club au compte → un bouton « Y aller » ; plusieurs → « Y aller dans », puis un bouton par club autorisé (logo et nom). Un club où il n'est que joueur compte pour les fiches ouvertes à tous (planning, agenda, trophées, classement, discussions). Messagerie : un seul bouton, l'écran est commun. Les écrans qui demandent un événement (compo, préparation) ouvrent le planning, l'étape 1 le dit. Les fiches qui renvoient au site (import CSV) ouvrent le même écran que l'app propose déjà (lien vers le portail).

## Contraintes du projet

- Composants existants avant d'en créer : `ViroScaffold`/`ViroAppBar`, `ViroCard`, `ViroStatusBadge` ou `ViroRoleBadge` pour la pastille Admin, `ViroIcon`/`ViroIcons`, `ViroPressable`, `ViroEmptyState`.
- Couleurs via `context.viroPalette` et `TeamCategoryTone`/tons existants pour les rubriques ; aucun `Color(0x…)` dans la feature ; dimensions dans un `ViroManual` (ou équivalent) de `lib/config/`.
- Tous les textes dans `lib/copy/app_copy_manual.dart`, voix « pote de vestiaire », tutoiement ; un fichier de copy par rubrique si besoin pour rester sous 500 lignes.
- Écrans fins dans `lib/features/manual/screens/`, catalogue et recherche dans `lib/features/manual/` (données + service), tuiles dans `lib/widgets/lists/` avec un test chacune.
- Analytics PostHog via `AnalyticsService`, sans PII : ouverture du Mode d'emploi, ouverture d'une fiche (`featureId`), « Y aller » (`featureId`), recherche sans résultat ; ajouts à `docs/analytics_events.csv`.
- Accessibilité : chaque capture a un libellé (le texte de l'étape), flèches du diaporama avec libellé, cibles ≥ 44.

## Tests attendus

- Intégrité du catalogue : ids uniques, chaque fiche a 1 à 4 étapes, chaque image existe, aucune image orpheline, budget de poids respecté, chaque destination « Y aller » est une route connue.
- Recherche : casse et accents ignorés, mots-clés pris en compte.
- Visibilité : « ? » pour admin et coach, rien pour joueur/parent ; « Rejouer le guide » admin seulement ; mention et pas de « Y aller » sans le droit réel ; « Y aller » pour un coach qui a le droit club.
- Widgets : page, grille, carrousel, tuile de fiche, diaporama.

## Laissé au constructeur

- La mise en page exacte, les animations, les couleurs de chaque rubrique (dans la palette).
- Le choix précis des captures par étape et leur recadrage.
- La rédaction des fiches, dans la voix de l'app.
