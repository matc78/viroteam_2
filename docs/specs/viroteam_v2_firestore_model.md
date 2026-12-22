# ViRoTeam — Modèle de données Firestore (v2 simplifié)

> **Référence Cursor** — Ce fichier décrit l'architecture Firestore de l'app ViRoTeam.
> Il remplace tous les schémas legacy. Toujours s'y référer avant d'écrire ou de lire des données.

---

## Philosophie générale

- **Source de vérité des droits club** : `clubs/{clubId}/members/{memberId}.permissions` (spec [`viroteam_v2_permissions_spec.md`](viroteam_v2_permissions_spec.md)) — jamais `users/{uid}.memberClubIds` (c’est un index).
- **Parent** : relation `members/{memberId}/guardians/{parentUid}` + index `users.parentLinks` — jamais `role: parent`.
- **Pas de duplication** : les listes `admins[]`, `coaches[]`, `members[]` dans le doc club sont supprimées
- **Une page par club** : on charge `members/{uid}` une seule fois pour connaître les droits, puis on affiche/masque les sections
- **Streams temps réel** : utiliser les streams Firestore pour les scores, présences, et brackets de tournoi

---

## Collections et schémas

---

### `users/{uid}`
> Profil global. Rôle **club** : `members/{memberId}`. Liens parent : `parentLinks` (index) + sous-collection `guardians`.

| Champ | Type | Description |
|---|---|---|
| `uid` | string | Identifiant Firebase Auth |
| `email` | string | Email brut |
| `emailNorm` | string | Email normalisé (lowercase) |
| `firstName` | string | |
| `lastName` | string | |
| `displayName` | string | |
| `phone` | string | |
| `avatarUrl` | string | URL Firebase Storage |
| ~~`fcmToken`~~ | — | Remplacé par sous-collection `fcmTokens` (multi-appareils) |
| `memberClubIds` | array | Ids des clubs où le compte a une fiche `members/{uid}` — seul index des clubs, écrit par les Cloud Functions (arrivée, création de club, retrait) |
| `parentLinks` | array | Index session parent : `[{ clubId, memberId, relation, status }]` — **pas** un rôle club. Source de vérité : `members/{memberId}/guardians/{parentUid}`. Spec : [`viroteam_v2_parents_spec.md`](viroteam_v2_parents_spec.md). |
| `notificationPreferences` | map | `{ events, weeklyDigest, announcements, fees, rsvp, rsvpTeammates, standings, standingsClub, chat }` — booléens, défaut `true` sauf `rsvpTeammates` et `standingsClub` (`false`) ; `coachSummaryTiming` : `'j2' | 'eve' | 'day'` (moment du bilan des réponses pour les coachs, défaut `'eve'`) |
| `flags` | map | `{ profileCompleted, disabled, chatMessaging? }` — `chatMessaging: true` = accès anticipé messagerie (console / Admin SDK uniquement ; pas d’auto-grant client) |
| `legal` | map | `{ termsAcceptedAt, termsVersion }` — trace d’acceptation CGU / privacy à la création du compte (version ex. `"2026-09"`) ; immuable après create (rules) |
| `createdAt` | timestamp | |
| `updatedAt` | timestamp | |
| `lastConnectionAt` | timestamp | |

#### `users/{uid}/fcmTokens/{tokenHash}`
> Tokens push FCM (app iOS/Android + web). Écrits uniquement via Cloud Functions (`registerFcmToken`).

| Champ | Type | Description |
|---|---|---|
| `token` | string | Token FCM brut |
| `platform` | string | `ios` \| `android` \| `web` |
| `updatedAt` | timestamp | |

#### `fcmTokenIndex/{tokenHash}`
> Index serveur (Admin SDK) : ownership unique d’un token → `uid`. Empêche la livraison croisée entre comptes sur un même appareil.

**⚠️ Champs supprimés (legacy) :**
- `roles` (map legacy multi-rôles)
- `profileSummaries`, puis `clubMemberships` → remplacés par `memberClubIds`
- `trainingStats` → calculé depuis `events.attendance`
- `activeContext` → géré en mémoire côté app
- `hasPendingRequest`, `lastClubRequested` → plus de demande d’adhésion (invitation uniquement)

---

### `clubs/{clubId}`
> Informations générales du club.

