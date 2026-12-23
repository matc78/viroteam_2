part of 'app_copy.dart';

/// Guide de lancement du club (admins) : bulles, proposition, rappel.
final class AppCopyGuide {
  const AppCopyGuide();

  // Proposition sur l'accueil.
  String get offerTitle => 'On fait le tour en 2 minutes ?';
  String get offerBody =>
      'Je te montre comment lancer ton club : une équipe, son code '
      'd’invitation et ton premier événement.';
  String get offerStart => 'C’est parti';
  String get offerLater => 'Plus tard';

  // Rappel tant que le guide n'est pas fini.
  String get reminderTitle => 'Ton guide de lancement t’attend';
  String get reminderBody => 'Reprends là où tu t’es arrêté.';
  String get reminderResume => 'Reprendre';
  String get reminderDismiss => 'Ne plus afficher';

  // Aide (« ? » de l'accueil, admins et coachs).
  String get helpTooltip => 'Aide';
  String get helpTitle => 'Besoin d’un coup de main ?';

  // Rejouer.
  String get replayGuide => 'Rejouer le guide';
  String get replayGuideSubtitle => 'Revoir les premiers pas du club';

  // Barre de sortie et boutons de bulle.
  String get skipStep => 'Passer l’étape';
  String get exitGuide => 'Quitter le guide';
  String get next => 'Suivant';
  String get goThere => 'Y aller';
  String get finish => 'Terminer';

  // Étape accueil.
  String get homeFeedTitle => 'Ton accueil';
  String get homeFeedBody =>
      'Tes prochains entraînements et matchs atterrissent ici, avec les '
      'réponses présent / absent.';

  // Passages (page par page vers la cible de l'étape).
  String get waypointClubTitle => 'Ouvre ton club';
  String get waypointClubBody =>
      'On fait le tour avec ce club. Touche-le pour ouvrir sa page.';
  String get waypointMenuTitle => 'Ouvre le menu';
  String get waypointMenuBody =>
      'Toutes les pages du club sont rangées ici. On va voir tes équipes.';
  String get waypointMenuPlanningTitle => 'Direction le planning';
  String get waypointMenuPlanningBody =>
      'L’équipe, c’est bon. Rouvre le menu : on va poser un entraînement.';
  String get waypointTeamsTitle => 'Va dans Équipes';
  String get waypointTeamsBody =>
      'Touche Équipes : c’est là que tu les crées et que tu les gères.';
  String get waypointPlanningTitle => 'Va dans Planning';
  String get waypointPlanningBody =>
      'Touche Planning : entraînements et matchs du club, jour par jour.';
  String get waypointManageTabTitle => 'Passe sur Gérer';
  String get waypointManageTabBody =>
      'Touche Gérer : création d’équipes et codes d’invitation, c’est par ici.';
  String get waypointExampleTitle => 'Le voilà dans le planning';
  String get waypointExampleBody =>
      'Ton entraînement d’exemple s’affiche comme un vrai. Touche-le pour '
      'ouvrir sa fiche.';

  // Étape équipe.
  String get teamTitle => 'Crée ta première équipe';
  String get teamBody =>
      'Touche ce bouton : un nom, une catégorie, et c’est plié.';
  String get teamReplayTitle => 'Tes équipes se créent ici';
  String get teamReplayBody =>
      'Tu as déjà des équipes : on continue avec la première pour la suite.';

  // Étape code d'équipe.
  String get teamCodeTitle => 'Génère le code de l’équipe';
  String get teamCodeBody =>
      'Touche « Inviter » : c’est là que se crée le code avec lequel tes '
      'joueurs s’inscrivent eux-mêmes.';
  String get teamCodeDoneTitle => 'Voilà ton code';
  String get teamCodeDoneBody =>
      'Partage-le à tes joueurs (groupe WhatsApp, mail…) : ils rejoignent '
      'l’équipe en le saisissant.';

  // Étape événement d'exemple.
  String get eventTitle => 'Pose un entraînement d’exemple';
  String get eventBody =>
      'Touche le +. C’est pour de faux : toi seul le verras et personne ne '
      'sera notifié.';
  String get eventSaveTitle => 'Enregistre-le';
  String get eventSaveBody =>
      'Équipe, date et horaires sont déjà remplis. Touche ce bouton et il '
      'apparaît dans ton planning.';
  String get exampleEventLocation => 'Lieu d’exemple';
  String get exampleEventTitle => 'Entraînement d’exemple';

  // Étapes annulation / suppression (ton sobre).
  String get eventInfoTitle => 'La fiche de l’événement';
  String get eventInfoBody =>
      'L’heure, le jour, le lieu et le nombre de réponses. Juste en dessous, '
      'chaque convoqué avec sa réponse.';
  String get cancelEventTitle => 'Annuler un événement';
  String get cancelEventBody =>
      'Un événement annulé reste visible comme annulé et les convoqués sont '
      'prévenus (pas ici, c’est un exemple). Touche le bouton pour annuler '
      'celui-ci.';
  String get deleteEventTitle => 'Supprimer un événement';
  String get deleteEventBody =>
      'La suppression efface l’événement définitivement. Touche le bouton pour '
      'supprimer l’exemple.';

  // Étape fédération.
  String get federationTitle => 'Lie ton équipe à sa poule';
  String get federationBody =>
      'Touche ici et colle le lien de ta poule, copié sur le site de la fédé : '
      'calendrier et classement se mettent à jour tout seuls. Pas sous la '
      'main ? Touche Suivant, tu le feras plus tard.';
  String get waypointCanceledTitle => 'Annulé, pas supprimé';
  String get waypointCanceledBody =>
      'Ton équipe ne le voit plus. Toi, tu le gardes ici, marqué annulé : '
      'ouvre-le pour le supprimer pour de bon.';
  String get federationAlreadyLinked =>
      'Ton équipe est déjà liée : c’est ici que tu changes de poule.';

  // Fin.
  String get doneTitle => 'Ton club est lancé';
  String get doneBody =>
      'Prochaine étape : envoie le code de l’équipe à tes joueurs. Pour '
      'revoir ce guide, touche le « ? » de l’accueil.';
  String get doneNoTeamTitle => 'À toi de jouer';
  String get doneNoTeamBody =>
      'La suite se passe avec une équipe : crée-la quand tu veux dans Équipes, '
      'puis relance ce guide depuis le « ? » de l’accueil.';
}
