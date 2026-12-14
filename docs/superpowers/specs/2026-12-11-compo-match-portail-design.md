# Compo de match sur le portail — conception

Date : 2026-12-11 · Statut : à valider (relu par un builder, questions tranchées)

## Intention

Ramener le portail au niveau de l'app : la compo de match (spec produit
`docs/specs/viroteam_v2_match_lineup_spec.md`, livrée dans l'app du 9 au
11/12) n'existe que dans l'app. Un coach doit pouvoir préparer et comparer
ses compos sur grand écran, avec les **mêmes données** que l'app : ce qu'il
soumet sur le portail se voit dans l'app et inversement.

La conception d'origine (`2026-12-09-compo-match-volley-design.md`) excluait
le portail ; décision levée le 11/12 par l'utilisateur.

## Objectifs

Parité fonctionnelle avec l'app, telle que décrite dans la spec produit :

- Bouton coach **« Compos »** dans le détail d'un match (même place et même
  condition que « Préparer la séance » pour un entraînement) → page dédiée.
- Une **proposition par coach** ; onglets « Toi » + collègues (dès 2 coachs
  avec compte), marques d'état (coche soumise, rond gris, point orange
  « modifiée depuis la soumission »), lecture seule de l'onglet d'un collègue
  avec date de soumission, « Partir de cette compo » (confirmation si mon
  brouillon a des changements non soumis), état vide « Pas encore soumise ».
- Brouillon local (perdu en quittant la page, comme l'app), « Soumettre ma
  compo » / « Mettre à jour ma compo » (grisé sans changement), compo vide
  soumissible, gomme avec confirmation et « Effacer, ne plus demander »
  (mémorisé dans `localStorage`, équivalent de `LineupPreferenceService`).
- **Compos enregistrées de l'équipe** : enregistrer sous un nom (1 à 40
  caractères, `nameKey` pour détecter un nom pris → proposer d'écraser),
  liste, charger, supprimer avec confirmation. **Présentation comme l'app**
  (décision utilisateur) : mini-terrain par compo (même dessin que le
  terrain, en réduit, selon la formation) et alertes « X non dispo /
  Y non confirmés » face au match en cours (`buildSavedLineupTileData`,
  `lineupWarnings`).
- **Terrains et formations de tous les sports** de l'app : volley (6 zones
  + libéro), foot à 11 / 8 / 5 avec toutes les formations, rugby XV et à 7,
  hand 1 ou 2 pivots, basket 3-2 / 4-1. Pastille de formation ; changer de
  formation garde chaque joueur sur son numéro de case et renvoie au banc
  ceux dont la case disparaît (message).
- Placement **au clic** (sélection puis case ; échange titulaire ↔
  titulaire ou remplaçant ↔ titulaire ; « Au banc ») et **au glisser-
  déposer à la souris** (case survolée grossie ; titulaire déposé sur un
  remplaçant → échange, sauf absent).
- Jeton : initiales / nom abrégé, poste abrégé sous le jeton (nom complet au
  lecteur d'écran), point de réponse à la convocation (vert présent, orange
  peut-être, gris sans réponse), absent grisé. Libéro écarté hors volley.

## Non-objectifs

- Espace famille, joueurs, parents : rien (coachs uniquement).
- Admin non coach : **pas d'accès** sur le portail, même si les règles lui
  permettent de lire (décision utilisateur : comme l'app).
- Pas de nouvelle callable, pas de changement de règles Firestore, de
  modèle de données ou de Functions.
- Hors périmètre déjà exclu par la spec produit : formations libres, rugby à
  10, basket 3x3, notification aux collègues.

## Anti-objectifs

- Une compo soumise depuis le portail ne se relit pas correctement dans
  l'app (ou l'inverse) : clés de case, `formation`, `liberoId`, champs de la
  bibliothèque doivent être **identiques** à l'app.
- Un parent / joueur / admin non coach atteint la page ou ses données.
- Les identifiants de formation, postes ou libellés divergent de l'app au fil
  du temps sans qu'un test le signale.

## Approches

1. **Page dédiée `/lineup?event=…&team=…` + logique portée en TypeScript,
   lecture / écriture Firestore client** — *retenue*. Même schéma que la page
   Séances (lien `prepareHref` depuis le détail du planning, module de
   `DashboardModulePanels`). Les règles autorisent déjà le coach ; la logique
   pure (placement, formations) se traduit presque ligne à ligne, avec des
   tests calqués sur ceux de l'app.
2. **Panneau / modale dans la page Planning** — écartée : le terrain plein
   format + banc latéral demandent toute la largeur, et un lien profond vers
   une compo serait plus compliqué.
3. **Callables partagées app / portail** — écartée : l'app écrit en direct,
   aucun besoin multi-documents ; doubler les chemins d'écriture créerait des
   écarts.

Mise en page choisie (utilisateur) : **banc « Disponibles » toujours visible
à côté du terrain**, pas de tiroir FUT sur grand écran. Sous 768 px (téléphone
sur le portail), le banc passe sous le terrain (pas de tiroir non plus — appel
du builder, voir plus bas).

## Données (inchangées, rappel)

- Propositions : `clubs/{clubId}/events/{eventId}/matchLineups/{teamId}/coachProposals/{coachUid}`
  — `slots` (map `"1".."N"` → memberId, N ≤ 15), `liberoId`, `formation`
  (`null` au volley ou = formation par défaut), `sourceLineupId`,
  `sourceLineupName`, `updatedBy`, `updatedAt` (serverTimestamp). Écriture
  `setDoc` **sans merge**.