| Champ | Type | Description |
|---|---|---|
| `name` | string | Nom du club |
| `city` | string | |
| `postalCode` | string | |
| `address` | string | |
| `sport` | string | |
| `contactEmail` | string | |
| `phone` | string | |
| `description` | string | |
| `logoUrl` | string? | Logo du club (Firebase Storage) |
| `brandColorHex` | string? | Couleur d'identité (ex. `#1E88E5`) |
| ~~`objectives`~~ | — | Déplacé vers `retour_user` (type `club_setup_objectives`) |
| `practiceLocations` | array | `[{ name, address? }]` — lieux de pratique |
| `adminIds` | array | Liste des uids ayant le rôle admin |
| `memberCount` | number | Compteur membres actifs |
| `seasonEndDate` | timestamp | Fin de saison |
| `paymentMethods` | map | Moyens de paiement configurés |
| `createdAt` | timestamp | |
| `updatedAt` | timestamp? | |

**⚠️ Champs supprimés (legacy) :**
- `admins[]`, `coaches[]`, `members[]` → tout est dans la sous-collection `members/{uid}`

---

### `clubs/{clubId}/members/{uid}`
> **Source de vérité des droits club**. Une fiche liée à un compte vit à `members/{uid}` (une seule clé membre). Parent n’est **pas** un rôle ici. Les champs d’accès (`permissions`, `coachTeamIds`, `teamIds`, `accountUid`) sont écrits par les Cloud Functions seules.

| Champ | Type | Description |
|---|---|---|
| `accountUid` | string? | Auth uid si la fiche est liée à un compte (égal à l’id du doc) — seul lien au compte |
| `permissions` | array | Droits club (catalogue `shared/permissions_catalog.json`) |
| `coachTeamIds` | array | Équipes entraînées, dérivées de `teams.coachIds` (trigger) |
| `status` | string | `'active'` \| `'inactive'` |
| `teamIds` | array | Équipes de la fiche (joueur ou coach), dérivées des rosters (trigger) |
| `snapshot` | map | `{ displayName, avatarUrl, email }` dénormalisé |
| `joinedAt` | timestamp | |
| `updatedAt` | timestamp | |

**Sous-objet conditionnel pour les joueurs :**
```
playerInfo: {
  license: string,
  categories: string[]
}
```

> Supprimés : `role`, `coachInfo`, `userId`, `memberId` (la clé est l’id du doc).

### `clubs/{clubId}/members/{memberId}/guardians/{parentUid}`

> Source de vérité du lien parent → enfant. Spec : [`viroteam_v2_parents_spec.md`](viroteam_v2_parents_spec.md).  
> Identité : `(parentUid, clubId, memberId)`. Pas un rôle club. Écriture des deux faces (ce doc + `users.parentLinks`) via Cloud Function.

| Champ | Type | Description |
|---|---|---|
| `parentUid` | string | Auth uid de l’adulte (également id du doc) |
| `clubId` | string | |
| `memberId` | string | Fiche licencié enfant |
| `relation` | string | V1 : `parent`. Plus tard : `grandparent` \| `tutor` |
| `status` | string | `pending` \| `active` \| `revoked` |
| `permissions` | map | `{ canView, canRsvp, canPay }` — V1 tout `true` |
| `invitedBy` | string | uid admin |
| `createdAt` | timestamp | |
| `revokedAt` | timestamp? | |

V1 produit : au plus un guardian `active` ou `pending` par `memberId` (`maxActiveGuardiansPerMember = 1`). N enfants par parent = N documents (clubs éventuellement distincts).

---

### `clubs/{clubId}/teams/{teamId}`
> Équipes du club.

