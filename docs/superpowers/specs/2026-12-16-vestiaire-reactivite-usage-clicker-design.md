# Vestiaire : réactivité, usage de l'app et clicker caché — conception

Date : 2026-12-16. Suite de `2026-12-15-vue-club-vitrine-vestiaire-design.md` (le vestiaire, ses trophées, le calcul de nuit `computeLockerStats`, les règles `lockerStats`), dont ce document reprend le vocabulaire et les conventions.

## Intention

Le vestiaire donne une raison d'ouvrir la fiche club en comparant les coéquipiers sur des trucs nuls. L'utilisateur veut l'enrichir de trois familles :

- **la réactivité aux convocations** : qui répond le plus vite, qui répond toujours en dernier, avec l'avance moyenne de sa réponse avant l'événement ;
- **l'usage de l'app** : qui y passe le plus de temps, qui l'ouvre le plus ;
- **un mini-jeu caché** : un clicker de 10 secondes qui s'ouvre en tapant sur une stat, jouable une fois par semaine, pour se battre sur un record.

Le clicker sert aussi de rendez-vous : une raison de revenir chaque semaine.

## Objectifs

- Quatre nouveaux trophées d'équipe : l'éclair (le plus réactif), le retardataire (le plus lent), le plus accro (temps passé), le plus fidèle (ouvertures).
- Un trophée « Le doigt d'or » dont le tap ouvre le clicker ; classement au record absolu de la saison ; rang visible dès la fin de la partie.
- Des stats d'usage qui ne mesurent **que** les comptes qui l'ont accepté, sur un consentement à part, honnête.
- Le bandeau de consentement analytics passe à la première personne (« Tu me files un coup de main ? »).

## Non-objectifs

- Pas de stats d'usage tirées de PostHog (autre finalité, autre consentement).
- Pas de classement d'usage pour les enfants sans compte (rien à mesurer) ni pour un parent « au nom » de son enfant.
- Pas d'autres mini-jeux, pas de récompense, pas de notification « viens jouer ».
- Pas de stats de réactivité au niveau Club (puce Club) dans cette itération.

## Anti-objectifs (échec même si ça marche)

