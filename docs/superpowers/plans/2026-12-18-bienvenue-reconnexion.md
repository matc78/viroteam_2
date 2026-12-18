# Bienvenue qui se souvient — plan d'implémentation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal :** après une déconnexion, l'écran Bienvenue propose de se reconnecter avec la dernière méthode utilisée sur ce téléphone, et « Se connecter » devient un vrai bouton.

**Architecture :** un `SignInHint` (méthode + e-mail) est stocké dans `shared_preferences` par un `SignInHintService`. Un provider de synchro, lancé dans `ViroApp`, l'écrit dès qu'une session Firebase est ouverte : connexion, inscription ou session déjà là au lancement. Bienvenue lit le souvenir via `signInHintProvider` et affiche une `SignInHintCard`.

**Tech Stack :** Flutter (FVM 3.44.8), Riverpod, go_router, `shared_preferences`, `firebase_auth`.

**Spec :** `docs/superpowers/specs/2026-12-18-bienvenue-reconnexion-design.md`

**Écart assumé avec la spec :** la spec dit d'écrire le souvenir « depuis `AuthService` » et de le déduire au lancement. Un seul écouteur de `authStateProvider` fait les deux, sans toucher aux quatre méthodes de connexion. La méthode retenue est déduite de `providerData`, par ordre de priorité Google > Apple > mot de passe.

## Global Constraints

- Tout texte UI dans `AppCopy` (`lib/copy/app_copy_auth.dart`), tutoiement, pas d'emoji.
- `ViroIcon`/`ViroIcons`, `context.viroPalette`, `ViroSpacing` : pas de `Icons.*`, pas de `Color(0x…)`, pas de `ViroColors.gray*`/`primary*` dans `lib/features`.
- Max 500 lignes par fichier ; `///` sur chaque méthode/fonction publique.
- Navigation go_router uniquement.
- **Pas de commit** sans demande explicite de l'utilisateur (CLAUDE.md) : les tâches s'arrêtent sur des tests verts.
- Tests ciblés pendant les tâches ; `fvm flutter analyze --no-fatal-infos` et `fvm flutter test` complets **une seule fois**, à la fin (tâche 4).
- Clé de préférence : `last_sign_in_hint_v1`, valeur JSON `{"method":"google|apple|password","email":"…"}`.

## Review Focus

1. **E-mail relais Apple** (`…@privaterelay.appleid.com`) : on n'affiche pas l'adresse relais masquée, la carte n'a pas de ligne e-mail. Testé tâche 1 (`maskedEmail` → `null`).
2. **Valeur stockée corrompue ou méthode inconnue** : `readSync()` renvoie `null`, et Bienvenue retombe sur l'écran sans souvenir, sans crash. Testé tâche 1.
3. **Souvenir Apple sur Android** : `AppleSignInButton.isSupported == false`, donc le bouton principal ouvre `/login` au lieu d'appeler Apple. Testé tâche 2.
4. **Changement de compte sur le même téléphone** : la connexion avec un autre compte remplace le souvenir. Testé tâche 1 (synchro).
5. **Compte lié Google + mot de passe** (cas réel en prod) : la méthode retenue est Google. Testé tâche 1 (`fromProviders`).

---

### Task 1 : modèle, service, providers et synchro

**Files :**
- Create : `lib/models/sign_in_hint.dart`
- Create : `lib/services/sign_in_hint_service.dart`
- Create : `lib/features/auth/providers/sign_in_hint_provider.dart`
- Modify : `lib/providers/service_providers.dart` (à côté de `themePreferenceServiceProvider`, l.232)
- Modify : `lib/main.dart` (overrides, l.63-77, avec les `preferences` préchargées)
- Modify : `lib/app/viro_app.dart` (à côté de `ref.watch(analyticsIdentitySyncProvider)`, l.51)
- Test : `test/models/sign_in_hint_test.dart`, `test/services/sign_in_hint_service_test.dart`, `test/features/auth/sign_in_hint_provider_test.dart`

