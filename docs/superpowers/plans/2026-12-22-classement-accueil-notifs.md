# Classement accueil et notifications — plan

**Spec :** `docs/superpowers/specs/2026-12-22-classement-accueil-notifs-design.md`
**Exécution :** dans la session, sans commit (sur demande explicite seulement).

- [x] **1. Functions** : `federation/standingsNotices.ts` (`poolKeyOf`, `standingsMoveOf`, `planStandingsNotices` purs ; `notifyStandingsChanges`), copie `standingsChangeCopy`, préférences `standings` / `standingsClub`, canal `viro_standings`, tag par poule. `syncTeamFederation` rend `standingsChange` ; planificateur et actualisation manuelle traitent une poule entière puis notifient. Tests : une notif pour deux équipes, équipe liée deux fois, rang inchangé, admin opt-in, admin aussi joueur, préférence coupée.
- [x] **2. Réglages** : mêmes clés dans l'app et le portail, interrupteur admin visible des seuls admins. Tests d'aller-retour.
- [x] **3. Lien** : `viroteam://standings`, pas de bannière si ce classement est déjà ouvert.
- [x] **4. Accueil** : rangs vus dans `StandingsPreferenceService`, `homeStandingsProvider`, `HomeStandingsFrame` / `HomeStandingsBand`. Tests : choix de l'équipe, vitesse et couleurs, tap, nom long, animations réduites.
- [x] **5. Docs** : spec fédé, modèle Firestore, `notifications.csv`, changelogs, mode d'emploi.
- [x] **6. Vérification** : suites Functions, portail, Flutter et analyse.

## Points de vigilance

- Deux équipes d'une poule lues à des moments différents (hand) → une seule notif.
- Équipe non classée (rang 0) → pas de notif.
- Échec d'envoi → la synchro reste réussie.
- Nom d'équipe long sur petit écran → pas de débordement.
- Changement de poule → pas de changement hérité.
