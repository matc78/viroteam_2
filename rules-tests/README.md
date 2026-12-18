# Tests des règles Firestore

Rejoue dans l'émulateur chaque faille corrigée par le lot 1 sécurité (septembre 2026)
et les parcours nominaux (membre, coach, admin, parent, invité) qui doivent continuer à passer.

## Lancer

```bash
cd rules-tests
npm install
npm test          # firebase emulators:exec --only firestore … 'node --test'
```

Prérequis : `firebase-tools` (global) et un JDK récent dans le `PATH` :
**21 ou plus** jusqu'à `firebase-tools` 15.28 (≥ 14 refuse Java 17), **25 ou
plus** avec les versions suivantes (la CI installe la dernière et utilise le
JDK 25). Avec Homebrew :

```bash
brew install openjdk@21
export JAVA_HOME="$(brew --prefix openjdk@21)/libexec/openjdk.jdk/Contents/Home"
export PATH="$JAVA_HOME/bin:$PATH"
```

Le `projectId` passé à l'émulateur est fictif : aucun appel réseau vers Firebase.

`member_rekey.test.mjs` exécute le re-keying « une seule clé membre » compilé
des Functions : lancer d'abord `npm ci && npm run build` dans `functions/`.

## Ajouter un test

Un test = un scénario métier lisible : « un coach ne peut pas inviter un admin ».
Le jeu de données de `beforeEach` (club, admin, coach, joueur, fiche pré-créée,
parent, invitations) suffit à la plupart des cas ; l'enrichir plutôt que de créer
un second fixture.
