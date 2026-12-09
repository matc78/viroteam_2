# Synchro fédération multi-sports — étape 1 : handball (FFHandball)

Statut : brouillon à valider. Date : 2026-12-03.

## Intention

Aujourd'hui, seule une équipe de volley peut coller le lien de sa poule FFVB pour récupérer automatiquement ses matchs (planning) et le classement (`docs/specs/viroteam_v2_federation_sync_spec.md`). On veut proposer ViroTeam à des clubs d'autres sports : il leur faut la même synchro avec leur fédération.

Ce document couvre :

1. la généralisation de la synchro FFVB en synchro **multi-fédérations** (un « fournisseur » par fédération) ;
2. le premier nouveau fournisseur : le **handball** (FFHandball, `ffhb`).

Le rugby (FFR) puis le basket (FFBB) feront chacun l'objet d'un design séparé, qui réutilisera le socle décrit ici. Le foot (FFF) est hors champ : le site refuse les lectures automatiques (403 sur les pages publiques comme sur l'API) et on ne contourne pas cette protection.

## Objectifs

- Un coach (ou un gestionnaire d'équipes) d'un club de **handball** colle le lien de la page de sa poule sur ffhandball.fr. Il choisit son équipe et ses convoqués par défaut. Ses matchs arrivent dans le planning, et le classement apparaît dans l'app et sur le portail, exactement comme au volley.
- Niveaux couverts : **départemental et régional**, plus le **national amateur** (N1, N2, N3, jeunes nationaux), qui passe par le même mécanisme sans coût supplémentaire.
- Le socle de synchro (liaison, synchro planifiée, actualisation manuelle, convocations par défaut, matchs supprimés par le coach non recréés, notifications, déliaison) est **partagé** entre fournisseurs. Un nouveau fournisseur n'apporte que : lecture du lien, lecture des données, colonnes de classement et textes.
- Le volley continue de marcher sans migration de données.

## Non-objectifs

- Rugby, basket : designs suivants.
- Foot : bloqué (voir plus haut).
- Hand pro et semi-pro (LNH : Starligue, Proligue, LBE) : exclus.
- Score à la mi-temps, arbitres, feuilles de match : non affichés.
- Saison détaillée (« parcours ») des **autres** équipes de la poule au même niveau que la sienne : voir « Décisions », point 3.

## Anti-objectifs (échec même si « ça marche »)

- Contourner une protection d'un site fédéral (jeton non public, challenge anti-robot, contenu obfusqué). L'endpoint XHR `wp-json/competitions/v1/computeBlockAttributes` de ffhandball.fr renvoie un contenu brouillé : **on ne l'utilise pas**.
- Dupliquer la logique sensible (convocations, matchs supprimés, notifications) par sport.
- Casser une équipe de volley déjà liée, ou changer les ids de ses événements (`ffvb_{teamId}_…`).
- Afficher des colonnes volley (sets, 3-0/3-1…) sur un classement de hand, ou l'inverse.

## Source FFHandball (vérifiée par appels réels le 2026-12-03)

Aucun anti-robot bloquant : Apache derrière CloudFront, `robots.txt` autorise tout, réponses 200 sans navigateur (User-Agent `ViroTeam-sync`). Cache CDN d'une heure (`max-age=3600`), donc un score saisi peut arriver avec jusqu'à 1 h de retard. Pages HTML d'environ 650 Ko.

### Lien collé

`https://www.ffhandball.fr/competitions/saison-{AAAA-AAAA}-{saisonId}/{departemental|regional|national}/{slugCompetition}-{competitionId}/poule-{pouleId}/`

Exemples réels :
- `…/saison-2025-2026-21/departemental/68-10-u13m-excellence-departementale-28665/poule-169444/`
- `…/saison-2026-2027-22/regional/regionale-2-masculine-32418/poule-190525/`
- `…/saison-2026-2027-22/national/nationale-3-masculine-2026-2027-32502/poule-190847/`

Variantes à accepter et à ramener à la page de poule : `…/poule-{id}/journee-{n}/` et `…/poule-{id}/classements/`.

Contrainte : le **slug** de la compétition fait partie du chemin, et un slug faux donne une 404. On garde donc chaque segment tel qu'il a été collé (validé par regex), au lieu de reconstruire l'URL à partir des seuls ids. Le principe FFVB tient toujours : on n'appelle jamais le lien brut, seulement une URL canonique reconstruite à partir des segments validés.

### Données

Le HTML rendu côté serveur contient des balises `<smartfire-component name='…' attributes="{JSON échappé en &quot;}">`. On décode l'attribut (entités HTML, puis `JSON.parse`).

| Besoin | Page | Composant | Champs utiles |
|---|---|---|---|
| Classement | page de poule (ou `/classements/`) | `competitions---mini-classement-or-ads` / `competitions---classement` | place, points, joués, gagnés, nuls, perdus, buts pour / contre, différence, 5 derniers résultats |
| Équipes de la poule | page de poule | `competitions---calendar-button` | libellé, `ext_equipeId`, `ext_structureId` |
| Intitulé de poule | page de poule | à déterminer par le builder (titre de page ou composant) | — |
| Tous les matchs de **notre** équipe | `…/{slugCompetition}-{competitionId}/equipe-{ext_equipeId}/` | `competitions---rencontre-list` | `ext_rencontreId`, `date` (ISO avec fuseau), `equipe1Libelle` / `equipe2Libelle`, `equipe1Score` / `equipe2Score` (null si à venir), `journeeNumero`, `equipementId` |
| Salle avec adresse | iCal `https://competition-calendar.ffhandball.fr/c-{competitionId}/s-{ext_structureId}.ics` | `LOCATION` (nom, rue, CP, ville), URL du match (contient l'id de rencontre) | pas de score |

La page de poule n'affiche que la journée courante. La saison complète d'une équipe est sur sa page `equipe-{id}`.

Une synchro de hand fait donc **3 requêtes** par équipe liée : page de poule, page équipe, iCal. Le cache par exécution (`PoolCache`) partage la page de poule entre deux équipes du club dans la même poule.

Fixtures réelles déjà téléchargées (à copier dans `functions/src/federation/__fixtures__/`) : `C:\Users\matia\AppData\Local\Temp\claude\s\334622101821\scratchpad\fed\ffhb\`. Extracteur d'exploration : `…\scratchpad\fed\tools\sf.js` (jetable, à réécrire proprement).

## Approches envisagées

1. **Généraliser la synchro FFVB avec des fournisseurs (retenue).** Le socle (liaison, synchro, plan de synchro, convocations, notifications, écrans) devient indépendant de la fédération. Chaque fédération fournit un module : lecture du lien, lecture des données vers un format commun, colonnes de classement et textes. Coût initial un peu plus élevé, mais le rugby et le basket ne coûteront ensuite que leur lecteur.
2. **Une synchro séparée par sport.** Plus rapide pour le hand seul, mais on copierait quatre fois la logique sensible. Écartée.
3. **Un agrégateur tiers (Score'n'co…).** Seule voie pour le foot, mais elle demande un contrat commercial et crée une dépendance. Écartée pour l'instant, à rouvrir pour le foot. Toujours via un accès sous contrat, jamais en lisant automatiquement les sites qui republient les données FFF (Sportcorico, ParionsAmateur… : écartés le 2026-12-07). Ce serait contourner le blocage FFF par un détour.

Choix de l'utilisateur : approche 1, hand d'abord, puis rugby, puis basket.

## Design

### Fournisseurs (Cloud Functions)

- Nouveau type `FederationProvider` (`functions/src/federation/providers.ts`), un par fédération :
  - `id` : `"ffvb"` | `"ffhb"` (plus tard `"ffr"`, `"ffbb"`) ;
  - `parseUrl(raw)` → référence de poule typée ou `null` ;
  - `canonicalUrl(ref)` et `poolKey(ref)` ;
  - `fetchPool(ref, cache)` → `PoolData` commun (classement + équipes + intitulé) ;
  - `fetchTeamMatches(ref, team, cache)` → `PoolMatch[]`. Au volley, ce sont les matchs de toute la poule, déjà lus dans le CSV. Au hand, ce sont ceux de la page équipe, enrichis des adresses de l'iCal ;
  - `sports` : liste des sports de club (`ClubSports`) concernés.
- Le code FFVB actuel (`ffvbUrl`, `ffvbFetch`, `ffvbParser`, `ffvbMatchSheet`) est rangé derrière ce contrat, sans changement de comportement. Ses tests existants doivent rester verts sans modification de leurs attentes.
- Nouveau module `ffhb*` : `ffhbUrl.ts` (regex, variantes, URL canonique), `ffhbParser.ts` (décodage des composants smartfire, classement, matchs, iCal), `ffhbFetch.ts`. Fonctions pures testées sur les fixtures réelles, comme `ffvbParser.test.ts`.
- `previewFederationLink` / `linkTeamFederation` détectent le fournisseur à partir du lien. Ils refusent un lien dont le fournisseur ne correspond pas au sport du club, avec un message clair (par exemple, un lien FFVB pour un club de hand).
- `syncFederationTeams` (planifiée) interroge `federation.provider in [ids connus]` et passe la main au bon fournisseur. `refreshTeamFederation` et `unlinkTeamFederation` font de même.
- `federationSyncUtils` devient indépendant du fournisseur :
  - `federationEventId(provider, teamId, code)` → `{provider}_{teamId}_{code}`. Le volley garde donc exactement ses ids `ffvb_…` ;
  - `isImportedFederationEvent(eventId, source, teamId)` accepte tout fournisseur connu, à condition que la `source` et le préfixe de l'id correspondent ;
  - `toEventFields` gère les **nuls** et un score sans sets.
- `teams/{teamId}.federation` garde ses champs. `codent` et `pool` restent propres au volley ; le hand stocke ses propres segments : `seasonSlug`, `level`, `competitionSlug`, `competitionId`, `pool`, `extTeamId`, `extStructureId`. `readFederationLink` lit le bon jeu selon `provider`. Ces champs sont écrits par les Functions uniquement, donc les règles Firestore restent inchangées sur ce point (le bloc `federation` est déjà réservé aux Functions).
- Événements créés : `source: "ffhb"`, id `ffhb_{teamId}_{ext_rencontreId}`. Les mêmes champs sont touchés par la synchro (`date`, `dateId`, `startTime`, `location`, `matchVenue`, `opponentName`, `score`). Le RDV, les convocations, le RSVP et les exclusions restent au coach.
- Heure du match : `date` FFHB est en ISO avec fuseau. On la convertit en date et heure **Europe/Paris** (`dateIso`, `startTime`).

### Données communes

- `PoolStandingRow` (Functions, app, portail) gagne trois champs génériques :
  - `drawn` (nuls) ;
  - `scoreFor` et `scoreAgainst` : buts au hand, paniers au basket, points de marque au rugby.

  Les champs volley (`wins30`…, `setsFor`/`setsAgainst`, `pointsFor`/`pointsAgainst`) restent, et valent 0 hors volley. Aucune migration : un document volley existant se lit comme avant.
- `standings` et `matches` portent `provider`, pour que l'UI choisisse ses colonnes sans relire l'équipe.
- `TeamMatchScore` / `FederationMatchScore` : `sets` vide hors volley. Le nul est un état à part entière : `isDraw`, en plus de `isWin`. Au hand, `forfeit` est rempli si la FFHB publie le forfait de façon lisible ; sinon, on l'omet.

### App Flutter

- `isVolleyballSport` (porte d'entrée de la liaison) est remplacé par `federationProviderForSport(sport)` → `ffvb` | `ffhb` | `null`, dans un fichier dédié (`lib/services/federation/federation_providers.dart` ou proche). La carte équipe (`manage_team_card.dart`) et les points d'entrée Classement s'appuient dessus.
- Sheet de liaison (`team_federation_link_sheet.dart`) : textes, aide, vignette d'exemple et pré-validation du lien selon le fournisseur du club. La vignette d'exemple du hand est une capture de page de poule ffhandball.fr, fournie par l'utilisateur (voir « Reste au builder »).
- Classement (`team_standing_list_tile.dart`, `team_standings_screen.dart`) : les colonnes dépendent du fournisseur. Pour le hand : Pts, J, G, **N**, P, puis la différence de buts si la largeur le permet.
- Saison d'une équipe (`pool_team_season_header.dart`, `pool_team_season.dart`, `pool_match_list_tile.dart`) :
  - hand : bilan G/N/P, buts pour/contre, forme avec **N** ;
  - les puces de sets et la répartition 3-0/3-1… sont réservées au volley.
- Planning (`planning_event_display.dart`) : le score d'un match nul s'affiche comme un nul (ni victoire ni défaite).
- Tous les textes passent par `AppCopy` (`app_copy_standings.dart`, copy fédération), dans la voix de l'app. Le nom de la fédération (« FFVB », « FFHandball ») vient du fournisseur et n'est jamais en dur.

### Portail

- `isVolleyballSport` (`standingsTypes.ts`) → `federationProviderForSport`, utilisé par `DashboardShell`, `FamilyShell`, `TeamsAdminView` et `ClubStandingsClient`.
- `TeamFederationLinkDialog`, `TeamFederationSection` et `federationCopy.ts` : textes, aide et image selon le fournisseur.
- `StandingsTable`, `TeamSeasonPanel` et `PoolMatchList` : colonnes et bilans selon le fournisseur, avec les mêmes règles que l'app.
- Descriptions de page « Classements FFVB » → formulation neutre (« Classements fédéraux »).

### Tests

- Functions :
  - parseurs FFHB sur fixtures réelles : départemental, régional, national, avec une saison terminée et une saison en cours, des matchs à venir et des nuls ;
  - `parseFfhbUrl` : variantes acceptées, liens refusés ;
  - `planTeamSync` avec un nul et sans sets ;
  - ids d'événement volley inchangés (test de non-régression).
- App : tests des tuiles touchées (`test/widgets/lists/`), des services de saison (nuls) et du choix du fournisseur selon le sport.
- Portail : `standings.test.ts` (lecture d'un lien `ffhb`, colonnes).
- `rules-tests` : à rejouer, même si les règles ne changent pas.

### Documentation

- `docs/specs/viroteam_v2_federation_sync_spec.md` devient la spec multi-fédérations : socle commun, puis une section par fournisseur (FFVB, FFHandball). On y corrige au passage la limite obsolète « Le portail n'affiche ni le lien ni le classement ».
- `CHANGELOG.md` et `portal/CHANGELOG.md` (`[Unreleased]`).

## Décisions

Décisions de l'utilisateur :
- Généraliser la synchro FFVB (approche 1), et commencer par le hand.
- Viser départemental et régional, plus le national amateur s'il passe par le même mécanisme. Jamais le semi-pro ni le pro.
- **Changement de poule en cours de saison** (phases, brassage) : le coach re-lie le lien de la nouvelle poule, comme au volley aujourd'hui. Une équipe garde un seul lien. Les matchs déjà importés restent dans le planning, et le classement devient celui de la nouvelle poule. La synchro qui suit l'équipe d'une phase à l'autre, ou plusieurs poules par équipe (championnat et coupe), est hors champ. Ce serait un chantier à part, qui toucherait aussi le volley.

Choix de Claude (à vérifier) :
1. **Lien accepté** : uniquement la page de poule et ses variantes `journee-N` / `classements`. Une page `equipe-…` seule est refusée, avec un message qui demande le lien de la poule, parce qu'elle ne porte pas l'id de poule.
2. **Adresse des salles** : lue dans l'iCal officiel (une requête). On ne lit pas les pages rencontre une par une.
3. **Saison des autres équipes** : on ne lit que la page de **notre** équipe, soit 3 requêtes au lieu d'une page de 650 Ko par équipe de la poule. Un tap sur une autre équipe du classement montre sa ligne de classement, sa forme (les « 5 derniers résultats » publiés) et ses matchs contre nous, pas son calendrier complet. Au volley, rien ne change.
4. **Mi-temps et arbitres** : non stockés.
5. **Délai** : on accepte le cache d'1 h de la FFHB, et on ne fait aucun contournement de cache.
6. **Pas de feature flag.** Functions, portail et app sont livrés ensemble. Une ancienne version de l'app afficherait un nul comme une défaite et le bloc « FFVB » sur une équipe de hand liée. Le risque reste limité, parce que la liaison hand n'est possible que depuis le nouveau portail ou la nouvelle app, et qu'aucun club de hand n'est encore actif. Si un club de hand est déjà actif, on passe à un flag `FeatureFlags.handballFederationLive`.
7. **Rappel de nouvelle phase.** Si la poule liée n'a plus aucun match à venir, le bloc fédération de l'équipe (app : onglet Gérer ; portail : section équipe) invite le coach à coller le lien de sa nouvelle poule. Le rappel est commun à tous les fournisseurs, sans notification push.
8. **Semi-pro non filtré par le code.** « Exclu » veut dire « pas visé ». Tout lien de poule `national/` valide est accepté, même s'il s'agit d'une compétition semi-pro gérée par la FFHB, comme la D2F. Une liste blanche de slugs serait fragile, puisque les slugs changent chaque saison.

## Reste au builder

- Nom exact des composants smartfire pour l'intitulé de poule, et forme exacte des « 5 derniers résultats » : à lire dans les fixtures.
- Découpage des fichiers et nommage dans le style de `functions/src/federation/`.
- Lecture du HTML de 650 Ko : regex sur les balises ou parcours simple, sans nouvelle dépendance lourde.
- Vignette d'exemple du lien hand : demander la capture à l'utilisateur, avec une vignette provisoire neutre en attendant.