| Champ | Type | Description |
|---|---|---|
| `name` | string | Nom de l'équipe |
| `category` | string | Ex: U12, Seniors… |
| `playerIds` | array | UIDs des joueurs |
| `coachIds` | array | UIDs des coachs |
| `pendingPlayerIds` | array | Invités sans compte (`pending_members`) |
| `sparringIds` | array? | Sparrings : sous-ensemble de `playerIds` (règles), non convoqués par défaut aux matchs (création, import FFVB) ; le trigger `onTeamWritten` les exclut des matchs à venir (sauf réponse « oui ») et les reconvoque quand ils redeviennent joueurs. Coach : selon `canManageTeamRoster` |
| `avatarUrl` | string | |
| `messagingLink` | string? | URL du groupe de discussion (ex. WhatsApp équipe) |
| `parentsMessagingLink` | string? | URL du groupe parents (ex. WhatsApp) |
| `federation` | map? | Lien de synchro fédérale, écrit par les Functions uniquement : `provider` (`ffvb` | `ffhb`), `url`, `season`, `pool`, `poolLabel`, `teamKey`, `teamName`, `excludedMemberIds`, `linkedBy`, `linkedAt`, `lastSyncAt`, `lastSyncStatus`, `lastSyncError`, `lastManualSyncAt`, plus selon le fournisseur : FFVB `codent` ; FFHandball `seasonSlug`, `level`, `competition`, `competitionId`, `extTeamId`, `extStructureId`. Sous-collection `federation/standings` (`provider`, `poolLabel`, `teamKey`, `poolKey`, `rows[]`, `fetchedAt`) et `federation/matches` (`provider`, `teamKey`, `matches[]`, `fetchedAt`). Lignes de classement : champs volley (sets, 3-0/3-1…) à 0 hors volley, plus `drawn`, `scoreFor`, `scoreAgainst`, `recentResults` (`win` | `draw` | `loss`). Voir `viroteam_v2_federation_sync_spec.md` |
| `createdAt` | timestamp | |
| `updatedAt` | timestamp | |

---

### `clubs/{clubId}/events/{eventId}`
> Entraînements, matchs, tournois, autres.

| Champ | Type | Description |
|---|---|---|
| `type` | string | `'training'` \| `'match'` \| `'tournament'` \| `'meeting'` \| `'other'` |
| `title` | string | |
| `location` | string | |
| `teamIds` | array | Équipes concernées |
| `allTeams` | bool | Si l'event concerne tout le club |
| `date` | timestamp | |
| `startTime` | string | Format HH:mm |
| `endTime` | string | Format HH:mm |
| `teamMemberIds` | array | Audience de l'événement (ajout → push « Nouvelle convocation » si ≤ 7 j, hors séries sauf réintégration) |
| `excludedMemberIds` | array? | Joueurs retirés par le coach : absents de `teamMemberIds`, événement masqué pour eux (et leurs parents), jamais reconvoqués par la synchro roster. Écrit à la création (match) ou via la callable `updateEventConvocations` |
| `rsvp` | map | `uid → 'yes' \| 'no' \| 'maybe' \| 'none'` |
| `attendance` | map? | Legacy, plus écrit (règles : refusé à tous les clients). Réponses v1 (`uid → 'yes' \| …`) relues comme RSVP si `rsvp` n'a pas d'entrée ; les entrées de l'ancien appel coach (`{ status, markedBy, markedAt }`) sont ignorées |
| `creatorId` | string | |
| `createdAt` | timestamp | |
| `canceled` | bool | Annulation soft |
| `source` | string? | Import fédération (`ffvb`) ; absent = event manuel (hard delete autorisé) |
| `federationPendingChange` | map? | Patch FFVB en attente tant que l’event reste annulé (Functions) : `patch`, `summary`, `matchCode`, `fingerprint`, `detectedAt` ; effacé quand la proposition est périmée ou au rétablissement |
| `dateId` | string | `YYYYMMDD` (calendaire) |
| `meetingLocation` | string? | Lieu de RDV (suivi pour la push « modifié », comme `meetingTime`) |
| `seriesId` | string? | Série récurrente (pas de push « Nouvelle convocation ») |
| `importantReminder` | bool? | Rappel J-7 en plus (event important : tournoi, AG…) |
| `reminderSentJ7` | bool? | Rappel J-7 déjà envoyé / couvert (Functions) |
| `reminderSentJ2` | bool? | Rappel J-2 déjà envoyé / couvert (Functions) — inclut bilan des coachs réglés sur J-2 + relance peut-être |
| `reminderSentCoachEve` | bool? | Bilan coach de la veille déjà envoyé (18h30, events de 10h et plus ; Functions) |
| `reminderSentDay` | bool? | Rappel jour J déjà envoyé (8h00, ou la veille 18h30 si début avant 10h00) |
| `lastManualPushAt` | timestamp? | Rate-limit envoi manuel (1/h) |
| `rsvpNotifyPending` / `rsvpNotifyDueAt` | map / timestamp? | File de push RSVP (debounce 5 s, Functions) |
| `modifiedNotifyPending` / `modifiedNotifyDueAt` | map / timestamp? | Champs modifiés regroupés 10 min (2 min le jour J) avant la push « modifié » (Functions) |

