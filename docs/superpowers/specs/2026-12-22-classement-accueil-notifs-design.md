# Classement sur l'accueil et notifications de rang

Validé le 2026-12-22 (notification immédiate, une seule par personne et par poule).

## But

Voir son classement d'un coup d'œil sur l'accueil, et être prévenu quand il bouge.

## Accueil (app)

- La coupe de l'app bar disparaît. Une bande défilante la remplace, fixe sous l'app bar et sur toute la largeur (validée sur maquette, à la place d'une première version en ligne de texte) : blocs en biais « Classement », puis une équipe suivie par bloc (`Seniors M1 3e ▲1`), en boucle, sans chevron. Tap sur un bloc → classement de son équipe.
- Changement de rang pas encore vu : 100 points par seconde, les blocs changent de couleur toutes les 1,3 s. Sinon : 35 points par seconde, couleurs fixes.
- Couleurs (`StandingsBandPalette`, revu le 2026-12-23) : bleus et blanc sans nouveauté, plus clairs en sombre ; rouge, rose et blanc si un changement de rang n'a pas été vu.
- Animations réduites (réglage du téléphone) : bande immobile, à faire glisser. Lecteur d'écran : un seul bouton qui lit les équipes et leurs rangs.
- Équipe ouverte par le bloc « Classement » : une équipe suivie dont le rang a changé passe devant, sinon la dernière consultée, sinon la première. Rien sans équipe suivie liée à une poule.
- Changement pas encore vu : le rang diffère du dernier rang vu sur cet appareil (par compte, équipe et poule). Sans visite connue : rang qui a bougé cette semaine. Effacé à l'ouverture du classement ; un tap sur la bande efface ceux de toutes les équipes.

## Notifications

- Déclencheurs : le rang de l'équipe du club change, ou elle compte un match de plus au classement. Un adversaire qui bouge ou la première liaison ne notifient pas.
- Textes : « Bravo pour ta victoire !!! », « Dommage champion, on se prépare pour le prochain match. », « Match nul, pff c'est nul. » Résultat et nouveau rang arrivés ensemble tiennent dans un seul message.
- Un match fait bouger plusieurs équipes : les équipes d'une même poule sont synchronisées ensemble, puis chaque personne reçoit **une** notification qui liste ses équipes. Une notification plus récente de la même poule remplace la précédente (tag).
- `standings` (défaut activé) : joueurs, coachs, parents de l'équipe. `standingsClub` (défaut désactivé, réglage visible des seuls admins) : toutes les équipes liées du club.
- Tap → classement de l'équipe (`viroteam://standings?clubId=&teamId=`), page Classements sur le portail.
- La synchro de fond passe de 5h à 9h : une notification immédiate ne doit pas réveiller.

## Approches

1. **Bande fixe sous l'app bar** (retenue) : `ViroAppBar` partagée intacte. Écartée : app bar plus haute, qui touche tous les écrans.
2. **Envoi immédiat, groupé par poule** (retenu par l'utilisateur). Écarté : bilan le lendemain à 9h, plus calme mais moins vivant.

## Limites

- Actualisation manuelle : regroupe les équipes de la poule du même club ; celles d'un autre club suivent à la synchro suivante.
- Le « déjà vu » est propre à l'appareil.
