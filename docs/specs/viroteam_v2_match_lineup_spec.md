# Compo de match (sports collectifs) — spec

Écran **Compo**, ouvert depuis la fiche d'un match par le bouton « Compos ».
Réservé aux coachs de l'équipe du match (`teams.coachIds`), sur un match d'une
seule équipe, club de volley, foot, rugby, hand ou basket (`lineupSportFor`,
`lib/services/lineup/lineup_formations.dart`), derrière
`FeatureFlags.matchLineupLive`.

## Principe : une proposition par coach

- Chaque coach compose **sa** compo à partir des convoqués du match : au volley
  6 zones (avant 4-3-2, arrière 5-6-1) et un libéro ; ailleurs, les postes de
  la formation choisie (voir « Terrain par sport »).
- **Aucune compo ne fait foi** pour le match : les propositions servent à se
  comparer entre coachs. Il n'y a ni « compo officielle » ni validation finale.
- Tant qu'un coach ne soumet pas, ses placements restent **locaux** (brouillon sur
  son téléphone, perdu en quittant l'écran) ; ses collègues ne voient que la
  dernière version **soumise**.

## Onglets des coachs

Affichés au-dessus du terrain dès que l'équipe a au moins deux coachs avec un
compte.

| Onglet | Ordre | Marque d'état |
|--------|-------|---------------|
| « Toi » | toujours en premier, même si on n'est pas dans `coachIds` | coche verte si soumise, rond gris sinon, **point orange** si modifiée depuis la dernière soumission |
| Collègue | trié par prénom | coche verte si soumise, rond gris sinon |

- Un coach sans compte (fiche pré-inscrite) n'a pas d'onglet : il ne peut pas
  soumettre.
- Un ancien coach qui avait soumis n'a plus d'onglet (sa proposition reste en
  base, invisible).

### Mon onglet

Terrain éditable, banc « Disponibles », compos enregistrées et Enregistrer.
Bouton principal : « Soumettre ma compo », puis « Mettre à jour ma compo »
(grisé tant que rien n'a changé depuis la dernière soumission). Une compo vide
peut être soumise. Une gomme discrète (en-tête) vide le terrain après
confirmation ; « Effacer, ne plus demander » mémorise le choix sur l'appareil
(`LineupPreferenceService`). Effacer ne soumet rien.

Placement au tap : sélectionner un joueur puis une case vide l'y place ; puis
un titulaire → échange (deux titulaires échangent leurs places, un remplaçant
prend la place du titulaire qui retourne au banc) ; « Au banc » (en-tête du
banc, titulaire sélectionné) le sort. Même chose au glisser-déposer : direct
sur le terrain (la case survolée grossit), appui long depuis le banc qui défile.

Sur chaque jeton, un point indique la réponse à la convocation : vert
(présent), orange (peut-être), gris (sans réponse) ; un absent est grisé.

### Onglet d'un collègue

- Terrain en **lecture seule** (ni tap ni glisser-déposer), date de soumission
  sous le titre, pas de banc ni d'actions d'enregistrement.
- Bouton « Partir de cette compo » : copie sa proposition dans mon onglet
  (joueurs non convoqués écartés, cases laissées vides annoncées), m'y ramène,
  marquée modifiée et non soumise. Si mon brouillon a des changements non
  soumis, une confirmation précède le remplacement.
- Sans proposition : état vide « Pas encore soumise », sans badge ni bouton.

## Terrain par sport

| Sport | Formations (la 1ʳᵉ par défaut) | Terrain |
|-------|-------------------------------|---------|
| Volley | — | demi-terrain à zones + libéro, banc dessous |
| Foot | à 11 : 4-3-3 (classique, défensif, offensif), 4-4-2 (à plat, losange), 4-4-1-1, 4-1-4-1, 4-5-1, 4-2-3-1, 4-3-2-1, 4-3-1-2, 4-2-2-2, 4-2-4, 3-4-3, 3-4-1-2, 3-4-2-1, 3-5-2, 5-3-2, 5-4-1, 5-2-3 ; à 8 : 3-3-1, 3-2-2, 2-3-2, 3-1-2-1 ; à 5 : 1-2-1, 2-2, 2-1-1, 1-1-2 | terrain entier, but adverse en haut ; l'effectif n'est rappelé dans la feuille que s'il diffère de 11 |
| Rugby | XV, à 7 | pack en haut, arrière en bas ; le numéro sert de poste |
| Hand | à 7 : 1 pivot (GB, ailiers, arrières, demi-centre, pivot) ou 2 pivots | terrain entier |
| Basket | à 5 : 3 extérieurs · 2 intérieurs ou 4 extérieurs · 1 intérieur | terrain entier |

- Pastille de formation en haut à gauche du terrain (si le sport en propose
  plusieurs) : changer de formation garde chaque joueur sur son numéro de case ;
  ceux dont la case disparaît (foot à 11 → à 8) retournent au banc (message).
- Sous chaque jeton, le poste en abrégé (`BU`, `DC`, `10`…) ; nom complet du
  poste au lecteur d'écran.
- **Jusqu'à 8 titulaires** : terrain + banc « Disponibles » dessous, comme au
  volley.
- **Au-delà de 8 titulaires** (foot à 11, XV) : terrain plein écran, banc en
  tiroir façon FUT ouvert par le bouton flottant « Banc » (bas gauche, compteur) :
  - sélectionner un remplaçant, ou commencer à le glisser, referme le tiroir ;
    un bandeau « Touche un poste pour placer X » (avec annulation) reste
    affiché tant qu'il est sélectionné ;
  - glisser un titulaire sur « Banc » ouvre le tiroir : le déposer sur un
    remplaçant les échange, ailleurs dans le tiroir le renvoie au banc ;
  - tout placement referme le tiroir ; un tap sur le terrain voilé aussi.
- Partout : un titulaire déposé sur un remplaçant du banc l'échange (sauf
  absent).

