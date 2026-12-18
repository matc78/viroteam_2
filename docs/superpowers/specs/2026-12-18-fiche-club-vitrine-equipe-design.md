# Fiche club : vitrine d'équipe, vestiaire en aperçu — conception

Date : 2026-12-18 · Statut : à valider (relu par un relecteur « constructeur » ; ses questions sont tranchées dans le texte)

Fait suite à `2026-12-15-vue-club-vitrine-vestiaire-design.md` (menu en surimpression, carrousel « À domicile », vestiaire) et à `2026-12-16-vestiaire-reactivite-usage-clicker-design.md`. Le menu en surimpression et le contenu du vestiaire ne changent pas ; c'est la **page** qui change.

Maquette de référence : `.superpowers/brainstorm/1032-1797587668/content/b2-anime-v4.html` (piste B, variante 2, animée ; à ouvrir dans un navigateur).

## Intention

Retour utilisateur sur la fiche club livrée : le menu est réussi, mais la page n'est pas attrayante.
- Le vestiaire prend trop de place et fait « scolaire » : carte perso à 4 chiffres, podium à marches, puis une quinzaine de tuiles « intitulé + explication + détenteur + valeur », toutes de même poids. On lit un relevé de notes.
- Le nom du club est répété (titre de la barre + en-tête).
- Au défilement, le contenu passe sous la barre du haut (transparente).
- Trop « widget Flutter » : une carte avec ombre par section.

Ce qu'on veut : **une page qui met en avant le club et l'équipe du joueur**, où les sections restent séparées intuitivement sans être des boîtes, avec des animations modernes et simples. Le carrousel des matchs à domicile doit être visible sans défiler.

## Objectifs

1. En-tête compact (logo à gauche, nom et ligne « saison · membres · équipes » à droite) ; **le nom du club n'apparaît qu'une fois**.
2. Au défilement, l'en-tête se replie dans la barre du haut (petit logo + nom), qui devient **opaque avec un filet** : plus rien ne passe dessous.
3. **Bande « Ton équipe »** aux couleurs du club (fond teinté doux) : nom de l'équipe avec son **rang et la flèche de tendance**, **trois chiffres centrés**, puis le **prochain match** avec le **rang et la flèche de l'adversaire**.
4. **« Les têtes d'affiche »** : les détenteurs de 4 trophées en avatars ronds cerclés (à la manière des stories), « Tout voir » vers le vestiaire complet.
5. **Carrousel « À domicile cette semaine »** visible sans défiler sur un iPhone standard (≈ 375 × 812 pt), menu fermé.
6. **« Ta saison »** : deux lignes résumées (présence et rang, série), « Détail » vers le vestiaire complet.
7. Le **vestiaire complet** (ce qu'est la section aujourd'hui : périmètres, carte perso, podium, tous les trophées, interrupteur « Trophées piquants », date de mise à jour) passe sur **son propre écran**.
8. Animations d'arrivée, de chiffres, d'avatars, de flèches, de repli d'en-tête et d'appui (détail §7).

## Non-objectifs

- Le contenu du vestiaire (trophées, calculs, textes, feuilles de classement, doigt d'or, opt-in d'usage) : inchangé, il change seulement d'écran.
- Le menu en surimpression : inchangé.
- Le portail : rien.
- Un fil d'actualité du club (piste C écartée) : pas d'historique des trophées.

## Anti-objectifs

- La page redevient une pile de cartes à ombre, ou un relevé de notes.
- Une bande pleine en bleu opaque (`primary800`) ou une barre colorée : interdit par les conventions. La bande d'équipe est un **fond teinté doux** de la couleur du club, pas un aplat vif.
- Un joueur voit des stats du périmètre Club sans en avoir le droit (le classement d'équipe du club n'est lisible que par qui voit tout le club).
- Des animations qui rejouent à chaque rebuild, au retour d'un écran ou à chaque tirer-pour-rafraîchir, ou qui ignorent « réduire les animations ».
- Un rang adverse affiché sur une correspondance de nom douteuse.

## Contraintes

- Conventions du repo : `ViroScaffold` + `ViroAppBar` avec `fallbackRoute` ; couleurs via `context.viroPalette` (couleur du club en texte → `palette.readableAccent`) ; durées et courbes via `ViroMotion` (nouvelles constantes ajoutées là) ; textes dans `AppCopy` (`app_copy_club_locker.dart` / `app_copy_club.dart`) ; `ViroIcon` + `ViroIcons` ; `ViroPressable` pour les taps ; tuiles dans `lib/widgets/lists/` avec un test widget ; 500 lignes max par fichier ; écrans = composition, calculs dans les providers.
- Dark mode : chaque teinte (bande, filet, barre repliée) passe par la palette.
- Navigation go_router ; le nouvel écran vestiaire est atteignable par route, donc `fallbackRoute` vers la fiche club.
- Pas de N+1 : par équipe de la bande, la page lit un document de stats d'équipe, un document de classement et le flux du prochain match (§2) ; rien par joueur.

