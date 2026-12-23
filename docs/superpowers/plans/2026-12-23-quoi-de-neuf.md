# Quoi de neuf — plan

**Objectif :** nouveautés version par version en haut du mode d'emploi. **Spec :** `docs/superpowers/specs/2026-12-23-quoi-de-neuf-design.md`

- [x] **Notes** : fichiers `distribution/release-notes/` de 1.0.0 à 2.2.11 (hors versions techniques) ; dossier déclaré dans les assets du `pubspec.yaml`.
- [x] **Lecture** : `AppRelease` (`lib/models/app_release.dart`, `parse`, comparaison par numéro) ; `AppReleaseNotesService.loadReleases()` (`lib/services/`) ; `appReleasesProvider`. Tests : tri numérique, fins de ligne Windows, fichiers réels lisibles, version actuelle en tête.
- [x] **Écrans** : `ManualReleaseCarousel`, `AppReleaseListTile`, `ManualReleasesScreen`, route dans `manualRoutes()`. Tests : carrousel en premier, masqué en recherche, tap → page sur la bonne version, version inconnue, grands caractères, joueur refusé.
- [x] **Docs** : `CHANGELOG.md`, `PROJECT_CONVENTIONS.md`, `CLAUDE.md`.

Points à surveiller : carte tronquée en grands caractères, notes illisibles (le reste de la page doit s'afficher), version absente dans l'URL.