**Interfaces :**
- Produit :
  - `enum SignInMethod { google, apple, password }`
  - `class SignInHint { const SignInHint({required SignInMethod method, String? email}); final SignInMethod method; final String? email; String? get maskedEmail; Map<String, String> toJson(); static SignInHint? fromJson(Object? raw); static SignInHint? fromProviders({required List<String> providerIds, String? email}); }` avec `==` / `hashCode` sur (method, email normalisé).
  - `class SignInHintService { SignInHintService({SharedPreferences? preferences}); SignInHint? readSync(); Future<void> write(SignInHint hint); Future<void> clear(); }`
  - `final signInHintServiceProvider = Provider<SignInHintService>`
  - `class SignInHintNotifier extends Notifier<SignInHint?>` avec `void remember(SignInHint hint)` et `void forget()` ; `final signInHintProvider = NotifierProvider<SignInHintNotifier, SignInHint?>`
  - `final signInHintSyncProvider = Provider<void>` : écoute `authStateProvider` (`fireImmediately: true`). Pour un `User` non nul, `SignInHint.fromProviders(providerIds: user.providerData.map((p) => p.providerId).toList(), email: user.email)`, puis `remember` si non nul et différent de l'état.

- [ ] **Step 1 : écrire les tests du modèle** (`test/models/sign_in_hint_test.dart`)
  - `maskedEmail` : `chiloudu78@gmail.com` → `ch•••@gmail.com` ; `ab@x.fr` → `a•••@x.fr` ; `a@x.fr` → `a•••@x.fr` ; `abc@privaterelay.appleid.com` → `null` ; `email: null` ou `''` → `null`.
  - `fromProviders` : `['google.com','password']` → google ; `['apple.com']` → apple ; `['password']` → password ; `['phone']` ou `[]` → `null` ; l'e-mail est trimé et mis en minuscules.
  - `fromJson(toJson(h)) == h` ; `fromJson({'method':'fax'})`, `fromJson('n importe quoi')` et `fromJson(null)` → `null`.
- [ ] **Step 2 : lancer et vérifier l'échec**
  `fvm flutter test test/models/sign_in_hint_test.dart` → FAIL (fichier absent).
- [ ] **Step 3 : implémenter `lib/models/sign_in_hint.dart`**
  Masquage : partie locale de longueur ≥ 3 → 2 premiers caractères ; sinon 1 ; puis `•••@domaine`. Le domaine `privaterelay.appleid.com` (insensible à la casse) → `null`.
- [ ] **Step 4 : écrire les tests du service** (`test/services/sign_in_hint_service_test.dart`, sur le modèle de `theme_preference_service_test.dart`)
  - sans valeur → `readSync() == null` ;
  - `write(h)` puis `readSync() == h`, y compris via une nouvelle instance sur les mêmes `preferences` ;
  - `SharedPreferences.setMockInitialValues({'last_sign_in_hint_v1': '{pas du json'})` → `readSync() == null` ;
  - `clear()` → `readSync() == null`.
- [ ] **Step 5 : implémenter `SignInHintService`**
  Calqué sur `SignUpIntentPreferenceService` : écriture best-effort (`try` / `debugPrint`), `jsonDecode` protégé par un `try`.
- [ ] **Step 6 : écrire les tests du provider** (`test/features/auth/sign_in_hint_provider_test.dart`)
  Utiliser un `ProviderContainer` avec `signInHintServiceProvider` surchargé (vraies `SharedPreferences` mockées) et `authStateProvider` surchargé par un `StreamController<User?>`. `User` est simulé par un faux implémentant `User` / `UserInfo` (seuls `email` et `providerData` utilisés). Cas à couvrir :
  - état initial = valeur stockée ;
  - `remember(h)` met à jour l'état et le stockage ;
  - `forget()` vide les deux ;
  - le flux émet un user Google, et après `container.read(signInHintSyncProvider)` l'état vaut le souvenir Google ;
  - un deuxième user `password` avec un autre e-mail remplace le souvenir ;
  - un `null` (déconnexion) ne l'efface pas.
