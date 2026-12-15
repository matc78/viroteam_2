# Compo de match (titulaires volley) — conception

Date : 2026-12-09 · Statut : à valider

## Intention

Retour d'un coach d'une équipe de volley : il veut **préparer son six de départ (et son libéro) pour un match**, directement dans l'app, et **réutiliser** les compos qui reviennent souvent. Aujourd'hui il n'a que le tableau blanc d'entraînement, qui n'est ni lié au match ni réutilisable.

Ce qui compte : rapide à faire au bord du terrain, instinctif (glisser-déposer), et réutilisable d'un match à l'autre.

## Objectifs

- Sur la fiche d'un match, un bouton coach **« Titulaires »** ouvre un écran de composition.
- Demi-terrain de volley (même dessin que le tableau d'entraînement : carré 9 × 9, filet en haut, ligne des 3 m, fond orange léger) avec **6 cases numérotées par zone** (4-3-2 devant, 5-6-1 derrière) + **une case Libéro** hors terrain.
- Les joueurs disponibles sont glissés depuis un banc vers une case ; on peut aussi taper un joueur puis taper une case.
- **Enregistrer** la compo courante sous un **nom choisi par le coach**.
- **Compos enregistrées** : bouton qui ouvre la liste, taper une compo la charge sur le terrain ; chaque compo se **supprime** (corbeille + confirmation).
- **Valider pour ce match** : fixe la compo du match, indépendamment de la bibliothèque.

## Non-objectifs

- Visible par les joueurs ou les parents : **non**, coachs uniquement (décision utilisateur).
- Notification, push, annonce liée à la compo : non.
- Postes (passeur, pointu…), rotations, remplaçants, système de jeu : non (proposition B écartée pour l'instant).
- Autres sports que le volley : non (la liste est pensée pour tenir plus de joueurs, voir « Initiales », mais seul le volley a un terrain).
- Portail web : non à l'origine (app seulement) ; **levé le 11/12**, voir `2026-12-11-compo-match-portail-design.md`.

## Anti-objectifs (échec même si « ça marche »)

- Un joueur ou un parent peut lire une compo (Firestore ou UI).
- Un joueur disparaît des compos le jour où il crée son compte (re-clé des fiches oubliée).
- Le coach doit passer par trois écrans pour poser son six.

## Approches considérées

1. **Deux sous-collections protégées par les règles Firestore** — *retenue*. Même modèle que la préparation d'entraînement (`trainingPlans`) : écriture directe par le client, chaque action touche un seul document, pas de droit croisé → pas de callable selon les conventions. Mises à jour instantanées.
2. **Même stockage, écritures par callables** — écartée : double fonction prod/dev, plus lent, aucun besoin multi-documents.
3. **Bibliothèque par coach (`users/{uid}/lineups`)** — écartée : deux coachs d'une même équipe ne partageraient pas leurs compos.

Contrainte qui a guidé le choix : `teams/{teamId}` est lisible par tout le club, donc impossible d'y stocker les compos.

## Données

### Bibliothèque de l'équipe : `clubs/{clubId}/teams/{teamId}/lineups/{lineupId}`

| Champ | Type | Note |
|---|---|---|
| `name` | string | 1 à 40 caractères, nom choisi par le coach |
| `nameKey` | string | `name` normalisé (minuscule, sans espaces superflus) : détecte un nom déjà pris |
| `slots` | map | `{"1": memberId, …, "6": memberId}` (zones), clés absentes = case vide |
| `liberoId` | string? | |
| `createdBy`, `updatedBy` | string | uid |
| `createdAt`, `updatedAt` | timestamp | tri de la liste (plus récente en haut) |

Un même `memberId` n'apparaît qu'une fois (6 cases + libéro), garanti par l'UI.

### Compo du match : `clubs/{clubId}/events/{eventId}/matchLineups/{teamId}`

Mêmes champs `slots`, `liberoId`, `updatedBy`, `updatedAt`, plus `sourceLineupId?` / `sourceLineupName?` (affiche « Basée sur « … » »). Clé = l'équipe, pour rester juste si un match a un jour plusieurs équipes.

Noms de collections → `ProjectConfig` ; champs → `firestore_fields.dart`.

### Règles Firestore

- `teams/{teamId}/lineups/{id}` : lecture et écriture si **coach de cette équipe** (`coachesAny(clubId, [teamId])`) ; lecture aussi pour `can(clubId, 'admin')`. Rien pour joueurs et parents.
- `events/{eventId}/matchLineups/{teamId}` : lecture / écriture si coach de `teamId` **et** `teamId` ∈ `teamIds` de l'événement **et** événement de type `match` ; lecture admin. Comme pour `trainingPlans`, les droits se lisent sur l'événement parent (un `get()`).
- Scénarios dans `rules-tests/` : coach OK, coach d'une autre équipe refusé, joueur refusé, parent refusé, admin en lecture seule, type ≠ match refusé.

### Re-clé des fiches (`functions/src/memberRekey.ts`)

À la liaison d'une fiche pré-inscrite, remplacer l'ancien id par l'uid dans `slots` et `liberoId` :
- des `lineups` de **toutes les équipes du club** (pas seulement celles où l'ancien id figure encore : une relance du re-clé après conversion des équipes, ou un joueur sorti puis réintégré, laisserait sinon des compos non converties) ;
- des `matchLineups` des événements du club.

Le calcul du patch d'une compo est une **fonction pure** testée à part (comme `memberRekeyPlan.test.ts`, `node --test` sans émulateur), branchée dans `rewriteMemberReferences` ; compléter le compteur du rapport et la reprise (`memberRekeyResume.ts`). Garde-fous `memberKeyUsage` à respecter.

## Écran

Route go_router dédiée (ex. `/events/:eventId/lineup`), atteignable seulement depuis la fiche du match ; `fallbackRoute` sur `ViroScaffold`/`ViroAppBar`.

**Bouton d'entrée** dans la grille d'actions staff de `planning_event_detail_sheet.dart`, visible si : type `match`, non annulé, exactement une équipe, pas `allTeams`, sport du club = volley, et l'utilisateur coache cette équipe (`ClubAccess.coachesTeam(teamId)`, existant ; aucune comparaison de rôle). Sport : `club.sport` vaut `"Volleyball"` (`ClubSports.all`) — comparer une valeur normalisée comme `teamCategoriesForSport`. Feature flag `FeatureFlags.matchLineupLive`.

**Haut** : titre « Titulaires », match + date, compteur `n/6 (+ libéro)` en `ViroStatusBadge` (vert à 6/6). Bouton « Compos enregistrées » (avec `ViroCountBadge`) + bouton icône Enregistrer (tooltip). Sous-titre « Basée sur « nom » » quand une compo a été chargée.

**Terrain** : réutiliser le dessin du demi-terrain de `WhiteboardPainter` (extraire le tracé du court si besoin, sans dupliquer). Case vide = cercle pointillé avec le numéro de zone ; case pleine = jeton initiales + prénom dessous.

**Libéro** : bandeau ambre sous le terrain, une seule case.

**Banc « Disponibles »** : tous les convoqués du match (`teamMemberIds` hors `excludedMemberIds`, sparring ajoutés inclus, **coachs convoqués inclus** — un entraîneur-joueur est courant en volley amateur ; *choix de conception*) triés : présents, puis peut-être (point orange), puis sans réponse (point gris), puis **absents** (convoqués ayant répondu « non ») **en grisé avec un badge rouge « Absent »** (`ViroStatusBadge` danger). Les membres de l'équipe **non convoqués n'apparaissent nulle part** sur l'écran.

**Règle d'affichage des absents (partout : banc et terrain)** : grisé + badge rouge. Un absent ne se glisse pas du banc vers le terrain (*choix de conception* : grisé = non sélectionnable) ; s'il est déjà sur une case (compo chargée, ou réponse passée à « non » après validation), il y reste grisé avec le badge rouge jusqu'à ce que le coach le déplace ou le remplace. Aucun retrait automatique, aucune alerte, rien sur la fiche du match.

**Réouverture** : l'écran se recharge avec la compo validée du match (`matchLineups/{teamId}`) si elle existe.

**Interactions**
- Glisser banc → case ; case → case = échange ; case → banc = retrait.
- Taper un joueur (surligné) puis taper une case = placement ; re-taper = désélection.
- Retour haptique `ViroHaptics.selection` au dépôt.

**Valider pour ce match** (bouton principal) : écrit `matchLineups/{teamId}`. Compo partielle autorisée.

**Enregistrer** : feuille avec un champ « Nom de la compo » (obligatoire, erreur inline). Si le nom existe déjà : mise à jour de cette compo (pas de doublon).

**Liste des compos enregistrées** (bottom sheet) : une tuile `lib/widgets/lists/match_lineup_list_tile.dart` par compo : mini-terrain, nom, **initiales** des joueurs (pas de texte « 6 titulaires + libéro »), messages « n non dispo » (rouge) / « n non confirmés » (orange) par rapport au match courant, corbeille (tooltip). Taper la tuile charge la compo : **tous les convoqués** sont placés (présents, peut-être, sans réponse, et absents en grisé + badge rouge) ; seuls les **non convoqués** (ou sortis de l'équipe) laissent leur case vide, message « n cases laissées vides ». Suppression : confirmation sur la ligne (« Supprimer « nom » ? C'est définitif. »), pas d'humour. État vide : `ViroEmptyState`.

**Initiales responsives** (widget réutilisable, ex. `ViroAvatarStack`) : ordre du terrain (4-3-2-5-6-1) puis libéro (teinte ambre, léger écart).
1. Assez de place → espacées.
2. Sinon → chevauchement (pas minimum ≈ la moitié d'une pastille, liseré de fond, la première au-dessus).
3. Sinon → on affiche ce qui tient et les ~4 dernières s'estompent en dégradé (pas de « +n »).
Absent = pointillé rouge barré, peut-être = pointillé orange. Les messages « non dispo / non confirmés » restent toujours affichés (une pastille peut être estompée).

**Messages de la tuile** : « n non dispo » (rouge) = absents + non convoqués + sortis de l'équipe ; « n non confirmés » (orange) = peut-être + sans réponse. Pastille d'un non convoqué : pointillé gris.

## Conventions à tenir

`AppCopy` (nouveau `app_copy_lineup.dart` ou dans `app_copy_planning.dart`), voix vestiaire tutoyée ; `ViroIcons` (ajouter les icônes manquantes) ; `context.viroPalette` ; logique dans `lib/services/lineup/` (service + chemins), état dans un provider ; écran = composition ; tests widget de la tuile ; `appFirestore` uniquement ; entrée CHANGELOG `[Unreleased]`.

## Laissé au constructeur

- Nom exact de la route, du service et des providers.
- Extraction du tracé du demi-terrain depuis `WhiteboardPainter`.
- Implémentation du glisser (`LongPressDraggable`/`Draggable` ou gestes custom), tant que le tap-puis-tap marche aussi.
- Analytics (`lineup_saved`, `lineup_loaded`…) si cohérent avec `docs/analytics_events.csv`.
