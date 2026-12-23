# ViroTeam v2 — Conventions projet

Document de référence pour les humains et les agents IA.  
Constantes machine : `lib/config/project_config.dart`.  
Changelog : [`CHANGELOG.md`](CHANGELOG.md).  
Specs produit : [`docs/specs/`](docs/specs/).  
Règles Cursor : [`.cursor/rules/`](.cursor/rules/) (`coding-standards`, `reuse-and-ui`, `git-commits`).

---

## 1. Réutilisation maximale

**Avant d’écrire du code neuf**, chercher dans :

| Source | Chemin |
|--------|--------|
| Widgets communs | `lib/widgets/common/` |
| Tuiles / listes | `lib/widgets/lists/` |
| Thème & motion | `lib/config/viro_*.dart` |
| Services / models | `lib/services/`, `lib/models/` |

**Règles :**

- Réutiliser ou **adapter** un composant existant avant d’en créer un nouveau.
- Un widget validé remplace toute copie inline dans une page.
- Pas de duplication de logique métier : elle vit dans `lib/services/`.
- Si un morceau est partagé par 2+ features → envisager `packages/viro_core` plus tard.

---

## 2. Thème & harmonisation visuelle

Référence technique : `lib/config/viro_theme.dart`, `viro_palette.dart`, `viro_colors.dart`, `viro_motion.dart`, `viro_icons.dart`.

### Clair / sombre (obligatoire)

- L’app a deux thèmes : `ViroTheme.light` et `ViroTheme.dark`, chacun avec sa `ViroPalette` (`ThemeExtension`). L’utilisateur choisit Système / Clair / Sombre dans Paramètres > Apparence (`themeModeProvider`, persisté sur l’appareil).
- Couleurs neutres et de marque → **`context.viroPalette`** : `background`, `surfaceCard`, `surfaceSubtle`, `textPrimary`, `textSecondary`, `textMuted`, `border`, `brandText`, `accent`, `accentFill` (fond de bouton plein), `accentSoft`…
- **Interdit** dans `lib/features`, `lib/widgets`, `lib/screens` : `ViroColors.gray*`, `primary*`, `surface*`, `scaffold*` (resteraient clairs en sombre). Garde-fou : `test/theme_palette_usage_test.dart`.
- Restent des constantes `ViroColors` (identiques dans les deux modes) : `sport*`, `success` / `warning` / `error` (texte : `palette.errorText`…), couleurs d’identité des rôles (`ViroColors.role*`), `white` posé sur un fond vif.
- Couleur de marque club en texte ou icône → `palette.readableAccent(color)` (éclaircie si trop foncée en sombre).
- Couleur d’une catégorie d’équipe → `TeamCategoryTone` (`lib/config/viro_team_category_tones.dart`, mêmes valeurs que les `--tone-*` du portail), attribuée par `assignTeamCategoryTones` (`features/teams/utils/team_category_groups.dart`) ou lue via `teamCategoryTonesProvider(clubId)` : une catégorie a la même couleur dans l’app et sur le portail.

```dart
// ✅ Bon
final palette = context.viroPalette;
Text(label, style: textTheme.bodySmall?.copyWith(color: palette.textSecondary));

// ❌ Mauvais — reste gris foncé sur fond sombre
Text(label, style: textTheme.bodySmall?.copyWith(color: ViroColors.gray600));
```

### Structure d’écran (obligatoire)

- **Toujours** `ViroScaffold` + `ViroAppBar` — **jamais** `Scaffold` / `AppBar` Material bruts sur un écran métier.
- Fond : `palette.background` (blanc en clair, bleu nuit en sombre) + formes décoratives colorées (cercles bleu clair / sport, déjà dans `ViroScaffold`, accord portail web).
- **Interdit** : bandeau / AppBar / header en **bleu opaque plein** (`primary800` en fond d’écran ou d’AppBar).

```dart
// ✅ Bon
ViroScaffold(
  appBar: ViroAppBar(title: Text(AppCopy.planning.screenTitle)),
  body: …,
)

// ❌ Mauvais
Scaffold(
  appBar: AppBar(backgroundColor: ViroColors.primary800), // trop lourd, pas harmonieux
  …
)
```

### Répartition des couleurs

| Usage | Comment |
|--------|---------|
| Fond d’écran | `palette.background` + formes décoratives via `ViroScaffold` |
| AppBar | `ViroAppBar` transparente (laisse voir le fond), titre `palette.brandText`, icônes `palette.accent` (thème) |
| Cartes / listes | `ViroCard`, fond `palette.surfaceCard`, bordure `palette.cardBorder` légère |
| Bleu fort (`palette.accent` / `accentFill`) | Boutons primaires, liens, accents, badges — **pas** en plein écran |
| Badges rôles | `ViroRoleBadge` (pilule douce : fond teinté de la couleur du rôle, texte de la même couleur, sans dégradé ni halo ; Membre en gris teinté ; Sparring en gris argent avec liseré, vue équipe seulement) ; un seul rôle — le principal — par ligne de liste |

### Composants UI à réutiliser

