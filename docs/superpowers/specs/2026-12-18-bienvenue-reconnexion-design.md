# Bienvenue qui se souvient : reconnexion après une déconnexion — conception

Date : 2026-12-18. Petit changement (app Flutter seulement).

## Intention

Retour terrain (Achille, USMV Volley-Ball) : après une déconnexion, il est retombé sur l'écran Bienvenue et a retapé son code d'invitation au lieu de se reconnecter. Lecture des données prod (lecture seule, 18 déc.) :

- son compte Google (celui du club) a vu ses sessions révoquées côté Firebase le 12 déc. à 01h29. Ce n'est pas notre code (aucun `revokeRefreshTokens` nulle part) : cas isolé, cause inconnue ;
- il s'est reconnecté avec Google le 15 déc. et a retrouvé son club ;
- il traîne aussi un compte e-mail / mot de passe vide, jamais confirmé, créé deux minutes avant le compte Google le 21 oct.

Le problème produit : Bienvenue met en avant « J'ai un code d'invitation » et relègue « Déjà un compte ? Se connecter » à un petit lien. Rien ne rappelle à quelqu'un qu'il a déjà un compte, ni avec quelle méthode. Résultat : il retape son code, ou recrée un compte avec une autre méthode (doublon).

## Objectifs

- Après une déconnexion sur le même téléphone, Bienvenue propose en premier de se reconnecter **avec la même méthode** (Google, Apple ou e-mail), avec l'e-mail masqué.
- « Se connecter » devient un vrai bouton sur Bienvenue, même sans souvenir.
- Les comptes déjà connectés avant la mise à jour sont couverts : le souvenir est rempli au lancement depuis la session en cours.

## Non-objectifs

- Pas de connexion automatique : le souvenir est un indice d'affichage, on repasse toujours par Google / Apple / le mot de passe.
- Pas de changement au portail web.
- Pas de refonte de la confirmation d'e-mail ni du nettoyage des comptes doublons : chantier suivant, conçu à part.
- Pas d'événement analytics dédié.

## Anti-objectifs

- Afficher l'e-mail complet d'un autre utilisateur sur un téléphone partagé.
- Coincer quelqu'un sur la reconnexion quand il veut réellement un nouveau compte ou rejoindre avec un code.

## Approches envisagées

1. **Bienvenue qui se souvient** (retenue) : on mémorise localement la dernière méthode et l'e-mail, et Bienvenue s'adapte. Couvre exactement le cas d'Achille ; fiable sur le même téléphone, au mieux après réinstallation ou changement de téléphone (sauvegarde Android / iCloud).
2. **Juste remonter « Se connecter »** en vrai bouton : simple, mais ne rappelle pas la méthode, donc le doublon Google vs e-mail reste possible. Intégrée à l'approche 1 comme repli.
3. **Demander l'e-mail puis indiquer la méthode côté serveur** : écartée, c'est une énumération de comptes (et Firebase protège justement contre ça).

## Conception

**Stockage** — nouveau `SignInHintService` (`lib/services/sign_in_hint_service.dart`), sur le modèle de `ThemePreferenceService` : `shared_preferences`, clé `last_sign_in_hint_v1`, valeur `{ method: google | apple | password, email }`. Exposé par un `Provider` dans `service_providers.dart` et un provider d'état dans `lib/features/auth/providers/`.

**Quand on l'écrit** — à chaque connexion ou inscription réussie (Google, Apple, e-mail), depuis `AuthService` (point unique). Au lancement, si une session est déjà ouverte et qu'il n'y a pas de souvenir, on le déduit de `currentUser.providerData` (Google > Apple > mot de passe).

**Quand on l'efface** — suppression du compte ; tap sur « Ce n'est pas toi ? ». La déconnexion volontaire le **garde** (c'est le but).

**Bienvenue, déconnecté avec souvenir** :

```
        [logo]
  Re-salut !
  Reconnecte-toi pour retrouver ton club.
  ┌─────────────────────────────────────┐
  │  Continuer avec Google              │   ← bouton de la méthode retenue
  │  ch•••@gmail.com                    │
  └─────────────────────────────────────┘
  Ce n'est pas toi ?                          ← efface le souvenir
  ──────────────
  J'ai un code d'invitation   (secondaire)
  Créer un club               (secondaire)
```

- Google / Apple : le bouton lance directement la connexion de cette méthode (réutilise `GoogleSignInButton` / `AppleSignInButton`). Apple sur un appareil sans Apple → ouvre l'écran de connexion.
- E-mail : « Se connecter » ouvre `/login` avec l'e-mail prérempli.
- E-mail masqué : 2 premiers caractères + `•••` + `@domaine`.

**Bienvenue, déconnecté sans souvenir** : « Se connecter » devient un `OutlinedButton` au même niveau que « J'ai un code » ; le reste ne change pas.

**Bienvenue connecté (compte sans fiche ou sans club)** : inchangé.

**Structure** — la carte de reconnexion est un widget à part (`lib/features/auth/widgets/`) : l'écran fait 266 lignes et reste de la composition. Textes dans `app_copy_auth.dart`, voix de l'app (tutoiement).

**Tests** — unitaires sur le service (lecture / écriture / effacement / déduction depuis les providers / masquage) ; widget test de Bienvenue dans ses deux états déconnectés.

## Laissé au builder

Nom exact des providers, détail du préremplissage de `/login` (paramètre de route ou provider), mise en page fine de la carte dans les tokens existants.
