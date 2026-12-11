# Compo de match (volley) — spec

Écran **Compo**, ouvert depuis la fiche d'un match par le bouton « Compos ».
Réservé aux coachs de l'équipe du match (`teams.coachIds`), sur un match d'une
seule équipe, club de volley seulement (`isVolleyballSport`), derrière
`FeatureFlags.matchLineupLive`.

## Principe : une proposition par coach

- Chaque coach compose **sa** compo : 6 zones (avant 4-3-2, arrière 5-6-1) et un
  libéro, à partir des convoqués du match.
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

## Données

`clubs/{clubId}/events/{eventId}/matchLineups/{teamId}/coachProposals/{coachUid}`

| Champ | Type | Rôle |
|-------|------|------|
| `slots` | map `"1".."6"` → memberId | titulaires par zone |
| `liberoId` | string \| null | libéro |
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

## Hors périmètre

- Autres sports (hand, basket, foot, rugby) : le modèle 6 zones + libéro est
  propre au volley.
- Compo visible des joueurs, notification aux collègues à la soumission.