- [ ] **Step 7 : implémenter `sign_in_hint_provider.dart`**, enregistrer `signInHintServiceProvider` dans `service_providers.dart`, le surcharger dans `main.dart` avec `SignInHintService(preferences: preferences)`, et ajouter `ref.watch(signInHintSyncProvider);` dans `ViroApp.build`.
- [ ] **Step 8 : lancer les trois fichiers de test**
  `fvm flutter test test/models/sign_in_hint_test.dart test/services/sign_in_hint_service_test.dart test/features/auth/sign_in_hint_provider_test.dart` → PASS.

### Task 2 : carte de reconnexion et écran Bienvenue

**Files :**
- Create : `lib/features/auth/widgets/sign_in_hint_card.dart`
- Modify : `lib/features/auth/screens/onboarding_entry_screen.dart` (bloc de boutons, l.118-153)
- Modify : `lib/copy/app_copy_auth.dart`
- Test : `test/features/auth/onboarding_entry_screen_test.dart`

**Interfaces :**
- Consomme : `signInHintProvider`, `SignInHint`, `SignInMethod` (tâche 1) ; `authServiceProvider.signInWithGoogle()` / `signInWithApple()` ; `GoogleSignInButton` / `AppleSignInButton` (`lib/features/auth/widgets/auth_social_buttons.dart`, `onPressed` + `isLoading`) ; `AppleSignInButton.isSupported`.
- Produit : `class SignInHintCard extends ConsumerStatefulWidget { const SignInHintCard({super.key, required SignInHint hint}); }`

**Copy (exacte) à ajouter dans `app_copy_auth.dart` :**
- `welcomeBackTitle` → `Re-salut !`
- `welcomeBackHint` → `Reconnecte-toi pour retrouver ton club.`
- `welcomeBackEmailAction` → `Me connecter avec mon e-mail`
- `welcomeBackNotYou` → `Ce n'est pas toi ?`
- Bouton « Se connecter » sans souvenir : réutiliser `AppCopy.auth.signInAction` (`Se connecter`, existant). `alreadyHaveAccount` n'est plus utilisé sur Bienvenue : le supprimer s'il ne sert plus ailleurs.

- [ ] **Step 1 : écrire le widget test** (`test/features/auth/onboarding_entry_screen_test.dart`)
  Pomper `OnboardingEntryScreen` dans un `ProviderScope` avec `authStateProvider` → `Stream.value(null)`, `viroUserProvider` → `Stream.value(null)` et `signInHintProvider` surchargé. Thème `ViroTheme.light`. Cas à couvrir :
  - sans souvenir : `find.text(AppCopy.auth.welcomeBackTitle)` absent, et un `OutlinedButton` porte le texte de connexion ;
  - souvenir Google `chiloudu78@gmail.com` : titre présent, `ch•••@gmail.com` présent, `GoogleSignInButton` présent, `hasInviteCode` toujours présent ;
  - souvenir password : texte `welcomeBackEmailAction` présent ;
  - souvenir Apple avec `AppleSignInHelper.isSupportedPlatform` faux (cas des tests sous Linux/Windows) : pas d'`AppleSignInButton`, `welcomeBackEmailAction` présent ;
  - tap sur `welcomeBackNotYou` : l'état de `signInHintProvider` devient `null` et la carte disparaît.
- [ ] **Step 2 : lancer et vérifier l'échec**
  `fvm flutter test test/features/auth/onboarding_entry_screen_test.dart` → FAIL.