> Les présences reposent uniquement sur **`rsvp`** (« présent » = a répondu oui ; une réponse corrigée par le coach compte) — l'appel coach (`attendance`), `sessionAttendance` et la collection `training_attendances` sont supprimés.

### `clubs/{clubId}/planning_notices/{noticeId}`

> Notices FFVB à acquitter / rétablir (écritures Functions seulement).

| Champ | Type | Description |
|---|---|---|
| `kind` | string | `ffvb_applied` \| `ffvb_restore` |
| `eventId` | string | |
| `teamId` / `teamIds` | string / array | |
| `summary` | string | Résumé FR des changements |
| `changes` | array | `{ field, from, to }` |
| `pendingPatch` | map? | Patch à appliquer au rétablissement |
| `recipientMemberIds` | array | Destinataires |
| `pendingMemberIds` | array | Destinataires n’ayant pas encore traité la notice (seul champ requêté par les clients) : retiré à l’acquittement, vidé à la clôture |
| `ackedBy` | map | `uid → timestamp` |
| `resolvedAt` / `resolvedBy` | timestamp? / string? | Clôture d’une notice `ffvb_restore` (match rétabli, proposition périmée ou remplacée) |
| `createdAt` | timestamp | |

Id déterministe `{kind}_{eventId}_{empreinte du patch}` : une notice (et une push « rétablir ») par modification distincte, jamais à chaque synchro.

---

### `clubs/{clubId}/tournaments/{tournamentId}`
> Tournoi ou championnat.

| Champ | Type | Description |
|---|---|---|
| `name` | string | |
| `type` | string | `'tournament'` \| `'championship'` |
| `status` | string | `'draft'` \| `'active'` \| `'finished'` |
| `linkedEventId` | string? | Événement club lié (optionnel) |
| `matchFormat` | map | `{ type: 'time'\|'points'\|'sets', value: number }` |
| `playersPerTeam` | number | Nb de joueurs par équipe |
| `structure` | map | Voir détail ci-dessous |
| `teamGeneration` | map | `{ method: 'window'\|'manual', driftFactor: number, swapHistory: [] }` |
| `createdBy` | string | UID admin |
| `createdAt` | timestamp | |

**Détail `structure` :**
```
structure: {
  phases: [
    { type: 'group', groups: [], nbQualifiedPerGroup: number },
    { type: 'group', groups: [], nbQualifiedPerGroup: number },  // phase inter (optionnel)
    { type: 'knockout', rounds: [] }
  ],
  loserBracket: {
    enabled: bool,
    type: 'knockout',
    rounds: []
  }
}
```

#### Sous-collection : `tournament_teams/{teamId}`

| Champ | Type | Description |
|---|---|---|
| `name` | string | Nom de l'équipe |
| `playerIds` | array | UIDs des membres du club |
| `colorHex` | string | Couleur d'affichage |

#### Sous-collection : `tournament_matches/{matchId}`

| Champ | Type | Description |
|---|---|---|
| `phaseId` | string | Phase à laquelle appartient ce match |
| `teamAId` | string | |
| `teamBId` | string | |
| `scoreA` | number | |
| `scoreB` | number | |
| `status` | string | `'scheduled'` \| `'inProgress'` \| `'finished'` |
| `scheduledAt` | timestamp | |

#### Sous-collection : `tournament_phases/{phaseId}`

| Champ | Type | Description |
|---|---|---|
| `type` | string | `'group'` \| `'knockout'` |
| `order` | number | Position dans le tableau phases[] |
| `groups` | array | Groupes / poules de cette phase |
| `nbQualifiedPerGroup` | number | |

---

### `clubs/{clubId}/pending_members/{docId}`
> Invités sans compte utilisateur.

| Champ | Type | Description |
|---|---|---|
| `email` | string | |
| `firstName` | string | |
| `lastName` | string | |
| `invitationStatus` | string | `'pending'` \| `'accepted'` \| `'declined'` |
| `teamIds` | array | Équipes dans lesquelles ils sont invités |
| `invitedBy` | string | UID admin |
| `invitedAt` | timestamp | |

---

### `clubs/{clubId}/announcements/{docId}`

