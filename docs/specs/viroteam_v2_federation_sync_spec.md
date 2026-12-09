# Synchro fédération (multi-fournisseurs) : calendrier et classement

## Objectif

Une équipe liée à sa poule fédérale récupère automatiquement ses matchs (planning) et le classement de la poule, sans saisie manuelle. Le socle est commun ; chaque fédération est un **fournisseur** (`provider`) qui apporte seulement la lecture du lien, la lecture des données, les colonnes de classement et les textes.

| Fournisseur | `provider` | Sport du club | Statut |
|---|---|---|---|
| FFVB | `ffvb` | volley | en production (saison test 2026/2027) |
| FFHandball | `ffhb` | handball | disponible (prêt, non déployé au 2026-12-04) |
| FFR, FFBB | `ffr`, `ffbb` | rugby, basket | designs à venir |
| FFF | — | foot | bloqué : le site refuse les lectures automatiques, on ne contourne pas cette protection, ni directement ni en lisant les sites tiers qui republient ces données (Sportcorico, ParionsAmateur… : écartés le 2026-12-07, droit du producteur de base de données et CGU). Seule voie future : un accès autorisé (FFF ou agrégateur sous contrat) |

Le registre est `functions/src/federation/providers.ts` (côté app : `lib/services/federation/federation_provider.dart`, côté portail : `portal/src/lib/standings/`). `previewFederationLink` et `linkTeamFederation` détectent le fournisseur à partir du lien et refusent un lien dont le fournisseur ne correspond pas au sport du club (par exemple un lien FFVB pour un club de hand).

## Parcours

1. **Liaison**. Le coach de l’équipe, ou un membre ayant le droit `manageTeams`, ouvre l’onglet Équipes > Gérer (app) ou la section équipe (portail), puis « Lier le calendrier » :
   - il colle le lien de la poule (format selon le fournisseur, voir plus bas) ;
   - `previewFederationLink` lit la poule et propose ses équipes ;
   - il choisit la sienne ;
   - si l’équipe a des joueurs, il choisit les convoqués par défaut (tous cochés) : les décochés (`excludedMemberIds`, joueurs du roster seulement, jamais les coachs) sont mémorisés dans `teams.federation.excludedMemberIds`, puis retirés de `teamMemberIds` et posés en `excludedMemberIds` sur chaque match **créé** (import, puis matchs ajoutés par les synchros suivantes ; un joueur sorti du roster est ignoré). Un match existant modifié par la synchro (report, salle) garde ses convocations. Ajustable match par match depuis le planning ; une re-liaison repart du choix mémorisé ;
   - `linkTeamFederation` enregistre le lien et importe la saison **en silence** (`silentWriteAt`).
2. **Synchro**. La tâche `syncFederationTeams` tourne tous les 2 jours à 5h (Europe/Paris) sur les équipes dont `federation.provider` est un fournisseur connu, et passe la main au bon fournisseur. Le bouton « Actualiser » (`refreshTeamFederation`) est limité à une fois toutes les 10 min par équipe ; accessible depuis le menu ⋮ de la carte équipe (onglet Gérer) et depuis l’AppBar de la page Classement, pour les coachs de l’équipe et les gestionnaires d’équipes. Ces synchros ne sont pas silencieuses : le trigger d’événement existant notifie l’équipe.
3. **Classement**. Visible par les joueurs, coachs et parents de l’équipe, dans l’app (coupe de la home ou bouton « Classement » de « Mes équipes ») et sur le portail (bureau et espace famille). Un tap sur une ligne ouvre la saison de l’équipe : rang, forme, bilans, salles et parcours. Les colonnes et les bilans dépendent du fournisseur (volley : sets et 3-0/3-1… ; hand : nuls, buts pour / contre).
4. **Changement de phase** (poules refaites en cours de saison). Une équipe garde un seul lien. Quand la poule liée n’a plus aucun match à venir, le bloc fédération de l’équipe (app : onglet Gérer ; portail : section équipe) affiche « Nouvelle phase ? » et invite le coach à coller le lien de sa nouvelle poule. Le rappel est commun à tous les fournisseurs et n’envoie aucune notification push. Le coach re-lie alors la nouvelle poule : les matchs déjà importés restent dans le planning, le classement devient celui de la nouvelle poule, et le choix des convoqués par défaut est repris. Suivre une équipe sur plusieurs poules à la fois (championnat et coupe) n’est pas géré.
5. **Déliaison** (`unlinkTeamFederation`). Supprime le lien, le classement et les matchs de la poule. Les événements déjà importés restent dans le planning, sauf si le coach coche « Supprimer aussi les matchs importés » (`deleteImportedMatches`, lien erroné) : les événements dont la `source` et le préfixe d’id correspondent au fournisseur (`ffvb_{teamId}_…`, `ffhb_{teamId}_…`) sont supprimés sans notification, les matchs saisis à la main sont gardés.