| Besoin | Widget |
|--------|--------|
| Page complète | `ViroScaffold` |
| En-tête | `ViroAppBar` |
| Carte / bloc | `ViroCard`, `ViroStatsCard` |
| Badge rôle | `ViroRoleBadge` |
| Badge de statut / étiquette | `ViroStatusBadge` (neutral / info / success / warning / danger) |
| Compteur (non-lus, en attente) | `ViroCountBadge` (bleu accent, « 99+ », `danger` réservé au retard) — jamais `Badge` Material (garde-fou `test/badge_usage_test.dart`) |
| Pastille « du nouveau », sans nombre | `ViroNewDot` (coin haut droit d'une icône ou d'une carte ; rouge, exception voulue au « rouge réservé au retard » ; sur une icône : `iconOverhang`) ; nouveautés de version : `hasUnseenReleaseProvider`, effacée à l'ouverture de « Quoi de neuf » |
| Puce de filtre | `ViroFilterChip` |
| Point de catégorie d’équipe | `ViroTeamCategoryDot` |
| Icône | `ViroIcon` + `ViroIcons.*` |
| Bouton icône / FAB | `ViroFloatingIconButton`, `ViroFloatingActionButton` |
| Tap avec animation | `ViroPressable` |
| Bouton pleine largeur | `ElevatedButton` / `OutlinedButton` (thème) |
| Avatar de conversation (DM, groupe, canal) | `ViroConversationAvatar` (tailles `ViroChat.avatar*`) |
| Guide pas à pas (spotlight) | `ViroGuideTarget` (ancre autour du seul bouton à toucher : tout le reste de l'écran est bloqué) + `ViroGuideOverlay`, dimensions `ViroGuide` ; parcours du lancement de club : `ClubGuideController` / `ClubGuideHost` (`lib/features/guide/`) |
| Fiche du mode d'emploi | catalogue `manualCatalog` (`lib/features/manual/data/`), textes `AppCopy.manual`, dimensions `ViroManual` ; captures générées par `node tool/build_manual_captures.mjs` depuis `docs/captures/` (jamais retouchées à la main) ; écran modifié = capture et fiche à jour ; « Y aller » suit les droits réels (`ManualRequirement`) |
| Nouveautés par version (« Quoi de neuf » du mode d'emploi) | `distribution/release-notes/X.Y.Z.txt`, embarqués dans l'app et lus par `AppReleaseNotesService` : une ligne « - » par nouveauté, jamais recopiés dans `AppCopy` (seule exception à la règle des textes) |
| Retour haptique | `ViroHaptics` (voir « Retour haptique ») |
| Sélection (cocher / décocher) | `ViroSelectableRow` (ligne de liste), `ViroSelectionMark` (coche seule) — voir « Sélection » |
| Icône sur mesure | `ViroGlyphIcon` + `ViroGlyph` (voir « Icônes ») |

### Sélection

- Jamais de `Checkbox` / `CheckboxListTile` Material dans l’UI (garde-fou `test/selection_usage_test.dart`).
- Coche ronde **`ViroSelectionMark`** (`lib/widgets/common/viro_selection_mark.dart`) : anneau au repos, disque plein + coche tracée si sélectionné, tiret si partiel (`value: null`). Purement visuelle : la ligne qui la porte gère tap et sémantique.
- Ligne de liste sélectionnable → **`ViroSelectableRow`** : fond teinté (`ClubAccentStyle.chipFill`) et nom en semi-gras quand sélectionnée, **sans hauteur en plus** (une info d’état va sur la même ligne, pas en sous-titre) ; un nouveau tap rend la forme d’origine ; `ViroHaptics.selection()` intégré. Une tuile qui est déjà une `ViroCard` met la ligne dedans avec `padding: EdgeInsets.zero` et passe `borderColor` d’accent quand sélectionnée.
- Choix riches (droits d’une fiche) → cartes sélectionnables avec icône sur mesure (`MemberPermissionListTile`).
- Dimensions et durées : **`ViroSelection`** (`lib/config/viro_selection.dart`). Interrupteurs (`Switch`) réservés aux réglages on/off.

### Messagerie : tokens partagés app ↔ portail

- Dimensions du chat (rayons et marges de bulle, largeur max 78 %, écart entre messages, rayon de citation, tailles d’avatar) → **`ViroChat`** (`lib/config/viro_chat.dart`) dans l’app, variables **`--chat-*`** (`portal/src/app/globals.css`) dans le portail. Mêmes noms, mêmes valeurs : toute nouvelle valeur est ajoutée des deux côtés.
- Fond du fil : `ViroChat.threadBackgroundAsset` (app), `--chat-thread-background` (portail).
- Bulles : les miennes sur `palette.accentFill` / texte `palette.onAccent` (portail : `--chat-bubble-mine-bg` / `--chat-bubble-mine-text`), celles des autres sur `surfaceCard` avec la bordure de rôle. Regroupement (même règle des deux côtés, testée : `chatThreadGroupPositions` ↔ `messageGrouping.ts`) : même expéditeur, même jour, moins de 5 min, pas de séparateur, ni supprimé ni sondage ; nom sur le premier, avatar et coin « queue » sur le dernier, écart `messageGroupGap` / `--chat-message-group-gap` (2 px).
- Photos : 220 px de large, hauteur au ratio bornée 120–320 px (`chatThreadImageSize` ↔ `messageImageLayout.ts`, tokens `ViroChat.image*` / `--chat-image-*`).
- Recherche dans le fil : compteur « n / total » où 1 = résultat le plus récent, sur les deux plateformes.
- Points de rupture du chat : 767 px (mobile : page Messages en bascule liste ↔ fil) et 1024 px (panneaux par-dessus le fil) uniquement — `ChatBreakpoints` (`portal/src/lib/chat/chatBreakpoints.ts`), vérifié par `chatBreakpoints.test.ts`.
- Portail : pas d’hexa en dur dans les modules CSS du chat (variables `--color-*` / `--chat-*`, vérifié par `cssColorTokens.test.ts`) ; briques communes (`iconBtn`, `search`, dialogues…) dans `chatShared.module.css` via `composes:` ; textes dans `src/lib/copy/chatCopy.ts`, mêmes clés que `app_copy_chat.dart` quand le sens est le même.

### Motion & ombres

- Durées et courbes → **`ViroMotion`** uniquement.
- Ombres cartes → `ViroMotion.cardShadow(palette)` (douce, teintée bleu en clair — pas d’ombre noire dure ; plus dense et neutre en sombre).
- Cartes / tuiles à accent ou bordure colorée → `ViroMotion.accentBorderTileShadow(palette, borderColor)` (halo teinté **en dark seulement** ; en clair = `cardShadow`). Passé automatiquement par `ViroCard` si `borderColor` ou `accentColor` est défini ; sinon brancher le helper sur le `DecoratedBox`.
- Boutons icône, menus, FAB → **`ViroPressable`** ou widgets flottants dédiés.
- Menus / sheets / dialogs → thème Material (`ViroMotion.elevationMenu`).
- Transitions d’écran : fade / Cupertino, pas de slides lourds.

### Retour haptique

- Toujours via **`ViroHaptics`** (`lib/config/viro_haptics.dart`), jamais `HapticFeedback` en direct (garde-fou `test/haptics_usage_test.dart`). Réglage « Vibrations » (Paramètres > Apparence, activé par défaut) respecté automatiquement.
- Vocabulaire : `confirm()` action rapide validée (RSVP, envoi de message, au tap, avant le réseau) ; `selection()` valeur d’un sélecteur qui change vraiment ; `threshold()` seuil de geste franchi (swipe, pull-to-refresh) ou appui long reconnu ; `success()` / `error()` résultat (toasts, échec de RSVP).
- Déjà branché dans les briques communes : `RsvpChoiceButton`, `ViroPressable.onLongPress`, `ViroSwipeToReveal`, `ViroRefreshIndicator`, `ViroStatusToast`. Appui long hors `ViroPressable` (`GestureDetector`, `InkWell`) → `onLongPress: ViroHaptics.longPress(action)`.
- Pas de vibration sur la navigation, les taps génériques, les formulaires, la réception de message, les animations, ni les confirmations destructives. `ViroSnackBar` (info neutre) reste muet. `Switch.adaptive` vibre déjà sur iOS : ne rien ajouter.

### Icônes

- [Phosphor](https://phosphoricons.com) via `ViroIcons` + `ViroIcon`.
- Pas de `Icons.*` Material dans les écrans.
- Nouvelle icône → l’ajouter dans `ViroIcons` (+ `ViroIcons.catalog` si pertinent).
- `ViroIcon` décorative (texte voisin) → pas de `semanticLabel` ; informative seule → `semanticLabel` obligatoire.
- Icônes dessinées pour ViroTeam (droits, fonctions) : SVG deux tons (trait 1,7 + aplat noir à 20 %, grille 24) dans `assets/icons/glyphs/`, déclarés dans **`ViroGlyph`** (`lib/config/viro_glyphs.dart`), rendus par **`ViroGlyphIcon`** (recolorée, mêmes règles `semanticLabel` que `ViroIcon`) et visibles dans l’écran design system. Phosphor reste la règle pour tout le reste.

### Accessibilité (pragmatique)

- Interactif **icon-only** → libellé accessible (`tooltip` / `ViroPressable.label` / `aria-label` côté portail).
- `ViroFloatingIconButton` exige toujours un `tooltip` (Tooltip + Semantics).
- Tuiles / cartes tappables → `semanticLabel` (ou texte enfant clairement annoncé), pas de double lecture.
- Cibles tactiles ≥ `ViroSpacing.minTouchTarget` (44).
- Portail : dialogs via `useDialogA11y` (focus + Escape) ; panneaux latéraux et fenêtres qui ne bloquent pas la page avec `modal: false` (pas de piège Tab, Escape seulement si le focus est dedans) ; menus déroulants (`aria-haspopup="menu"` + `role="menu"`) via `useMenuA11y` (flèches, Escape qui ne ferme que le menu) ; pas de `window.confirm`, confirmation dans l’UI ; formulaires sur le modèle Login (`label`, `aria-invalid`, `role="alert"`).
- Portail : action réservée au clic droit ou à l’appui long → aussi un bouton visible au survol et au focus clavier. Zone `aria-live` limitée à ce qui est nouveau (pas un fil entier).
- Smoke manuel : [`docs/A11Y_SMOKE.md`](docs/A11Y_SMOKE.md) ; recette messagerie avant ouverture : [`docs/CHAT_SMOKE.md`](docs/CHAT_SMOKE.md).

### Portail web — espace connecté

- Coquille unique `PortalShell` (`portal/src/components/shell/`) : sidebar (sélecteur de club, modules, Mon planning / Messagerie, compte) ; top bar + tiroir sous 960 px. `DashboardShell` / `FamilyShell` ne font que lui passer leurs entrées de nav.
- Primitives dans `portal/src/components/ui/` à utiliser avant d’en créer : `Card` / `CardHeader`, `PageHeader`, `StatTile` / `StatGrid`, `StatusBadge`, `CountBadge`, `RankBadge`, `ToneDot`, `EmptyState`, `ListRow` / `ListRows`, `ToggleRow` / `SettingRow`, `SegmentedChoice`, `Button` / `ButtonLink` / `TextLink`, `DateBadge`, `Icon`.
- Badges : un statut → `StatusBadge` (5 tons, jamais une classe `.badge` locale) ; un rôle → `RoleBadge` ; un compteur → `CountBadge` (accent, plafond « 99+ », `danger` réservé au retard) ; un rang → `RankBadge` ; « toi » / « nous » → `YouChip` ; club → `ClubBadge` ; inscription → `RegistrationBadge` (libellés `registrationCopy`). Un badge ne répète pas une info déjà lisible sur la ligne (titre de section, colonne voisine, filtre actif). Garde-fou `badgeUsage.test.ts`.
- Couleurs : uniquement les tokens sémantiques de `globals.css` (`--surface-*`, `--text-*`, `--border-*`, `--accent*`, `--status-*`), pas de hex dans les modules. Cartes blanches à bordure neutre ; la couleur est réservée aux statuts (payé, à payer, en retard, réponse attendue) et à l’action principale. Exception : la sidebar `PortalShell`, où chaque lien porte un ton (`PortalNavItem.tone` → tokens `--tone-*`) et le badge de chaque club sa couleur (`--color-role-*`) ; et les catégories d’équipe (page Équipes : puces de filtre, en-têtes de groupe, pastilles), une couleur distincte par catégorie du club via `assignTeamCategoryTones` (ordre naturel des catégories) → `--tone-*`, pour retrouver une équipe d’un coup d’œil ; et les médailles de rang des classements (`--medal-gold|silver|bronze|chocolate`, podium + 4e). Ces tokens sont la seule couche à redéfinir pour un futur dark mode.
- Gabarit de page : `PageHeader` (actions principales à droite) → ce qui demande une action (bandeau « À traiter », réponses attendues) → chiffres clés → contenu. Listes denses en `ListRow`, états vides en une ligne (`EmptyState`).
- Un indicateur « à faire » (tuile, badge ou puce : « à compléter », « à relancer », « à traiter », « Sans coach »…) est cliquable et mène à l’action : filtre, liste concernée ou dialog d’ajout (`StatTile` / `StatusBadge` avec `onClick` ou `href`), jamais un simple texte coloré.
- Formes décoratives (`DecorShapes`) : landing, auth et club-setup seulement ; le shell a un fond uni `--bg-app`.

---

## 3. Structure des fichiers

```
lib/
  app/              # MaterialApp, router
  config/           # Thème, motion, project_config, routes
  copy/             # AppCopy — tous les textes UI (FR)
  constants/        # Champs Firestore (firestore_fields.dart), textes légaux
  features/         # Par domaine (auth, planning, fees, members, chat…)
    <feature>/
      screens/      # Écrans fins (composition uniquement)
      widgets/      # Widgets propres à la feature
      providers/    # État Riverpod de la feature
      (models/ services/ utils/ si propres à la feature)
  providers/        # Session globale + providers des services
  widgets/
    common/         # ViroScaffold, ViroCard, ViroRoleBadge, boutons flottants…
    lists/          # OBLIGATOIRE : tuiles et items de liste réutilisables
  models/
  services/
  utils/
```

### Listes et tuiles (obligatoire)

- **Interdit** : `ListView.builder` avec un gros `itemBuilder` inline dans un `*_screen.dart`.
- **Obligatoire** : un fichier dédié par type de ligne, ex. :
  - `lib/widgets/lists/member_list_tile.dart`
  - `lib/widgets/lists/member_fee_list_tile.dart`
  - `lib/widgets/lists/club_activity_list_tile.dart`
- L’écran ne fait que : `ListView(children: …)` ou `ListView.builder(itemBuilder: (_, i) => MemberListTile(…))`.

### Taille des fichiers (obligatoire)

- **Max 500 lignes** par fichier source (`.dart`, `.ts`, `.tsx`). Au-delà : **scinder par responsabilité** — widget / composant extrait dans le même dossier, service découpé en modules, écran qui délègue à ses widgets, tests répartis par groupe de cas.
- Ne comptent pas : fichiers générés (`*.g.dart`, `*.freezed.dart`, `functions/lib/`, builds `.next`).
- Réflexe : avant d’allonger un fichier proche de la limite, extraire plutôt qu’empiler. La découpe se fait dans le même dossier (pas de nouveau dossier « fourre-tout »).
- Un gros fichier ne se « commente » pas pour justifier sa taille : s’il dépasse, c’est un défaut à corriger.

---

## 4. Firestore

| Environnement | Base (`databaseId`) |
|---------------|---------------------|
| Debug / dev   | `v2-dev`            |
| Release prod  | `v2-prod`           |

- Toujours passer par **`appFirestore`** (`lib/utils/firestore_instance.dart`).
- **Ne jamais** utiliser `FirebaseFirestore.instance` (base default).
- Bases créées dans le projet Firebase `viroteam-75303`.
- Rules / indexes versionnés : `firestore.rules`, `firestore.indexes.json`.

### Règles de sécurité : garder simple

- Peu de règles complexes côté Firestore ; préférer :
  - `request.auth != null`
  - appartenance club via un champ / sous-doc vérifiable
- Logique sensible (acceptation invitation, attribution de droits, **lien parent** `linkGuardian`) → **Cloud Functions** callable.
- **Droits purs** : seule `members/{id}.permissions` autorise (droit `admin` = tous), écrite par les Functions ; pas de modèle de rôle (bascule Administrateur, « fonctions » = groupes de droits non stockés, droits à la carte), pas de demande de rôle. Champs d'accès d'une fiche (Functions seules) : `permissions`, `coachTeamIds`, `teamIds` (trigger d'équipe), `accountUid` ; clubs d'un compte : `users.memberClubIds` seul. Badges dérivés : Admin > Entraîneur > Joueur > Membre (gris simple) ; vue équipe sans Admin, Sparring (gris argent) à la place de Joueur pour un joueur de `teams.sparringIds` (⊆ `playerIds`) : non convoqué par défaut aux matchs (convocations des matchs à venir tenues par le trigger d'équipe via `excludedMemberIds`) ; RSVP d'événement d'équipe : Entraîneur seul ; RSVP d'événement spécial (toutes équipes ou aucune) : Admin aussi. Coach d'équipe = relation (`teams.coachIds` → `coachTeamIds`) avec capacités `clubs.coachPermissions` sur ses seules équipes. `adminIds` = index d'audience, jamais une autorisation. Vérifier un droit via le point d'entrée de la couche (`permissions.ts`, `ClubAccess` / `clubAccessProvider`, `useBureauCapabilities`, `can()` dans les règles), jamais par comparaison de rôle (garde-fous `permissionUsage`). Spec : [`docs/specs/viroteam_v2_permissions_spec.md`](docs/specs/viroteam_v2_permissions_spec.md).
- Parent ≠ rôle club : relation `members/{memberId}/guardians/{parentUid}` + index `users.parentLinks`. Spec : [`docs/specs/viroteam_v2_parents_spec.md`](docs/specs/viroteam_v2_parents_spec.md). Écriture des deux faces via Function, jamais un seul côté client.
- Éviter les `get()` multiples et conditions imbriquées dans les rules.

### Une seule clé membre (obligatoire)

- Une fiche liée à un compte vit à **`members/{uid}`** : son id est la seule clé membre partout (rosters, RSVP / `seenAt`, guardians, cotisations, annonces « Personnes », invitations, `parentLinks`, `adminIds`). Une fiche pré-inscrite garde un id aléatoire jusqu'à la liaison ; elle est alors **re-clée** côté Functions (`functions/src/memberRekey.ts`), anciens ids gardés dans `formerMemberIds`.
- Ma fiche = `members/{monUid}` ; l'uid Auth d'une fiche = son `accountUid` (aucun si la fiche n'est pas liée — jamais son id aléatoire).
- Référence d'une fiche : `clubMemberRef` / `clubMembersCollection` (`lib/services/member/member_paths.dart`, seul fichier qui construit la collection) dans l'app, `src/lib/firebase/memberRefs.ts` dans le portail.
- Interdit : l'index `member_accounts` (supprimé en 2.3.0), les champs `userId` / `memberId` sur une fiche (`accountUid` seul), tout résolveur uid ↔ memberId, créer une fiche de compte à id aléatoire, un repli `accountUid ?? memberId`. Garde-fous : `functions/src/memberKeyUsage.test.ts`, `test/member_key_usage_test.dart`, `portal/src/lib/members/memberKeyUsage.test.ts`.
- Nom / photo d'un compte → fiche : uniquement le trigger `onUserWrittenSyncMemberProfile` (le client écrit `users/{uid}`, jamais la fiche).
- Index `clubs.adminIds` : calculé uniquement par `adminIdsUpdate` (`functions/src/permissionsCatalog.ts`) ; jamais lu pour autoriser (garde-fous Functions et app).
- Portée coach sur un événement : modifier / annuler / notifier = coach de **toutes** les équipes, jamais un événement `allTeams` ; appel et RSVP d'autrui = coach d'une des équipes, hors `allTeams` (`ClubAccess`, règles, Functions alignés). « Encadrement » d'une fiche = `ClubMember.hasStaffBadge` (source unique).

---

## 5. Unification & cohérence

- **Couleurs / typo / espacements** : uniquement via `lib/config/` (pas de `Color(0xFF…)` dans les features).
- **Thème** : respecter la section 2 (`ViroScaffold`, pas de fond bleu opaque).
- **Textes UI** : via **`AppCopy`** (`lib/copy/`) — pas de littéraux FR dans les widgets/écrans.
- **Libellé fixe jamais tronqué** : un texte fixe (titre de trophée, nom de section, étiquette de bouton, en-tête de colonne) ne finit jamais par « … » — il tient en entier (`FittedBox(fit: BoxFit.scaleDown)`, retour à la ligne, libellé court dans `AppCopy` ou largeur adaptée). `TextOverflow.ellipsis` est réservé aux valeurs variables (nom, titre d’événement, message).
- **Navigation** : `go_router` (pas de `Navigator.push` dispersé).
- **Retour arrière** : tout écran atteignable par deep link (notif, lien) passe `fallbackRoute` (écran parent logique) à `ViroScaffold` **et** `ViroAppBar` — jamais de `context.pop()` nu : la pile peut être vide. Hors widget, `popOrGo` (`lib/config/navigation_fallback.dart`).
- **État** : Riverpod (providers par feature, session globale en tête d’arbre).
- **Nommage** : `FeatureNomScreen`, `FeatureNomListTile`, `feature_nom_service.dart`.

---

## 5bis. Voix produit (app)

Ton **pote de vestiaire** : tutoiement, décontracté, sportif, humour léger dosé.

| Règle | Détail |
|-------|--------|
| Tutoiement | **tu** partout dans l’app (pas de vouvoiement SaaS) |
| Humour OK | Empty states, succès, onboarding, home calme — max une touche sport par phrase |
| Humour non | Suppression de compte, paiement, erreurs critiques, confirmations destructives |
| Glossaire métier | Garder `Coach`, `Match`, `Cotisation`, `Convocation` — on change les phrases, pas les termes |
| Portail | Hors scope (ton plus institutionnel possible) |

```dart
// ✅ Bon
Text(AppCopy.home.quietSubtitle)

// ❌ Mauvais — littéral UI dans le widget
Text('Aucun événement pour le moment')
```

Exemples de cible :

| Avant | Après |
|-------|--------|
| « Votre planning est à jour — rien à venir… » | « Terrain libre — rien au planning pour l’instant. Profite-en pour récupérer. » |
| « Aucun membre pour le moment » | « Effectif encore vide — ajoute ton premier joueur. » |
| « Gérez votre club sportif… » | « Ton club, ton vestiaire digital : planning, convoc’, cotisations. » |

---

## 6. Qualité


- `flutter analyze` sans erreur avant merge.
- Test widget minimal pour chaque `*ListTile` dans `test/widgets/lists/`.
- Pas de requête N+1 : préférer requêtes groupées ou données dénormalisées.
- États vides / erreur : `ViroEmptyState`, `ViroErrorState` (`lib/widgets/common/viro_empty_error_state.dart`) — réutiliser partout.

---

## 7. Pratiques complémentaires

En place :

- **Feature flags** — `lib/config/feature_flags.dart` (`kDebugMode` / constantes), alignés côté portail.
- **Journal des décisions** — section en bas de ce fichier (1 ligne par choix d’archi).
- **Deep links invitation** — `/join?code=` (cf. `docs/specs/viroteam_v2_invitation_only_model.md`).
- **CI** — `.github/workflows/ci.yml` (analyze + test Flutter, portail, functions, rules).
- **Agents IA** — `CLAUDE.md` et `.cursor/rules/` (pointent vers ce fichier).
- **Analytics produit** — PostHog uniquement, via `AnalyticsService` (app) / `@/lib/posthog` (portail) : rien n’est envoyé sans consentement, jamais de PII (nom, e-mail, téléphone, contenus) ; identité = uid Firebase, propriétés personne / groupe `club` construites par `analytics_identity.dart` ↔ `analyticsIdentity.ts` (mêmes clés). Événements nommés `objet_action` en snake_case. Plan de taggage : `docs/analytics_events.csv` (tout nouvel événement y est ajouté). Les événements clés (inscription, club créé, invitations, RSVP, paiement réussi…) partent des Functions via `captureClubEvent` (`functions/src/analytics.ts`) : rattachés au groupe `club` seulement, jamais à un uid (le consentement n’est connu que des clients). Tableaux de bord et rituel : `docs/ANALYTICS.md`.

À appliquer :

- **Pas de logique dans `build()`** — calculs / streams dans des providers.
- **Optimistic UI** pour RSVP et actions rapides (Firestore en arrière-plan).

Plus tard :

- **`packages/viro_core`** — extraire models + services partagés quand la duplication devient gênante.

---

## Journal des décisions

| Date | Décision |
|------|----------|
| 2026-05 | Base Firestore dev nommée `v2-dev`, prod `v2-prod` |
| 2026-05 | UI flottante + `ViroMotion` / `ViroPressable` pour interactions |
| 2026-05 | Tuiles de liste obligatoirement dans `lib/widgets/lists/` |
| 2026-05 | Phosphor via `ViroIcons` / `ViroIcon` |
| 2026-05 | Harmonie visuelle : `ViroScaffold` + fond dégradé, AppBar claire, bleu fort réservé aux accents |
| 2026-05 | `ViroRoleBadge` pour les rôles (badges colorés, pas d’emojis) |
| 2026-07 | Repo standalone ; règles Cursor scindées + `CHANGELOG.md` |
| 2026-07 | Specs produit dans `docs/specs/` ; typos `viroheam` corrigées |
| 2026-08 | Parents = relation (pas rôle) ; spec `viroteam_v2_parents_spec.md` ; V1 = 1 adulte / enfant |
| 2026-09 | Copy UI centralisé dans `AppCopy` (`lib/copy/`) ; voix « pote de vestiaire » (tutoiement) |
| 2026-10 | A11y pragmatique : Semantics sur primitives app + `useDialogA11y` portail ; smoke `docs/A11Y_SMOKE.md` |
| 2026-10 | Paiement CB via Stripe Connect ; HelloAsso dormant mais conservé (réactivation envisagée) |
| 2026-10 | `CLAUDE.md` ajouté pour Claude Code (résumé de ce fichier + architecture dev/prod) |
| 2026-10 | Retour arrière : `fallbackRoute` sur `ViroScaffold` / `ViroAppBar` pour les écrans ouverts par deep link (pile vide) |
| 2026-10 | Notifs : rappels J-2 + jour J (J-7 si « Événement important »), ciblés par réponse ; récap du dimanche ; réponses RSVP au staff (coéquipiers en opt-in) ; copy tutoyée avec équipe / jour / heure |
| 2026-10 | Push au premier plan affichées par l’app (`LocalNotificationService` + `ForegroundPushPolicy`), Android et iOS ; un canal Android par clé de préférence (`PushChannel` ↔ `ANDROID_CHANNEL_IDS`) ; permission demandée via pré-demande, jamais au lancement |
| 2026-10 | Dark mode app : `ViroPalette` (`ThemeExtension`) via `context.viroPalette`, `ViroTheme.dark`, choix Système / Clair / Sombre persisté localement ; `ViroColors` neutres / primaires interdits hors `lib/config` (garde-fou test) ; portail inchangé |
| 2026-10 | Analytics : PostHog seul (Firebase Analytics retiré), projets dev / prod séparés, consentement explicite dans l’app (feuille + Paramètres) et bandeau cookies sur le portail ; identify uid Firebase + groupe `club`, mêmes clés web / mobile |
| 2026-10 | Événements clés envoyés par les Functions, rattachés au club seul (pas d’uid, pas besoin du consentement client) ; plan de taggage `docs/analytics_events.csv` ; liens stores marqués par campagne (`utm_source` = surface, `utm_campaign` = emplacement) ; replay de sessions portail écarté pour l’instant |
| 2026-10 | Portail : refonte de l’espace connecté — sidebar `PortalShell` (club en menu déroulant), primitives `components/ui/`, tokens sémantiques, couleur réservée aux statuts, accueils centrés sur « ce qu’il faut faire » ; décor réservé à la landing / auth ; dark mode portail toujours hors scope |
| 2026-11 | Portail : sidebar colorée (portail jugé trop sobre) — pastille d’icône teintée par module, lavis + liseré multicolore en tête, badge coloré sous chaque club ; le contenu des pages reste neutre |
| 2026-11 | Messagerie : mes bulles en `accentFill`, les autres en `surfaceCard`, messages consécutifs regroupés (app + portail) ; bouton Messagerie du header portail = page Messages ; portail mobile = bascule liste ↔ fil ; « en train d’écrire », accusés de lecture et multi-photos hors MVP |
| 2026-11 | A11y portail : `useDialogA11y({ modal: false })` pour panneaux latéraux et fenêtre flottante, `useMenuA11y` pour les menus, bouton d’actions au focus à la place du seul clic droit ; points de rupture du chat 767 / 1024 px ; ouverture de la messagerie conditionnée à `docs/CHAT_SMOKE.md` |
| 2026-11 | Une seule clé membre : une fiche liée vit à `members/{uid}` (re-keying à la liaison + migration `tool/rekey_linked_members.mjs`) ; profil compte → fiche par trigger serveur ; `member_accounts` et résolveurs uid ↔ memberId supprimés en 2.3.0 (app, portail, Functions, rules) |
| 2026-11 | Droits purs (app 2.4.0, mise à jour obligatoire) : `members.permissions` seule autorité, catalogue partagé `shared/permissions_catalog.json`, droit `admin` protégé (≥ 1 par club), fonctions prédéfinies + droits à la carte, coach d'équipe = relation (`coachTeamIds` + `coachPermissions`), badges dérivés ; `role` supprimé (migration `tool/migrate_roles_to_permissions.mjs`) ; spec `viroteam_v2_permissions_spec.md` |
| 2026-11 | Fin des droits purs : plus de modèles Entraîneur / Joueur ni de demande de rôle (`join_requests`, `resolveJoinRequest` supprimés) ; fiche = `permissions`, `coachTeamIds`, `teamIds`, `accountUid` écrits par les Functions seules (`userId` / `memberId` abandonnés) ; `users.memberClubIds` seul index des clubs (`clubMemberships` et trigger `onUserWrittenSyncClubIds` supprimés) ; badge Membre gris pour une fiche sans admin ni équipe |
| 2026-11 | Retour haptique : `ViroHaptics` seul point d’entrée (confirm / selection / threshold / success / error, anti-rafale 60 ms), sans paquet ; peu de vibrations, sur les actions clés et les gestes à seuil ; réglage « Vibrations » local, activé par défaut |
| 2026-11 | Sélection (app) : coche ronde `ViroSelectionMark` + ligne `ViroSelectableRow` (fond teinté, hauteur constante) à la place des cases Material ; feuille des droits en cartes avec icônes sur mesure (`ViroGlyph`, SVG via `flutter_svg`) ; portail inchangé pour l’instant |
| 2026-11 | Sparring : statut par équipe (`teams.sparringIds` ⊆ `playerIds`, coach selon `canManageTeamRoster`) ; le sparring reste joueur partout (teamIds, chat, parents, entraînements) mais n'est pas convoqué par défaut aux matchs (création app / portail, import FFVB, trigger d'équipe qui l'exclut des matchs à venir sauf réponse « présent » et le reconvoque au retour joueur) ; badge Sparring gris argent affiché seulement quand une équipe est en contexte |
| 2026-11 | Retours de séance (Feedback) **dormants** : jugés non utiles, cachés partout même en debug (`FeatureFlags.trainingFeedbackLive = false`, routes redirigées vers l'accueil), code app et callable `sendTrainingFeedback` conservés volontairement ; jamais portés sur le portail. Préparation de séance en ligne en release (`trainingPrepLive`) |
| 2026-11 | Parité app ↔ portail : bibliothèque de séances (6 mois, dupliquer / ajouter, copie de la préparation d'un collègue) et page Présences (club : staff `seesWholeClub` ou coach de ses équipes) dans l'app, mêmes règles de calcul que le portail (`attendance_stats.dart` ↔ `attendanceStats.ts`, tests aux mêmes chiffres) ; fiche membre : présences de la saison par équipe (joueur ou coach), visibles par tous (parent : équipes de ses enfants) |
| 2026-11 | Nettoyage des badges (app et portail) : un composant par usage (rôle, statut, compteur, rang, point de catégorie, filtre) ; badge de rôle de l’app en style doux comme le portail (fin des dégradés vifs), un seul rôle par ligne ; non-lus en bleu partout, rouge réservé au retard ; un badge ne répète jamais une info déjà lisible sur la ligne ; vocabulaire d’inscription unique au portail ; garde-fous `badge_usage_test.dart` / `badgeUsage.test.ts` |
| 2026-11 | Taille des fichiers : max 500 lignes par fichier source (`.dart` / `.ts` / `.tsx`, générés exclus), scinder par responsabilité dans le même dossier ; règle écrite dans `PROJECT_CONVENTIONS.md` §3, `CLAUDE.md` et `.cursor/rules/coding-standards.mdc` ; 13 fichiers > 1000 lignes refactorisés |
| 2026-12 | Guide de lancement du club sur les vrais écrans (admins, proposé si aucune équipe, passable et rejouable) : overlay maison `ViroGuideTarget` + `ViroGuideOverlay`, état dans `users/{uid}.guides.clubLaunch.{clubId}` ; événement d'exemple (`events.guideExample`) visible par son seul créateur, ignoré par notifications, vestiaire, convocations et portail, purgé chaque nuit ; spec `docs/superpowers/specs/2026-12-21-guide-lancement-club-design.md` |

| 2026-12 | Mode d'emploi (admins et coachs, depuis le « ? » de l'accueil) : 38 fiches embarquées dans l'app (textes et captures WebP), fiches masquées selon messagerie / sport, « Y aller » selon les droits réels ; analytics sans le texte cherché ; spec `docs/superpowers/specs/2026-12-22-mode-emploi-design.md` |
| 2026-12 | Bande de classement défilante de l'accueil (`HomeStandingsBand`) : couleurs vives assumées hors palette de l'app, réservées à cette bande (`StandingsBandPalette`) : bleue sans nouveauté (plus claire en sombre), rouge si un changement de rang n'a pas été vu, un tap la repasse en bleu ; animée vite seulement si un changement de rang n'a pas été vu, immobile si les animations sont réduites |
| 2026-12 | « Quoi de neuf » en haut du mode d'emploi : les notes des stores (`distribution/release-notes/`) sont embarquées et affichées version par version, la plus récente d'abord ; notes écrites après coup pour les versions d'avant la 2.2.12, versions techniques sautées ; spec `docs/superpowers/specs/2026-12-23-quoi-de-neuf-design.md` |
| 2026-12 | Libellé fixe (titre de trophée, section, bouton, colonne) jamais tronqué par « … » : il rétrécit (`FittedBox` scaleDown) ou passe à la ligne ; l’ellipse reste pour les valeurs variables (noms, titres saisis) |
