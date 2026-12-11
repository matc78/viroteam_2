# Synchro fédération multi-sports — étape 2 : rugby (FFR)

Statut : à valider. Date : 2026-12-10.

## Intention

Proposer ViroTeam aux clubs de rugby avec la même synchro qu'au volley et au hand : le coach colle le lien de la page de sa poule FFR, choisit son équipe et ses convoqués par défaut, et ses matchs arrivent dans le planning et le classement dans l'app et sur le portail.

C'est le troisième fournisseur du socle décrit dans `2026-12-03-federations-multisport-handball-design.md` (contrat `FederationProvider`, `functions/src/federation/providers.ts`). Ce document ne décrit que ce que le rugby ajoute.

## Objectifs

- Liaison d'une équipe de rugby à une poule FFR depuis l'app (onglet Gérer) et le portail (section équipe), avec aperçu, choix de l'équipe et convocations par défaut.
- Matchs de l'équipe importés dans le planning (date, heure, adversaire, domicile / extérieur, score), mis à jour par la synchro planifiée et l'actualisation manuelle.
- Classement rugby : points terrain, J, G, N, P, points marqués / encaissés, différence, bonus offensif / défensif, forme récente.
- **Lieux non importés, et on le dit** : un message explique au coach que les lieux ne sont pas renseignés faute d'accord de la FFR pour l'instant, et qu'il peut les saisir lui-même.

## Non-objectifs