- Bibliothèque : `clubs/{clubId}/teams/{teamId}/lineups/{lineupId}` — `name`,
  `nameKey`, `slots`, `liberoId`, `formation`, `createdBy`, `updatedBy`,
  `createdAt`, `updatedAt`. Reprendre exactement les champs écrits par
  `lib/services/lineup/match_lineup_service.dart` (source de vérité).
- Base Firestore : celle du portail (`NEXT_PUBLIC_FIRESTORE_DATABASE_ID`).
- Clés membre : ids de fiche (`members/{id}`), jamais de repli
  `accountUid ?? memberId` (garde-fou `memberKeyUsage.test.ts`).

## Accès

- Bouton « Compos » visible si l'événement est un match **d'une seule
  équipe**, sport du club pris en charge (`lineupSportFor`), et
  l'utilisateur est coach de cette équipe (`coachTeamIds`). Même calcul que
  l'app ; dans le planning du bureau **et** dans Mon planning (appel du
  builder : un coach consulte souvent son planning perso).
- La page refait la vérification (lien profond) et affiche un état
  d'erreur / accès refusé sinon. Admin non coach : refusé.
- **Pas de feature flag portail** (décision utilisateur). La compo n'est
  encore dans aucun tag (ni app, ni `firestore-v*` : les règles
  `coachProposals` / `lineups` ne sont pas en prod). Ordre de déploiement
  imposé : règles (`firestore-v*`) → app (`v*`) → portail (`portal-v*`).
  À rappeler dans `portal/CHANGELOG.md` et dans le résumé de livraison.
- **Seul point d'entrée : le bouton « Compos » du détail d'un match**
  (décision utilisateur). Pas d'entrée de sidebar ni de liste des prochains
  matchs. La route `/lineup` doit tout de même être autorisée aux coachs
  partout où le portail filtre les routes (`bureauPermissions.ts`,
  `postAuthRedirect.ts`, `DashboardModulePanels` si la page y est montée).
- Matchs annulés : pas de bouton (comme l'app).

## Correspondance app → portail

| App (source de vérité) | Portail |
|---|---|
| `lib/models/match_lineup.dart` | `src/lib/lineup/lineupTypes.ts` (+ parse / sérialisation) |
| `lib/services/lineup/lineup_logic.dart` | `src/lib/lineup/lineupLogic.ts` |
| `lib/services/lineup/lineup_formations.dart` | `src/lib/lineup/lineupFormations.ts` (mêmes ids, postes, coordonnées) |
| `lib/services/lineup/match_lineup_service.dart`, `lineup_paths.dart` | `src/lib/firebase/lineupService.ts` |
| `lib/features/lineup/providers/match_lineup_providers.dart` (contrôleur : brouillon, onglets, dirty, partir de…) | hook `useMatchLineup` + reducer pur testé |
| `lib/copy/app_copy_lineup.dart` | `src/lib/copy/lineupCopy.ts` (mêmes textes, voix portail tolérée mais tutoiement conservé) |
| `lineup_pitch_painter.dart`, `lineup_court.dart`, `lineup_pitch.dart` | composants SVG `src/components/lineup/` |
| `lineup_bench*.dart`, `lineup_player_chip.dart`, `lineup_coach_tabs.dart`, `lineup_save_sheet.dart`, `lineup_saved_sheet.dart`, `lineup_formation_sheet.dart` | composants `src/components/lineup/` (dialogs via `useDialogA11y`) |
| tests `test/services/lineup/*`, `test/models/match_lineup_test.dart`, `match_lineup_controller_test.dart` | tests vitest équivalents |

Garde-fou de parité : un test vitest compare la liste des formations
(ids, nombre de postes, abréviations) à une extraction de
`lineup_formations.dart` (lecture du fichier Dart, comme les tests de parité
existants du catalogue de droits) — appel du builder sur la technique exacte.

## Conventions portail à respecter

- `PortalShell`, `PageHeader`, primitives `src/components/ui/`, tokens de
  `globals.css` uniquement (couleurs de terrain via des variables `--lineup-*`
  à ajouter, clair et sombre), pas de hex dans les CSS des composants.
- Badges via `StatusBadge` / `CountBadge` ; dialogs `useDialogA11y` ; pas de
  `window.confirm`.
- A11y : terrain décrit au lecteur d'écran (comme `lineup_semantics_test`),
  jetons et cases atteignables au clavier (le clic/Entrée fait le placement ;
  le glisser n'est qu'un raccourci).
- Glisser-déposer : Pointer Events maison (comme `WhiteboardEditor`), pas de
  nouvelle dépendance.
- `portal/CHANGELOG.md` `[Unreleased]`, et `CHANGELOG.md` racine si utile ;
  mettre à jour la spec produit (section « Portail ») et le
  `2026-12-09-compo-match-volley-design.md` (non-objectif levé).

## Laissé au builder

Appels déjà faits par Claude (à vérifier par l'utilisateur) :

- Bouton « Compos » aussi dans Mon planning, pas seulement dans le planning
  du bureau.
- Valeur de `formation` à l'écriture : exactement comme l'app (`null` au
  volley ou si c'est la formation par défaut).
- Test de parité des formations : lecture du fichier Dart par vitest.

Reste ouvert :

- Découpage exact des composants et du CSS ; tailles du terrain.
- Comportement sous 768 px (banc sous le terrain, glisser possible ou clic
  seul).
- Rafraîchissement temps réel (`onSnapshot`) des propositions des collègues
  et de la bibliothèque : souhaité, comme l'app.
- Comportement si la page est quittée avec un brouillon non soumis : comme
  l'app (perdu) ; un avertissement `beforeunload` est permis.
