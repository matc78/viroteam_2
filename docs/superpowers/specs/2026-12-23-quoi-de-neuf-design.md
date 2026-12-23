# Quoi de neuf — nouveautés version par version dans le mode d'emploi

Date : 23/12/2026 · Statut : validé en conversation

## Intention

Les admins et les coachs voient, tout en haut du mode d'emploi (« ? » de l'accueil), ce que chaque version a apporté, de la plus récente à la 1.0.0.

## Conception

- Carrousel « Quoi de neuf » au-dessus de « À la une », masqué pendant une recherche. Une carte = version, pastille « Actuelle » sur la version installée, première nouveauté, nombre de nouveautés.
- Tap → page « Quoi de neuf » (`/manual/releases?version=X.Y.Z`) : toutes les versions à la suite, positionnée sur la version touchée.
- Contenu : `distribution/release-notes/X.Y.Z.txt`, embarqués comme assets. Une ligne « - » = une nouveauté. Tri par numéro de version (2.2.12 avant 2.2.9). Une nouvelle version apparaît sans rien saisir de plus.
- Versions antérieures à la 2.2.12 : notes écrites depuis `CHANGELOG.md`, voix de l'app. Versions purement techniques sautées, fonctions masquées non citées (messagerie, HelloAsso).

- Pastilles « du nouveau » (« ? » de l'accueil, carte « Mode d'emploi », carte de la dernière version) tant que la version la plus récente n'a pas été vue ; ouvrir la page « Quoi de neuf », par n'importe quelle carte, les efface toutes jusqu'à la version suivante. Version vue mémorisée sur l'appareil.

## Approches

1. **Notes des stores embarquées (retenue)** : une seule saisie. Exception assumée à la règle `AppCopy`, pour ces notes seulement.
2. Textes recopiés dans `AppCopy` : double saisie à chaque version.
3. `CHANGELOG.md` affiché : trop technique pour les utilisateurs.

## Non-objectifs

Dates des versions, accès des joueurs et parents, version portail, pop-up au premier lancement après mise à jour.