## Source FFVB

Lien : `https://www.ffvbbeach.org/ffvbapp/resu/vbspo_calendrier.php?saison=…&codent=…&poule=…`

| Donnée | Page | Remarques |
|---|---|---|
| Classement, intitulé de poule | `vbspo_calendrier.php` (HTML, ISO-8859-1) | tableau « Points Jou. Gag. … » |
| Matchs | `vbspo_calendrier_export.php` (POST, CSV `;`) | dates ISO, nom de salle, `3/P` = forfait |
| Adresse de salle | `adressier/fiche_match_ffvb.php` (POST → PDF) | rue + CP/ville ; le CSV ne donne que le nom (`PERDREAU`) |

- Seules des URL reconstruites à partir de saison, entité, poule (et code match pour la fiche) sont appelées, jamais le lien brut.
- Une seule lecture HTML/CSV par poule et par exécution ; les fiches match déjà enrichies (adresse avec chiffre) ne sont pas re-téléchargées.
- Le parseur est testé sur une page / PDF réels : `functions/src/federation/__fixtures__/`.
- Si la FFVB change son format : `lastSyncStatus: "error"` sur l’équipe, une erreur dans les logs, et les données précédentes sont conservées.
- Champs de `teams.federation` : `season`, `codent`, `pool`. Les événements gardent leurs ids `ffvb_{teamId}_{code}` et `source: "ffvb"` (aucune migration).

## Source FFHandball

Lien accepté : la **page de poule** de ffhandball.fr, sous la forme `https://www.ffhandball.fr/competitions/saison-{AAAA-AAAA}-{saisonId}/{departemental|regional|national}/{slugCompetition}-{competitionId}/poule-{pouleId}/`. Les variantes `…/poule-{id}/journee-{n}/` et `…/poule-{id}/classements/` sont acceptées et ramenées à la page de poule. Une page `equipe-…` seule est refusée (message qui demande le lien de la poule), car elle ne porte pas l’id de poule.

Le slug de la compétition fait partie du chemin et un slug faux donne une 404 : chaque segment est gardé tel que collé (validé par regex) et l’URL canonique est reconstruite à partir des segments validés, jamais le lien brut.

Niveaux couverts : départemental, régional et national amateur (N1, N2, N3, jeunes nationaux). Le hand pro et semi-pro (LNH : Starligue, Proligue, LBE) est « pas visé » : le code ne filtre pas, tout lien de poule `national/` valide est accepté (une liste blanche de slugs serait fragile, ils changent chaque saison).