| Champ | Type | Description |
|---|---|---|
| `senderId` | string | |
| `senderFirstName` | string | |
| `senderLastName` | string | |
| `message` | string | |
| `targetType` | string | `'all'` \| `'team'` |
| `targetIds` | array | |
| `durationDays` | number | |
| `createdAt` | timestamp | |

---

### `retour_user/{docId}` (collection racine)
> Retours et intentions utilisateur (hors doc club).

| Champ | Type | Description |
|---|---|---|
| `userId` | string | Auteur |
| `clubId` | string? | Club concerné (après création) |
| `type` | string | Ex. `club_setup_objectives` |
| `objectives` | array | Clés objectifs (`planning`, `attendance`, …) |
| `objectivesLabels` | array | Libellés FR dénormalisés |
| `clubName` | string? | |
| `clubSport` | string? | |
| `createdAt` | timestamp | |

> Les objectifs d'onboarding ne sont **pas** dupliqués sur `clubs/{clubId}` — ils vivent ici.

---

### `app_config/mobile` (collection racine)
> Version minimale exigée de l'app mobile (mise à jour obligatoire). Lecture publique (avant connexion), écriture console uniquement. Un doc par base (`v2-dev`, `v2-prod`).

| Champ | Type | Description |
|---|---|---|
| `minVersionAndroid` | string? | Ex. `2.2.7` — en dessous, l'app Android affiche l'écran « Va télécharger l'update ! » |
| `minVersionIos` | string? | Idem iOS |

> Champ absent, vide ou illisible → aucun blocage.

---

## Collections supprimées (legacy)

| Collection | Raison |
|---|---|
| `users.roles` (map), puis `users.clubMemberships` | Remplacés par `users.memberClubIds` |
| `join_requests/{requestId}` | Demandes de rôle supprimées (droits attribués par un admin) |
| `clubs/{clubId}/member_accounts` | Une seule clé membre (`members/{uid}`) |
| `users.trainingStats` | Calculé depuis `events.attendance` |
| `users.activeContext` | Géré en mémoire côté app |
| `clubs.admins[]` / `coaches[]` / `members[]` | Tout dans `members/{uid}` |
| `training_attendances/{docId}` | Fusionné dans `events.attendance` |
| `fee_settings/default` | Remplacé par `fee_seasons` uniquement |
| `member_fees/{uid}` (racine club) | Remplacé par `fee_seasons/.../member_fees` |

---

## Logique d'affichage par rôle (une page par club)

Charger `clubs/{clubId}/members/{uid}` une seule fois à l'ouverture du club.
Afficher/masquer les sections selon `member.role` :

| Section | Player | Coach | Admin |
|---|:---:|:---:|:---:|
| Mes matchs / entraînements | ✅ | ✅ | ✅ |
| Voir les tournois | ✅ | ✅ | ✅ |
| Pointer les présences | ❌ | ✅ | ✅ |
| Gérer les équipes | ❌ | ✅ | ✅ |
| Gérer les tournois | ❌ | ❌ | ✅ |
| Gérer les membres | ❌ | ❌ | ✅ |
| Cotisations | ❌ | ❌ | ✅ |

> L’adulte lié (parent) n’a pas de colonne ici : ce n’est pas un rôle `members`. Accueil famille = planning / RSVP / cotisation de l’**enfant** (`memberId` cible). Spec : [`viroteam_v2_parents_spec.md`](viroteam_v2_parents_spec.md).

---

## Cotisations (multi-saisons)

```
clubs/{clubId}/fee_seasons/{seasonId}
  ├── seasonLabel, isActive, tiers[], paymentInstructions
  ├── paymentDeadlineAt, currency
  └── member_fees/{uid}
        ├── status: 'non_configure' | 'exonere' | 'a_payer' | 'partiel' | 'paye' | 'en_retard'
        ├── tierId, amountPaidCents, customAmountCents
        └── notesAdmin
```

---

## Équipement (inchangé)

```
equipment/{id}              → stock : name, category, condition, quantity, prix, caution
equipmentCatalog/{id}       → catalogue prêtable : maxQuantity, price, maxLoanDurationDays
equipment_loans/{id}        → prêts actifs : status, dates
equipment_loan_requests/{id}→ demandes joueurs : status
equipment_loan_change_requests/{id} → modifications en cours
```

---

*Dernière mise à jour : août 2026*