- [ ] **Step 3 : implémenter `SignInHintCard`**
  - `ViroCard` : titre, texte, puis le bouton de la méthode.
    - Google → `GoogleSignInButton`.
    - Apple, si `AppleSignInButton.isSupported` → `AppleSignInButton`.
    - Sinon (password, ou Apple non supporté) → `ElevatedButton(welcomeBackEmailAction)` qui fait `context.push(AppRoutes.login)`.
  - Puis `maskedEmail` s'il n'est pas nul, et un `TextButton(welcomeBackNotYou)` → `ref.read(signInHintProvider.notifier).forget()`.
  - Connexion sociale : appeler `authService` (le routeur redirige seul).
    - `AuthCanceledException` → rien.
    - `EmailUsedWithPasswordException` → `context.push(AppRoutes.login)`.
    - Autre erreur → `ViroSnackBar.show(context, AppCopy.auth.googleLoginFailed / appleLoginFailed)`.
    - État `_loading` passé au bouton.
- [ ] **Step 4 : brancher dans `OnboardingEntryScreen`**
  - Si `authUser == null` et un souvenir existe : `SignInHintCard` en tête du bloc d'actions, puis `hasInviteCode` et `createClub` tous deux en `outlined`.
  - Si `authUser == null` sans souvenir : le `TextButton(alreadyHaveAccount)` devient un `_AccentButton(outlined: true)` avec le libellé de connexion, placé après `hasInviteCode`.
  - Branche `authUser != null` inchangée.
  - Garder l'écran sous 500 lignes.
- [ ] **Step 5 : relancer le test**
  `fvm flutter test test/features/auth/onboarding_entry_screen_test.dart` → PASS.

### Task 3 : préremplissage de la connexion et oubli à la suppression

**Files :**
- Modify : `lib/features/auth/screens/login_screen.dart` (ajouter `initState`)
- Modify : `lib/features/settings/widgets/delete_account_form.dart:62-64`
- Test : `test/features/auth/login_screen_prefill_test.dart`

**Interfaces :**
- Consomme : `signInHintProvider`, `SignInHintNotifier.forget()` (tâche 1).

- [ ] **Step 1 : écrire le test**
  Pomper `LoginScreen`. Avec un souvenir `password` `a.b@x.fr`, le champ e-mail contient `a.b@x.fr`. Avec un souvenir `google`, le champ est vide.
- [ ] **Step 2 : lancer et vérifier l'échec** : `fvm flutter test test/features/auth/login_screen_prefill_test.dart` → FAIL.
- [ ] **Step 3 : implémenter**
  - Dans `initState` de `_LoginScreenState` : si `ref.read(signInHintProvider)?.method == SignInMethod.password`, `_emailController.text = hint.email ?? ''`.
  - Dans `_delete` : juste après `deleteAccount(...)` réussi, `ref.read(signInHintProvider.notifier).forget();` avant `context.go`.
- [ ] **Step 4 : relancer** le test → PASS.

### Task 4 : changelog et vérification finale

**Files :**
- Modify : `CHANGELOG.md` (section `[Unreleased]`)

- [ ] **Step 1 : changelog**
  Ajouter sous `[Unreleased]` / « Ajouté » : « Écran d'accueil : après une déconnexion, ViroTeam propose de te reconnecter avec la même méthode (Google, Apple ou e-mail), et « Se connecter » devient un vrai bouton. »
- [ ] **Step 2 : analyse** : `fvm flutter analyze --no-fatal-infos` → `No issues found!` (ou seulement des infos déjà présentes).
- [ ] **Step 3 : suite complète** : `fvm flutter test`, tout vert, y compris les garde-fous (`theme_palette_usage_test`, `sources_encoding_test`, `haptics_usage_test`, `selection_usage_test`).
- [ ] **Step 4 : vérification manuelle**
  `fvm flutter run`. Se connecter avec Google, se déconnecter (Réglages) : Bienvenue montre « Re-salut ! » et l'e-mail masqué. « Ce n'est pas toi ? » : retour à l'écran sans souvenir, avec le bouton « Se connecter ».
- [ ] **Step 5 : proposer le commit** à l'utilisateur : `:sparkles: l'écran d'accueil se souvient de ta méthode de connexion pour te reconnecter en un tap`.