| Donnée | Page | Remarques |
|---|---|---|
| Classement, équipes de la poule, intitulé | page de poule | composants `<smartfire-component name='…' attributes="{JSON}">` du HTML rendu côté serveur : on décode l’attribut (entités HTML puis `JSON.parse`) |
| Matchs de **notre** équipe | `…/{slugCompetition}-{competitionId}/equipe-{ext_equipeId}/` | toute la saison : `ext_rencontreId`, date ISO avec fuseau (convertie en Europe/Paris), scores (null si à venir), journée |
| Adresse de salle | iCal `https://competition-calendar.ffhandball.fr/c-{competitionId}/s-{ext_structureId}.ics` | `LOCATION` (nom, rue, CP, ville) ; le match est retrouvé par l’id de rencontre contenu dans l’URL |

- **3 requêtes** par équipe liée : page de poule, page équipe, iCal. Le cache par exécution (`PoolCache`) partage la page de poule entre deux équipes du club dans la même poule.
- Cache CDN d’une heure côté FFHB : un score saisi peut arriver avec jusqu’à 1 h de retard. On ne contourne pas le cache.
- Aucun anti-robot : `robots.txt` autorise tout, réponses 200 sans navigateur (User-Agent `ViroTeam-sync`). L’endpoint XHR `wp-json/competitions/v1/computeBlockAttributes` renvoie un contenu brouillé : il n’est **pas** utilisé.
- Seule la page de **notre** équipe est lue. Un tap sur une autre équipe du classement montre sa ligne de classement, sa forme (les 5 derniers résultats publiés, `recentResults`) et ses matchs contre nous, pas son calendrier complet.
- Les nuls sont un état à part entière (`isDraw`) ; ni mi-temps, ni arbitres, ni feuilles de match ne sont stockés. Le forfait n’est rempli que si la FFHB le publie de façon lisible.
- Champs de `teams.federation` : `season` (libellé), `seasonSlug`, `level`, `competition`, `competitionId`, `pool`, `extTeamId`, `extStructureId`. `readRef` refuse un lien sans `extTeamId` ou `extStructureId` (la synchro en a besoin).
- Événements : `events/ffhb_{teamId}_{ext_rencontreId}`, `source: "ffhb"`.
- Les parseurs sont testés sur des pages réelles (départemental, régional, national) : `functions/src/federation/__fixtures__/`.

## Données

- `teams/{teamId}.federation` (écrit par les Functions uniquement) :
  - champs communs : `provider` (`"ffvb"` | `"ffhb"`), `url`, `season`, `pool`, `poolLabel`, `teamKey`, `teamName`, `excludedMemberIds`, `linkedBy`, `linkedAt`, `lastSyncAt`, `lastSyncStatus`, `lastSyncError`, `lastManualSyncAt` ;
  - champs propres au fournisseur : FFVB `codent` ; FFHB `seasonSlug`, `level`, `competition`, `competitionId`, `extTeamId`, `extStructureId`.