- Lieu / adresse des stades (voir Contraintes).
- Rugby à 7, Top 14 / Pro D2 (LNR, absents de monclubhouse).
- Plusieurs poules par équipe, suivi automatique d'une phase à l'autre (même règle qu'au hand : on re-lie la nouvelle poule).

## Anti-objectifs

- Lire une page interdite par le `robots.txt` de monclubhouse.ffr.fr (`/*/match*`, `/clubs/*/calendrier-resultats*`, `/clubs/*/classements*`, `/api/*`), ou contourner une protection.
- Écraser un lieu saisi par le coach.
- Changer quoi que ce soit au volley ou au hand (ids d'événements, colonnes, données existantes).

## Source FFR (vérifiée par appels réels le 2026-12-10)

- `competitions.ffr.fr` redirige (301) vers `https://monclubhouse.ffr.fr` : Next.js derrière BunnyCDN, réponses 200 sans navigateur (User-Agent `ViroTeam-sync`), `Cache-Control: max-age=180` (3 min de retard possible). `robots.txt` : voir anti-objectifs ; les pages de poule sont autorisées.
- **Lien de poule** :
  - régional : `/regionales/{ligue}/{slugCompetition}/{slugPhase}-{phaseId}/{pouleId}` — ex. `/regionales/occitanie/occitanie-regionale-2-championnat-territorial/qualification-50089/72886` ;
  - national : `/nationales/{slugCompetition}/{slugPhase}-{phaseId}/{pouleId}` — ex. `/nationales/federale-1/qualification-50112/72959` (vérifié le 2026-12-10) ;
  - phase à poule unique : **sans** `{pouleId}` — ex. `/nationales/elite-1-feminine/qualification-50150` (l'id de poule, `73089`, n'apparaît que dans les données) ;
  - variantes acceptées et ramenées à la poule : suffixes `/classements` et `/calendrier-resultats`.
  Comme au hand, on garde chaque segment validé par regex et on reconstruit l'URL canonique ; on n'appelle jamais le lien brut.
- **Données** : rendues côté serveur dans le flux RSC Next.js du HTML (JSON échappé `\"…\"`).
  - `…/{pouleId}/classements` : par équipe, `position`, `classementId.{pointTerrain, joues, gagnes, nuls, perdus, pointsDeMarqueAcquis, pointsDeMarqueConcedes, goalAverage, bonusOffensif, bonusDefensif}` (+ `essaiMarques/Concedes`, souvent `null`, non utilisés), et derniers résultats (`type: "victoire"`…).
  - `…/{pouleId}/calendrier-resultats` : `calendarResultsData` par journée ; par match `id`, `dateEffective` (ISO UTC), `competitionEquipeLocaleId` / `competitionEquipeVisiteuseId` (`id`, `nom`, `nomEdito`), `rencontreResultatLocaleFdmd` / `rencontreResultatVisiteuseFdmd` (score), `rencontreEtatId.nom` (« Planifiée », « Score validé »), `etatMixte` (« à venir », « terminé »). **Aucun lieu.**
  - Tous les matchs de la poule sont dans le calendrier : **2 requêtes par poule**, partagées via `PoolCache`.

## Contraintes

- Lieux : la seule source est la page match, interdite par `robots.txt` → pas de lieu, et pas d'accord de la FFR à ce jour.
- Pas de nouvelle dépendance lourde pour lire le HTML (~200 Ko à 800 Ko).

## Approches

1. **Fournisseur `ffr` dans le socle existant (retenue).** Seuls le lecteur de lien, le parseur, les colonnes et les textes sont nouveaux.
2. Synchro séparée pour le rugby : duplique la logique sensible, écartée (déjà écartée au hand).
3. Agrégateur tiers : inutile, la FFR est lisible directement.

Pour le lieu, deux options ont été présentées : A (ne pas lire les pages match) et B (les lire malgré `robots.txt`). L'utilisateur a choisi **A**.

## Design

### Functions

- `ffrUrl.ts` : `parseFfrUrl`, `ffrPoolUrl`, `ffrSeasonLabel` si la saison est déductible, sinon la saison vient de la page. Les ids sont numériques ; les slugs sont validés par `^[a-z0-9-]+$`.
- `ffrParser.ts` : fonctions pures. Extraction du JSON du flux RSC, puis `PoolStandingRow[]`, `PoolMatch[]`, `PoolTeam[]` (clé = `competitionEquipe…Id.id`, nom = `nomEdito`) et l'intitulé de poule. Testé sur des fixtures réelles dans `__fixtures__/` : poule régionale en cours avec nuls et matchs à venir, une poule nationale, une poule jeunes ou féminine si disponible.
- `ffrFetch.ts` : les deux pages, cache par exécution, `fetchFfrSyncData` = classement + matchs de la poule (comme le volley).
- `providers.ts` : fournisseur `ffr`, `label: "FFR"`, `sportKeys: ["rugby"]`, `linkFields` / `readRef` avec les segments (`level`, `league` pour le régional, `competition`, `phaseSlug`, `phaseId`, `pool`). `FederationProviderId` et `FEDERATION_PROVIDER_IDS` gagnent `"ffr"`.
- Événements : id `ffr_{teamId}_{idRencontre}`, `source: "ffr"`. Heure : `dateEffective` UTC → `dateIso` / `startTime` en Europe/Paris. Les nuls sont gérés par le socle.
- `venue: null` pour chaque match. Le socle n'écrit `location` que si la fédé en donne un, donc un lieu saisi par le coach n'est jamais écrasé. `matchVenue` (home / away) est écrit comme ailleurs.
- `PoolStandingRow` gagne `bonusOffensive` et `bonusDefensive` (0 hors rugby, sans migration). `scoreFor` / `scoreAgainst` = points de marque.

### Message « lieux non renseignés »

Texte (voix de l'app, tutoiement, ni humour ni blâme de la FFR) :

> Les lieux des matchs ne sont pas importés : on n'a pas encore l'accord de la FFR pour les récupérer. Ajoute-les toi-même depuis le planning.

Emplacements (choix de Claude, à vérifier) :
1. **À la liaison** : app (`team_federation_link_sheet.dart`, étape d'import ou de convocations) et portail (`TeamFederationLinkDialog`), juste avant « Importer les matchs ».
2. **Sur le bloc fédération de l'équipe**, de façon permanente : app (onglet Gérer) et portail (`TeamFederationSection`).
3. **Dans le détail d'un match FFR sans lieu** (`planning_event_detail_sheet.dart`, équivalent portail s'il existe) : ligne courte « Lieu à renseigner : la FFR ne le fournit pas encore. », visible du coach. Les joueurs voient seulement Domicile / Extérieur.

Le message est porté par le fournisseur (`providesVenues: false` pour la FFR), pas codé en dur sur « rugby ». Le jour où la FFR donne son accord, on passe ce drapeau à `true` et on lit le lieu.

### App Flutter

- `FederationProvider.ffr('ffr', 'FFR')` : sport contenant `rugby`, `allowsDraws`, regex de lien `monclubhouse.ffr.fr` (`/regionales/…` et `/nationales/…`, avec les variantes).
- Textes FFR dans `app_copy_standings.dart` : aide, exemple d'URL, lien invalide, message sur les lieux. Vignette d'exemple : capture d'une page de poule monclubhouse, fournie par l'utilisateur ; vignette provisoire neutre en attendant.
- Classement : colonnes Pts, J, G, N, P, puis la différence si la largeur le permet. En-tête de saison de l'équipe : bilan G/N/P, points marqués / encaissés, **BO / BD**, forme.
- Modèles (`team_federation.dart`, lignes de classement) : lecture de `bonusOffensive` / `bonusDefensive`, 0 par défaut.

### Portail

- `FEDERATION_PROVIDERS` gagne `ffr` ; `federationProviderForSport` reconnaît le rugby.
- `federationCopy.ts` : mêmes textes que l'app, y compris le message sur les lieux.
- `StandingsTable`, `TeamSeasonPanel` : mêmes règles de colonnes et de bonus que l'app.

### Tests

- Functions : parseur FFR sur fixtures, `parseFfrUrl` (variantes acceptées, liens refusés, dont une URL `/match/` et une URL `/clubs/`), conversion UTC → Paris avec un passage à l'heure d'hiver, `planTeamSync` avec `venue: null` sans écraser un lieu saisi, non-régression des ids `ffvb_` / `ffhb_`.
- App : choix du fournisseur pour « Rugby », tuiles et en-tête de saison avec bonus, affichage du message sur les lieux.
- Portail : `standings.test.ts` (lien `ffr`, colonnes, bonus).
- `rules-tests` : à rejouer, les règles ne changent pas.

### Documentation

- `docs/specs/viroteam_v2_federation_sync_spec.md` : section FFR, avec le `robots.txt` et l'absence de lieu.
- `CHANGELOG.md` et `portal/CHANGELOG.md` (`[Unreleased]`).

## Décisions

De l'utilisateur :
- Fournisseur `ffr` dans le socle existant.
- Lieux : option A, ne pas lire les pages interdites par `robots.txt`.
- Afficher un message expliquant que les lieux ne sont pas renseignés faute d'accord de la FFR pour l'instant, et que le coach peut les saisir lui-même.

De Claude (à vérifier) :
1. Pas de champ « lieu habituel » d'équipe : il n'existe pas et sortirait du sujet ; le planning affiche Domicile / Extérieur.
2. Les bonus BO / BD sont dans l'en-tête de saison de l'équipe, pas dans le tableau (largeur mobile).
3. Tout lien de poule valide est accepté (régionales, nationales, jeunes, féminines), sans liste blanche.
4. Pas de feature flag, comme au hand : aucun club de rugby actif aujourd'hui.
5. Les trois emplacements du message, et le drapeau `providesVenues` sur le fournisseur.

## Reste au builder

- Méthode d'extraction du flux RSC : regex ciblée ou décodage des chunks `self.__next_f.push`, sans dépendance lourde.
- Derniers résultats (vérifié) : `rankingData[].DerniersResultats[]`, du plus récent au plus ancien, `type` ∈ `victoire` / `nul` / `defaite` (autres valeurs, ex. `custom`, ignorées). État « En instance » : pas de score.
- Fixtures réelles enregistrées le 2026-12-10 dans `functions/src/federation/__fixtures__/ffr_*` : R2 Occitanie (poule 72886), Fédérale 1 (poule 72959), Elite 1 Féminine (phase sans poule dans l'URL).
- Découpage des fichiers dans le style de `functions/src/federation/`.