## Données

`clubs/{clubId}/events/{eventId}/matchLineups/{teamId}/coachProposals/{coachUid}`

| Champ | Type | Rôle |
|-------|------|------|
| `slots` | map `"1".."N"` → memberId (N ≤ 15) | titulaires par zone / poste |
| `liberoId` | string \| null | libéro (volley) |
| `formation` | string \| null | formation (`foot11_433`…), `null` au volley ou = formation par défaut |
| `sourceLineupId`, `sourceLineupName` | string \| null | compo enregistrée d'origine |
| `updatedBy` | uid | auteur (= id du document) |
| `updatedAt` | timestamp serveur | date de soumission |

Écriture par remplacement complet (`set` sans merge). Le document parent
`matchLineups/{teamId}` n'existe pas (document fantôme).

L'ancien document unique `matchLineups/{teamId}` (écrasé par le dernier coach)
n'a jamais été publié ; il n'est plus lu ni autorisé.

## Règles Firestore

- Lecture : admin du club, ou coach de `teamId` si l'événement est un match dont
  `teamIds` contient `teamId`.
- Écriture (création, mise à jour, suppression) : même condition de coach **et**
  `request.auth.uid == coachUid` — un coach n'écrit jamais la proposition d'un
  collègue ; l'admin non coach n'écrit pas.
- Scénarios rejoués dans `rules-tests/` (« compo de match : chaque coach soumet sa
  proposition… »).

## Re-clé d'une fiche

À la liaison d'une fiche pré-inscrite, `functions/src/memberRekey.ts` remplace
l'ancien memberId par l'uid dans `slots` / `liberoId` des propositions de tous
les matchs du club (parents déduits des `teamIds` de chaque match).

## Portail

La compo existe aussi sur le portail (conception : `docs/superpowers/specs/2026-12-11-compo-match-portail-design.md`).

- Page `/lineup?event=…&team=…`, ouverte par le bouton « Compos » du détail d'un
  match d'une seule équipe, sport géré (planning du bureau et Mon planning).
  Coachs de l'équipe uniquement :
  un admin non coach est refusé. Pas d'entrée de sidebar, pas de feature flag.
- Mêmes données Firestore que l'app (propositions par coach, bibliothèque de
  l'équipe) ; match suivi en direct ; brouillon perdu en quittant la page, comme
  dans l'app.
- Banc toujours visible à droite du terrain (sous le terrain sous 768 px), sans
  tiroir ; clic et glisser-déposer à la souris.
- Bibliothèque avec mini-terrain et alertes « X non dispo / Y non confirmés ».
- Déploiement : `firestore-v*` → app `v*` → `portal-v*`.

## Hors périmètre

- Formations libres (déplacer un poste à la main), rugby à 10, basket 3x3.
- Compo visible des joueurs, notification aux collègues à la soumission.