- `teams/{teamId}/federation/standings` : `{ provider, poolLabel, teamKey, rows[], fetchedAt }`. Chaque ligne (`PoolStandingRow`) porte les champs communs (rang, points, joués, gagnés, perdus) plus `drawn` (nuls), `scoreFor` et `scoreAgainst` (buts au hand ; 0 au volley) et `recentResults` (`win` | `draw` | `loss`, du plus ancien au plus récent ; `[]` si non publié). Les champs volley (`wins30`…, `setsFor`/`setsAgainst`, `pointsFor`/`pointsAgainst`) restent et valent 0 hors volley. Un document antérieur sans `provider` ni ces champs se lit comme avant.
- `teams/{teamId}/federation/matches` : `{ provider, teamKey, matches[], fetchedAt }`. Volley : toute la poule. Hand : les matchs de l’équipe liée. Une salle déjà connue est conservée si la fédé n’en publie plus, ou si c’est l’adresse complète du même nom court ; une autre salle publiée la remplace (vrai changement, notifié).
- Événement `events/{provider}_{teamId}_{code}` : champs usuels d’un match, plus `source` (= `provider`), `externalMatchId`, `opponentName` et `score { us, them, sets[], forfeit? }` (`sets` vide hors volley ; un nul a `us` = `them`).
  - La synchro ne modifie que `date`, `dateId`, `startTime`, `location`, `matchVenue`, `opponentName` et `score`.
  - Le RDV, les convocations, le RSVP et les exclusions restent au coach.
  - Un événement **annulé** n’est plus patché : si le programme a changé (pas un score seul) et que le match n’est pas passé, la synchro émet une notice `ffvb_restore` (coachs si le club leur laisse gérer le planning, plus les admins) avec une push, puis écrit `federationPendingChange` (empreinte du patch) — dans cet ordre, pour qu’un échec ne perde jamais la proposition. Une notice et une push par émission, jamais à chaque synchro ; une nouvelle modification clôt la proposition précédente ; une proposition périmée (poule revenue à l’état local, match passé ou déjà rétabli) est effacée et close ; une proposition close qui revient est rouverte et repoussée.
  - Rétablir (`restoreFederationEvent`) : `manageEvents`, ou coach `canCreateEvents` de toutes les équipes du match ; seulement un match FFVB annulé. Applique la dernière proposition portée par l’événement (jamais celle d’une notice), clôt les notices du match pour tous et envoie la push `event_restored` à l’audience (auteur exclu via `restoredBy`).
  - Un événement **supprimé** n’est pas recréé (match déjà présent à la synchro précédente) ; une nouvelle liaison réimporte tout. Pas de hard delete UI pour les matchs FFVB (annuler / rétablir seulement).
  - Un match disparu de la poule est seulement journalisé.
- Notices `clubs/{clubId}/planning_notices/{noticeId}` (Functions seulement) :
  - `ffvb_applied` : match présent modifié (hors score seul) → résumé + bouton « Accord » (coachs + joueurs convoqués) ;
  - `ffvb_restore` : match annulé modifié → résumé + « Rétablir » / « Garder annulé » (coachs autorisés + admins) ;
  - `ackedBy.{uid}` via `acknowledgePlanningNotice`.

## Notifications

Elles passent par le trigger `onEventWrittenForPush`, plus les notices FFVB :

| Changement | Notification |
|---|---|
| Date ou heure (match présent) | « reporté » + notice `ffvb_applied` |
| Salle ou domicile / extérieur (match présent) | « modifié » (regroupé) + notice `ffvb_applied` |
| Nouveau match dans les 7 jours (hors import) | « nouveau » |
| Score | aucune push ; notice si d’autres champs bougent |
| Match annulé, à venir, programme modifié côté FFVB | push `ffvb_restore_offer` + notice `ffvb_restore` (coachs autorisés + admins) |

## Clé d’équipe

`teamKey` est le slug du nom publié (`USM DE VIROFLAY` → `usm-de-viroflay`). Il est commun au classement et aux matchs, et utilisé dans la route `/club/:clubId/teams/:teamId/standings/:poolTeamKey`.

## Limites connues

- Aucune fédération n’offre d’API officielle : la lecture repose sur le format actuel des pages (FFVB : HTML, CSV, PDF FPDF ; FFHB : composants smartfire et iCal).
- Si une fiche match FFVB est illisible, le nom court de salle du CSV est conservé.
- Hand : pas de calendrier complet pour les autres équipes de la poule, ni de score à la mi-temps ; jusqu’à 1 h de retard (cache de la FFHB).
- Une équipe n’a qu’un seul lien : le changement de phase se fait par re-liaison (rappel « Nouvelle phase ? »).
- Pas de feature flag : Functions, portail et app sont livrés ensemble. Une ancienne version de l’app afficherait un nul comme une défaite sur une équipe de hand liée ; la liaison hand n’est possible que depuis la nouvelle app ou le nouveau portail. Si un club de hand est déjà actif au déploiement, passer par un flag `FeatureFlags.handballFederationLive`.
- Rugby et basket : designs séparés qui réutiliseront ce socle ; foot : bloqué (voir plus haut).