- Un compte classé sur son usage sans l'avoir accepté, ou sans comprendre que son équipe le voit.
- Un consentement qui mélange « apparaître dans le classement » et « aider le dev / analytics ».
- Une relance culpabilisante après un refus.
- Un clicker contournable (plus d'une partie par semaine, score invraisemblable accepté).
- Le retardataire qui accuse quelqu'un qui avait répondu tôt puis changé d'avis.

## Contraintes

- Celles du projet (`CLAUDE.md`) : droits purs via `ClubAccess`, clé membre unique, `appFirestore`, fonctions doublées prod/dev, `AppCopy` et voix pote de vestiaire, palette, garde-fous, 500 lignes par fichier, analytics sans PII.
- RGPD : finalité unique par consentement, refus aussi simple que l'acceptation, retrait possible à tout moment ; mineurs possibles dans les clubs.
- Données existantes : chaque événement porte `createdAt` (création), `rsvp.{memberId}`, `rsvpUpdatedAt.{memberId}` (dernière modification de la réponse), `seenAt.{memberId}`. Aucune mesure d'usage nominative n'existe.

## Approches envisagées

- **A. Tout la nuit** (réactivité, usage, clicker dans `computeLockerStats`) : simple, mais le joueur ne voit son rang au clicker que le lendemain.
- **B. La nuit pour les stats, en direct pour le clicker** *(choisie par l'utilisateur)* : réactivité et usage s'ajoutent au calcul de nuit ; le clicker passe par une callable qui contrôle la limite hebdo et le score et met à jour le record de l'équipe tout de suite.
- **C. Tout en direct** : recalcul à chaque réponse ou ouverture ; coûteux en lectures/écritures pour des stats qui bougent peu.

## Décisions prises avec l'utilisateur

- Stats d'usage : **opt-in nominatif** (seuls ceux qui l'activent sont mesurés et classés).
- Consentements séparés ; message « aide le dev » réservé au bandeau analytics, en **première personne** (« Tu me files un coup de main ? », « Tu m'aides à améliorer l'app. Rien n'est revendu, rien ne sert à de la pub. »), affiché une fois comme aujourd'hui.
- Réactivité : classement sur le **délai entre la convocation et la première réponse** ; affichage de l'**avance moyenne avant l'événement**.
- Retardataire : un **« sans réponse » compte** (délai maximal).
- Clicker : **record absolu** de la saison ; une partie par semaine.
- Approche **B**.
- Après relecture : retardataire sous l'interrupteur piquant, éclair réduit au podium quand il est coupé ; opt-in d'usage bloqué pour les comptes d'une équipe de moins de 15 ans.

## Révision 2026-12-21 — l'éclair devient l'anticipateur

Le délai « convocation → première réponse » ne voulait rien dire (un événement créé un mois à l'avance donnait « 30 j » au premier). *(décision utilisateur)* Remplacé par :

- **Mesure** : par convocation, seule une réponse **actuelle Présent ou Absent** compte (ni « peut-être », ni sans réponse) ; avance = début − heure de cette réponse (`rsvpUpdatedAt`, réécrit à chaque changement : passer de Présent à Absent remet le compteur à l'heure du changement), bornée à 0. `createdAt` et `rsvpFirstAt` ne servent plus au vestiaire.
- **L'anticipateur** (clé `quickest` conservée) : avance moyenne décroissante ; **le retardataire** (`slowest`, piquant) : avance moyenne croissante. Seuil : 3 réponses comptées. Piquant coupé : podium de 3.
- Document : `players.<id>.reactivity { avgLeadSec }` seulement (plus de `medianDelaySec` ni d'`unanswered`). Ligne de classement : « 2 j 4 h avant ».

Le reste de cette section (délai, médiane, sans réponse) décrit l'ancienne mesure.

## Conception

### 1. Réactivité

**Première réponse.** Nouveau champ d'événement `rsvpFirstAt.{memberId}` (horodatage serveur), écrit **une seule fois** : par l'app quand un membre répond pour la première fois (`event_rsvp_operations.dart`), et par la callable guardian quand un parent répond pour son enfant (`functions/src/guardians/events.ts`). Il suit les mêmes chemins que `rsvpUpdatedAt` partout où une réponse est déplacée ou supprimée (`PER_MEMBER_EVENT_MAPS` de `eventConvocationsUtils.ts`, re-clé de fiche `memberRekeyPlan.ts` / `memberRekeyReferences.ts`, migration d'audience). Repli pour les réponses antérieures : `rsvpUpdatedAt`. *(appel du concepteur)* Écrivains : l'app, le portail (`portal/src/lib/firebase/eventRsvpWrite.ts`, qui écrit aussi `rsvp` / `rsvpUpdatedAt`) et la callable guardian. Règles : ajouter `rsvpFirstAt` aux clés autorisées de la mise à jour de réponse d'un membre (`affectedKeys().hasOnly([...])`), valeur = `request.time` (même principe que `ownServerTimestampOk('rsvpUpdatedAt')`), et écriture autorisée seulement si la clé du membre est absente de `resource.data.rsvpFirstAt` (une fois). Scénarios ajoutés dans `rules-tests/`. *(appel du concepteur)*

`createdAt` d'un événement synchronisé depuis la fédération = heure de la synchro, c'est-à-dire le moment où l'événement apparaît dans l'app : c'est bien le départ du délai, on le garde. Un membre ajouté aux convoqués après la création est mesuré depuis la création (aucune trace de l'heure d'ajout) : imprécision acceptée, la médiane l'amortit. *(appel du concepteur)*

**Mesures, par membre, sur la fenêtre du vestiaire** (30 jours, événements d'équipe non annulés commencés avant le calcul, convocation = présent dans `teamMemberIds`) :
- `delay` d'une convocation = première réponse − `createdAt` de l'événement, borné à [0, début − `createdAt`] ; sans réponse → `début − createdAt` (le maximum) ;
- `lead` d'une convocation répondue = début − première réponse (affichage seulement).
- Événement sans `createdAt` (données anciennes) : ignoré pour la réactivité. *(appel du concepteur)*

**Trophées** (seuil : 3 convocations comptées, comme le reste du vestiaire) :

| Trophée | Classement | Valeur affichée |
|---|---|---|
| L'éclair | délai médian croissant | « répond en moyenne 2 j 4 h avant » (moyenne des `lead`) |
| Le retardataire | délai médian décroissant | idem, ou « N sans réponse » s'il en a |

Médiane plutôt que moyenne pour le classement : un événement créé trois semaines à l'avance ne doit pas écraser le reste. *(appel du concepteur)* Format de durée côté app : « 2 j 4 h », « 5 h 20 », « 12 min ».

**Le retardataire passe sous l'interrupteur « trophées piquants »** existant (`teams.lockerSpicyTrophies`, coupé par défaut), comme le fantôme. *(décision utilisateur)* Le classement complet de l'éclair révélerait le dernier : piquant **coupé** → l'éclair ne montre que son **podium (3 premiers)**, le document d'équipe ne contient que ces 3 entrées classées et aucun `medianDelaySec` ni `unanswered` par joueur (seule l'avance moyenne `avgLeadSec` reste, pour la carte perso de chacun). Piquant **activé** → classement complet de l'éclair et trophée retardataire. *(décision utilisateur)*

### 2. Usage de l'app (opt-in)

**Consentement.** Nouveau champ `users/{uid}.usageStatsOptIn` (bool, absent = non). Proposé **une fois**, au premier tap sur un trophée d'usage (ou sur l'état « Rejoins la course » de ces trophées) : feuille au ton pote de vestiaire, honnête — « Tu veux entrer dans la course au plus accro ? Je compte ton temps sur l'app et tes ouvertures, et ton équipe voit ton classement. Tu arrêtes quand tu veux. » Deux boutons de même poids. Refus → plus jamais redemandé ; activable / désactivable dans les réglages du compte (`settings`). Désactivation → arrêt immédiat du comptage et suppression des compteurs (`usageDays`) par une callable. La suppression de compte existante purge aussi `usageDays`. Les jours de plus de 60 jours sont supprimés par le calcul de nuit (on n'en lit que 30). *(appels du concepteur)*

**Moins de 15 ans : bloqué.** *(décision utilisateur)* L'opt-in n'est pas proposé à un compte joueur d'au moins une équipe « moins de 15 ans » du club (même détection que l'entrée « Mes parents » : `myHasUnder15TeamProvider`, à porter côté Functions) ; il voit le classement sans y entrer (« Réservé aux 15 ans et plus »). Le calcul de nuit applique la même règle et ignore l'usage d'un tel compte, même si `usageStatsOptIn` est vrai.

**Mesure (app).** Seulement si `usageStatsOptIn` : un service d'usage écoute le cycle de vie de l'app (`AppLifecycleState`). Une **ouverture** = passage au premier plan après au moins 30 s en arrière-plan (ou démarrage à froid). Le **temps** = durée cumulée au premier plan, sessions plafonnées à 2 h (un écran oublié ouvert ne compte pas des heures). Écriture au passage en arrière-plan : `FieldValue.increment` sur `users/{uid}/usageDays/{yyyymmdd}` `{ seconds, opens }` (jour Europe/Paris). Pas de PostHog, pas d'autre donnée. *(appels du concepteur)*

**Règles.** `usageDays` : lecture et écriture par le propriétaire seulement ; écriture limitée aux clés `seconds` et `opens`, valeurs entières positives et bornées (≤ 86 400 s et ≤ 500 ouvertures par jour). Le calcul de nuit lit via l'Admin SDK.

**Trophées** (comptes d'équipe ayant opté, fenêtre 30 jours ; un membre sans compte ou sans opt-in n'apparaît pas ; seuil : au moins 1 jour mesuré) :

| Trophée | Classement | Valeur |
|---|---|---|
| Le plus accro | secondes cumulées | « 14 h 20 » |
| Le plus fidèle | ouvertures cumulées | « 182 ouvertures » |

Le compte d'un membre = `members/{id}.accountUid`. Moins de 2 membres ayant opté dans l'équipe → les deux trophées affichent un état « Rejoins la course » (personne à comparer), qui sert aussi d'entrée vers l'opt-in.

### 3. Le doigt d'or (clicker caché)

**Accès.** Trophée « Le doigt d'or » dans la liste de l'équipe, avec le classement des records. Le tap sur la tuile ouvre le jeu au lieu du classement complet ; le classement complet reste accessible dans le jeu. Seul un **joueur de l'équipe** (`teams.playerIds`), avec un compte, en vue « Moi », peut jouer ; les autres voient le classement. *(appel du concepteur)*

**Partie.** Compte à rebours 3-2-1, 10 s de taps sur une grosse cible (`ViroPressable`, `ViroHaptics.selection` à chaque tap, compteur animé), écran de fin avec score, record perso, rang dans l'équipe. Une partie par **semaine ISO, lundi 0 h Europe/Paris**, par compte et par club (pas par équipe). Après la partie : « Prochaine partie lundi ».

**Deux callables** (doublées prod / dev), pour que lancer puis abandonner une partie consomme la semaine :
- `startLockerClicker { clubId }` : refus si le compte n'est joueur d'aucune équipe du club (sparrings compris : ce sont des joueurs) ou si la semaine est déjà consommée ; sinon marque `lastWeek` et renvoie un `gameId`. *(appel du concepteur)*
- `submitLockerClicker { clubId, gameId, taps, durationMs }` : refus si le `gameId` ne correspond pas à la partie de la semaine ou a déjà été soumis, si `durationMs` n'est pas dans [9 500, 12 000] ou si `taps > 200` (20 par seconde, garde-fou autoclicker). Un score refusé ne rend pas la partie (la semaine reste consommée) ; l'écran de fin dit « Score non retenu » sans accuser. *(appel du concepteur)*
- `submitLockerClicker` :
- en transaction : met à jour `lockerClicker/{memberId}` `{ best, bestAt, lastWeek, plays }`, puis, si le record perso progresse, `lockerStats/{teamId}/clicker/records` `{ entries: { <memberId>: { best, at, name, photoUrl } } }` pour chaque équipe où il joue ;
- renvoie `{ best, rank, accepted }`.
La saison : un club n'a pas d'identifiant de saison, seulement `seasonEndDate`. Clé de saison = `seasonEndDate` du club au moment de la partie (format `yyyy-mm-dd`, ou `none`) stockée avec chaque record ; quand l'admin repousse la fin de saison (nouvelle saison), les records d'une autre clé ne sont plus affichés et le premier score de la nouvelle saison repart de zéro. *(appel du concepteur)* Rattrapage : le calcul de nuit recopie le record de saison de chaque joueur dans `clicker/records` des équipes où il joue (cas d'un joueur arrivé dans une équipe après son record) et retire ceux qui n'y jouent plus.

**Règles.** `lockerClicker/{memberId}` : lecture par le propriétaire du compte, écriture par les Functions seulement. `lockerStats/{teamId}/clicker/records` : même lecture que `lockerStats/{teamId}`, écriture par les Functions seulement.

### 4. Calcul de nuit

`computeLockerStats` ajoute à `lockerStats/{teamId}` :
- `players.<id>.reactivity { medianDelaySec, avgLeadSec, unanswered }` ; piquant coupé → seulement `avgLeadSec`, `trophies.quickest` réduit aux 3 premiers, pas de `trophies.slowest` ;
- usage ignoré pour les comptes d'une équipe de moins de 15 ans ;
- `players.<id>.usage { seconds, opens }` seulement pour les comptes ayant opté ;
- `trophies.quickest`, `trophies.slowest?`, `trophies.mostTime`, `trophies.mostOpens` (mêmes `RankEntry`).
Lectures supplémentaires : `usageDays` des comptes ayant opté de l'équipe (requête par compte sur 30 jours, en parallèle, bornée). Un compte qui retire son opt-in disparaît au calcul suivant et ses compteurs sont déjà supprimés.

### 5. App

Nouvelles clés de trophée (`LockerTrophyKey`), textes et unités dans `AppCopy.clubLocker` (titres : « L'éclair », « Le retardataire », « Le plus accro », « Le plus fidèle », « Le doigt d'or »), icônes `ViroIcons` (éclair, sablier, téléphone, porte / main). Le doigt d'or est lu en direct (stream de `clicker/records`), les autres viennent du document de nuit. Copy du bandeau analytics (`app_copy_settings.dart`) passée à la première personne.

### 6. Analytics

Nouveaux événements (plan `docs/analytics_events.csv`) : `locker_usage_optin` (`accepted: bool`), `locker_clicker_played` (`score`, `personal_best: bool`), sans nom ni identifiant de membre.

### 7. Tests

Functions : réactivité (première réponse vs dernière modification, sans réponse = maximum, événement sans `createdAt` ignoré, médiane), usage (seuls les comptes ayant opté, plafond), callable clicker (limite hebdo, bornes de durée, garde-fou, record seulement s'il progresse, multi-équipes). Règles : `usageDays` propriétaire seul et bornes ; `lockerClicker` ; `clicker/records`. App : modèles, vue (trophées masqués selon piquant et opt-in), service d'usage (ouverture après 30 s, plafond 2 h), écran du jeu, feuille d'opt-in.

## Laissé au constructeur

Mise en page du jeu (dans l'esprit de la maquette du vestiaire), animation du compteur, emplacement exact de l'interrupteur d'usage dans les réglages, mécanisme de remise à zéro de saison du clicker, découpage des fichiers.