## Approches envisagées

- **A · L'équipe en vedette** : carte « Ton équipe » (forme V/N/D, prochain match, effectif) et trophées en une rangée de vignettes. Moins de caractère que B.
- **B · Le maillot de l'équipe (retenue)** : bande aux couleurs du club, trois chiffres de fierté, trophées en « têtes d'affiche ». Choisie par l'utilisateur, en **variante 2** (logo à gauche), qui laisse de la marge pour voir le carrousel sans défiler.
- **C · Le fil du club** : nouvelles du club (matchs, séries, trophées racontés). Le plus vivant, mais il faut un historique des trophées côté serveur ; écartée.

Style retenu : **à plat**. Sections posées sur le fond de page, séparées par un titre de section fort, de l'air et un filet fin ; la bande d'équipe seule porte un fond teinté.

## Conception

### 1. Barre et en-tête

- En haut de page, la barre n'a **pas de titre** (chevron retour seul). Le `onTitleTap` actuel (retour à l'accueil) passe sur le nom de la barre repliée.
- En-tête : logo du club 52-54 pt (photo, sinon initiales sur la couleur du club, comme `ClubShowcaseHeader` aujourd'hui) à gauche ; à droite, nom du club (gros, gras) et ligne « 2026-2027 · 184 membres · 11 équipes ». Les **pastilles de casquette disparaissent** (le rôle est implicite dans « Ton équipe » ; le menu reste filtré par les droits). Le `ClubAudienceSwitcher` des parents reste sous l'en-tête.
- Repli : quand l'en-tête a quitté l'écran (seuil ≈ sa hauteur), la barre passe en fond opaque avec un filet bas `palette` (bordure), et un **mini-logo (24 pt) + nom** apparaît en fondu et glisse de 6 pt vers le haut. Retour en haut → l'inverse. Le corps n'est pas réellement sous la barre (pas d'`extendBodyBehindAppBar`) : c'est la barre transparente (`forceMaterialTransparency`) posée sur le même décor qui laisse voir le contenu défiler « dessous ». Une fois opaque, plus rien ne se voit.
- Fond de la barre repliée : **le fond effectif de `ViroScaffold`**, y compris sa teinte d'échéance de cotisation (`FeeDeadlineBackground`), pour ne pas créer une bande de couleur différente. Elle masque les formes décoratives derrière elle, ce qui est voulu. *(appel du concepteur)*
- Implémentation laissée au constructeur, sous contrainte : rester sur `ViroAppBar` (lui ajouter un mode « repliable » piloté par un `ScrollController` ou une notification de défilement, avec un fond opaque optionnel) plutôt qu'un `SliverAppBar` brut. Les autres écrans ne changent pas de comportement.

### 2. Bande « Ton équipe »

Fond : couleur du club très atténuée (même recette que les fonds doux du vestiaire, `LockerTrophyDisplay.softBackground` ou équivalent palette), pleine largeur, sans ombre ni coins de carte.

- **Ligne 1** : nom de l'équipe (gras) + pastille de rang « 3e ▲1 » : rang au classement fédéral et places gagnées / perdues depuis la semaine précédente (`PoolStandingRow.rank` et `rankMovement`, via `teams/{teamId}/federation/standings` et `federation.teamKey`, comme le carrousel). Flèche verte vers le haut, rouge vers le bas, rien si 0 ou inconnu. Pas de classement → pas de pastille.
- **Ligne 2, trois chiffres centrés** (colonnes réparties sur la largeur, chiffre en gros dans la couleur lisible du club, libellé sur deux lignes dessous) :
  1. **victoires de suite** : série en cours sur les matchs notés **de la saison** ; affiché seulement si elle vaut au moins 1 (une série à 0 ou une équipe sans match noté → chiffre masqué) *(appel du concepteur)* ;
  2. **% de présence** de l'équipe sur 30 jours ;
  3. **joueurs** (taille de l'effectif, `teams.playerIds` sans les sparrings ; ne pas réutiliser le trophée `tribe`, qui compte les sparrings).
  Avec un chiffre masqué, les deux restants se centrent.
  *Écart avec la maquette* : la maquette affichait « 2e du club en présence ». Ce classement vient du document `lockerStats/_club`, lisible seulement par qui voit tout le club ; un joueur n'y a pas accès. On affiche donc le **taux de présence de l'équipe**. *(appel du concepteur)*
- **Ligne 3, prochain match** sous un filet fin teinté : « Sam 15h · vs Chaville · 6e ▼2 ». Prochain événement `match` non annulé de l'équipe (domicile ou extérieur). Le carrousel ne lit que 8 jours de matchs à domicile : il faut donc **un flux de plus**, le prochain match de l'équipe (une requête `limit(1)` par équipe de la bande, ou les providers d'événements à venir du planning, avec leur variante parent limitée aux équipes des enfants). *(appel du concepteur, mécanique laissée au constructeur)* Rang adverse : `opponentRow` existant (normalisation des noms ; pas de correspondance sûre → rien). Pas de match à venir → ligne masquée. Tap → `PlanningEventDetailSheet` du match.
- **Source des chiffres d'équipe** :
  - **présence** : calculée côté client à partir du document d'équipe déjà lu (`lockerStats/{teamId}.players`, somme des `yes` / `convoked` sans les coachs, même formule que le trophée `teamPresence`). Rien à déployer.
  - **série de victoires** : nouveau champ `summary.winStreak` du document d'équipe (`lockerStats/{teamId}`, lisible par l'équipe), écrit par la Function du vestiaire. Le calcul actuel (`lockerClubStats.ts`) ne regarde que les 30 jours de la fenêtre : il faut une requête de plus sur les matchs notés de la saison de l'équipe. Champ absent quand aucun match n'est noté. Tant que la Function n'est pas redéployée, le chiffre est masqué. *(appel du concepteur)*
- **Plusieurs équipes** (joueur ou coach) : la bande **se fait glisser horizontalement** (une page par équipe), avec des points sous la bande. L'ordre est celui des périmètres d'équipe du vestiaire (équipes jouées, puis coachées). Les têtes d'affiche et « Ta saison » suivent l'équipe affichée. Une seule équipe → ni glissement ni points.
- **État de l'équipe affichée** : un état propre à la page (index de la bande), **distinct** de `selectedLockerScopeIdProvider`. Ouvrir l'écran vestiaire depuis la page écrit l'équipe affichée dans `selectedLockerScopeIdProvider` ; les choix faits dans le vestiaire (dont la puce « Club ») ne reviennent pas sur la page. La bande, les têtes d'affiche et « Ta saison » restent ainsi toujours d'accord. *(appel du concepteur)*
- **Sans équipe** (admin ou membre sans équipe) : pas de bande. Admin qui voit tout le club : les têtes d'affiche viennent du périmètre Club ; un trophée tenu par une équipe (`teamPresence`, `teamWinStreak`, `tribe`) s'affiche en avatar d'équipe (initiales sur le ton de sa catégorie, `TeamCategoryTone`), avec le nom de l'équipe à la place du prénom. *(appel du concepteur)* Membre sans équipe ni droit : les têtes d'affiche sont remplacées par l'état vide actuel du vestiaire, en une ligne.
- **Parent avec enfant sélectionné** : la bande montre les équipes de l'enfant ; « Ta saison » devient « Sa saison, <prénom> » (texte existant).

### 3. Les têtes d'affiche

- Titre « Les têtes d'affiche » + « Tout voir › » (écran vestiaire).
- Quatre avatars ronds de 40-44 pt, cerclés d'un anneau dégradé (couleur du club → or), prénom dessous, nom court du trophée en petit (« Métronome », « Éclair »…).
- Choix des 4 : premier détenteur classé des trophées du périmètre, dans l'ordre de la liste actuelle du vestiaire (`view.podium` d'abord, puis `view.trophies`), en sautant les trophées sans détenteur et l'état « Rejoins la course ». **Les trophées piquants (fantôme, retardataire, roi du banc) passent en fin de liste**, et seulement si le coach les a activés pour l'équipe (décision utilisateur) : ils n'entrent dans les quatre que s'il manque des trophées « de fierté ». L'ordre de la liste dans l'écran vestiaire, lui, ne change pas. Moins de 4 → autant d'avatars, alignés à gauche.
- Tap sur un avatar → même action qu'un tap sur la tuile du trophée aujourd'hui (feuille de classement, feuille du doigt d'or, opt-in d'usage), via la logique `onTrophyTap` actuelle extraite pour être partagée entre la page et l'écran vestiaire.
- Nouveau widget `LockerHeadlinerAvatar` (+ test widget). L'avatar réutilise `LockerAvatar`.

### 4. Carrousel « À domicile cette semaine »

Inchangé dans son contenu (`ClubHomeMatchesCarousel`, cartes `ClubHomeMatchCard`), mais passé au style à plat : cartes avec un filet fin, sans ombre. Ses rangs et flèches existants restent. Il arrive en 3e bloc.

### 5. Ta saison

Titre « Ta saison » + « Détail › » (écran vestiaire). Deux lignes en `lib/widgets/lists/` : « 92 % de présence · 4e de l'équipe » (`LockerCardData.presencePercent`, `rank`), « Série de 6 · record : 9 » (`streak`, `bestStreak`). Seulement si le périmètre affiché a une carte (`showsCard`) ; sinon la section est masquée.

### 6. Écran vestiaire

- Nouvelle route `/club/:clubId/locker` (`AppRoutes.clubLocker`), écran `ClubLockerScreen` : `ViroScaffold` + `ViroAppBar` (« Le vestiaire », `fallbackRoute` fiche club), contenu = l'actuelle `ClubLockerSection` sans sa carte englobante, en style à plat.
- Ouvert depuis « Tout voir » ou « Détail », il **présélectionne le périmètre de l'équipe affichée** dans la bande (`selectedLockerScopeIdProvider` est déjà par club, donc partagé).
- Entrée « Le vestiaire » ajoutée au menu (section Moi), pour y accéder sans passer par la page.
- L'analytics existant (`trackLockerScopeChanged`, `trackLockerTrophyOpened`) est conservé ; ajouter la source (`page` / `locker_screen`) seulement si c'est trivial, sinon rien. *(appel du concepteur)*

### 7. Animations

Toutes les durées et courbes dans `ViroMotion`. Si `MediaQuery.disableAnimations` est vrai : tout s'affiche directement à l'état final.

| Moment | Animation |
|---|---|
| Arrivée sur la page (première construction avec données) | Chaque bloc (en-tête, bande, têtes d'affiche, carrousel, ta saison) monte de 12 pt en fondu, ≈ 450 ms, `ViroMotion.enter`, décalage 70 ms entre blocs. **Une seule fois** par ouverture d'écran, pas au rafraîchissement ni au retour. |
| Chiffres de la bande | Comptent de 0 à leur valeur, ≈ 700 ms, ease-out, après ≈ 180 ms. Rejoué quand on glisse vers une autre équipe. |
| Têtes d'affiche | Chaque avatar apparaît avec un léger rebond (échelle 0,6 → 1, `ViroMotion.emphasis`, décalage 60 ms), puis un reflet fait une fois le tour de l'anneau (même esprit que `ViroMotion.rankShine`). |
| Flèches de rang | Une fois à l'arrivée : la flèche monte (▲) ou descend (▼) de 5 pt en fondu. |
| Défilement | Repli de l'en-tête (§1) : fondu et glissement du mini-logo + nom, bascule du fond et du filet, ≈ `ViroMotion.standard`. |
| Appui | Avatars et cartes : `ViroPressable` (échelle `pressScale`). |

### 8. Ce qui disparaît de la page

`ClubSectionCard` autour de chaque section, `ClubShowcaseHeader` centré et ses pastilles (`ClubShowcaseRolePill`, `clubShowcasePillsProvider`) si plus rien ne s'en sert, la `ClubLockerSection` en ligne (déplacée sur l'écran vestiaire). Les widgets et providers qui ne servent plus nulle part sont supprimés avec leurs tests.

### 9. Tests

- Tests widget : `LockerHeadlinerAvatar`, lignes « Ta saison », bande d'équipe (rang présent / absent, flèche haut / bas / aucune, chiffre masqué → recentrage, plusieurs équipes → points), sélection des 4 têtes d'affiche (piquants coupés ; piquants activés → après tous les autres ; « Rejoins la course » sauté ; moins de 4 ; périmètre Club avec trophées d'équipe).
- Écran : `club_detail_screen_test` mis à jour (nom du club une seule fois à l'arrivée, barre repliée après défilement, « Tout voir » ouvre l'écran vestiaire sur la bonne équipe) ; `locker_view_test` déplacé vers l'écran vestiaire.
- Animations : avec `disableAnimations`, l'état final est affiché directement ; l'arrivée ne rejoue pas après un rafraîchissement.
- Functions : test du bloc `summary` du document d'équipe ; règles : le document d'équipe reste lisible par l'équipe seule (`rules-tests/locker_stats.test.mjs`).
- Vérification visuelle : carrousel visible sans défiler sur un écran 375 × 812, clair et sombre.

## Laissé au constructeur

- Mécanique exacte du repli de `ViroAppBar` (contrôleur de défilement ou notification), sans changer les autres écrans.
- Découpage des fichiers (bande, têtes d'affiche, ta saison) et nommage, dans `lib/features/club/widgets/` et `lib/widgets/lists/`.
- Teinte exacte de la bande et de l'anneau en clair et en sombre, tant qu'elle passe par la palette et reste un fond doux.
- Libellés précis dans `AppCopy`, en voix « pote de vestiaire ».
