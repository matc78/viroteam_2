part of 'app_copy.dart';

/// Fiches du mode d'emploi : planning, équipes, compo et séance, vestiaire.
final class AppCopyManualPlay {
  const AppCopyManualPlay();

  // Planning.
  ManualEntryCopy get createEvent => const ManualEntryCopy(
    title: 'Créer un événement',
    summary: 'Entraînement, match, réunion… tout part du planning.',
    steps: [
      'Ouvre le planning du club et touche « + ».',
      'Choisis le type : entraînement, match, réunion ou autre.',
      'Vérifie l’équipe, la date, l’heure et le lieu, puis « Créer '
          'l’événement ».',
    ],
    keywords: ['ajouter', 'entraînement', 'match', 'réunion', 'tournoi'],
  );
  ManualEntryCopy get importantEvent => const ManualEntryCopy(
    title: 'Marquer un événement important',
    summary:
        'Un rappel de plus, 7 jours avant, pour ceux qui n’ont pas répondu.',
    steps: [
      'Quand tu crées l’événement, déplie « Plus d’options ».',
      'Active « Événement important », puis crée-le. Le rappel part tout seul.',
    ],
    keywords: ['rappel', 'J-7', 'relance', 'priorité'],
  );
  ManualEntryCopy get recurringEvent => const ManualEntryCopy(
    title: 'Répéter un événement',
    summary: 'L’entraînement du mardi, créé une fois pour toute la saison.',
    steps: [
      'Quand tu crées l’événement, déplie « Plus d’options ».',
      'Active « Récurrence hebdomadaire », vérifie la date de fin et touche '
          '« Créer la série ».',
    ],
    keywords: ['récurrence', 'série', 'hebdomadaire', 'chaque semaine'],
  );
  ManualEntryCopy get convocations => const ManualEntryCopy(
    title: 'Choisir les convoqués',
    summary: 'Seuls les joueurs cochés voient l’événement et sont prévenus.',
    steps: [
      'Touche l’événement dans le planning, puis « Convoqués ».',
      'Coche ou décoche les joueurs, puis « Enregistrer ».',
      'Pour un match, tu peux aussi le faire dès la création. Les sparrings '
          'ne sont pas cochés d’office.',
    ],
    keywords: ['convoquer', 'convocation', 'sélection', 'groupe', 'remplaçant'],
  );
  ManualEntryCopy get notifyLate => const ManualEntryCopy(
    title: 'Relancer les retardataires',
    summary: 'Une notif à ceux qui n’ont pas répondu ou hésitent encore.',
    steps: [
      'Touche l’événement dans le planning, puis « Notifier ».',
      'La notif part. Tu peux relancer une fois par heure, pas plus.',
    ],
    keywords: ['notifier', 'notification', 'relance', 'présence', 'réponse'],
  );
  ManualEntryCopy get calendarSync => const ManualEntryCopy(
    title: 'Mettre le planning dans ton agenda',
    summary: 'Tes événements ViroTeam dans l’agenda de ton téléphone.',
    steps: [
      'Touche « Ajouter le calendrier dynamique » et ouvre le fichier avec '
          'ton agenda. À refaire si le planning change.',
    ],
    keywords: ['synchroniser', 'calendrier', 'Google Agenda', 'iPhone', 'ics'],
  );
  ManualEntryCopy get planningViews => const ManualEntryCopy(
    title: 'Changer la vue du planning',
    summary: 'Au jour, à la semaine ou au mois, selon ce que tu cherches.',
    steps: [
      '« Jour » : le programme du jour, avec les dates à faire défiler.',
      '« Semaine » : tous les événements de la semaine, à la suite.',
      '« Mois » : le calendrier entier, un point de couleur par type.',
    ],
    keywords: ['calendrier', 'jour', 'semaine', 'mois', 'affichage'],
  );
  ManualEntryCopy get cancelEvent => const ManualEntryCopy(
    title: 'Annuler ou supprimer un événement',
    summary: 'Deux actions différentes, au même endroit.',
    steps: [
      'Touche l’événement, puis « Annuler l’événement » : il quitte le '
          'planning des membres.',
      '« Supprimer l’événement » l’efface définitivement. Pour une série, tu '
          'choisis ce que tu supprimes.',
    ],
    keywords: ['annulation', 'suppression', 'effacer', 'reporter'],
  );

  // Équipes.
  ManualEntryCopy get createTeam => const ManualEntryCopy(
    title: 'Créer une équipe',
    summary: 'La base : sans équipe, pas de joueurs ni de planning.',
    steps: [
      'Dans l’onglet « Gestion » des équipes, touche « Créer une équipe », '
          'puis donne-lui un nom et une catégorie.',
    ],
    keywords: ['ajouter', 'catégorie', 'nouvelle équipe'],
  );
  ManualEntryCopy get teamCode => const ManualEntryCopy(
    title: 'Inviter avec le code d’équipe',
    summary: 'Un seul code, et toute l’équipe rejoint le club.',
    steps: [
      'Dans « Gestion », déplie ton équipe et touche « Inviter ».',
      'Touche « Partager le lien » et envoie-le à tes joueurs. Le code '
          'expire, tu peux en régénérer un.',
    ],
    keywords: ['invitation', 'lien', 'rejoindre', 'partager', 'WhatsApp'],
  );
  ManualEntryCopy get addPlayer => const ManualEntryCopy(
    title: 'Ajouter un joueur',
    summary: 'Pour un membre déjà au club qui rejoint ton équipe.',
    steps: [
      'Dans « Gestion », déplie ton équipe et touche « Ajouter » à côté de '
          '« Joueurs ».',
      'Cherche le membre et touche « + » sur sa ligne.',
    ],
    keywords: ['effectif', 'roster', 'membre', 'recruter'],
  );
  ManualEntryCopy get sparring => const ManualEntryCopy(
    title: 'Mettre un joueur en sparring',
    summary:
        'Il s’entraîne avec l’équipe, sans être convoqué d’office aux matchs.',
    steps: [
      'Dans « Gestion », déplie ton équipe et touche la poignée de main sur '
          'la ligne du joueur.',
      'Le badge « Sparring » apparaît. Retouche la poignée de main pour '
          'revenir en arrière.',
      'Pour un match, il est « Pas convoqué » : coche-le si tu as besoin de '
          'lui.',
    ],
    keywords: ['partenaire', 'entraînement', 'remplaçant', 'convocation'],
  );
  ManualEntryCopy get federationLink => const ManualEntryCopy(
    title: 'Lier le calendrier de ta fédé',
    summary: 'Matchs et classement importés tout seuls.',
    steps: [
      'Dans « Gestion », déplie ton équipe et touche « Lier le calendrier ».',
      'Colle le lien de ta poule, pris sur le site de ta fédé, puis '
          '« Vérifier le lien ».',
    ],
    keywords: ['fédération', 'FFVB', 'FFHandball', 'FFR', 'poule', 'import'],
  );
  ManualEntryCopy get standings => const ManualEntryCopy(
    title: 'Voir le classement',
    summary: 'La poule de ton équipe, à jour depuis le site de la fédé.',
    steps: [
      'Sur l’accueil, tes équipes défilent avec leur place. Touche la tienne '
          'pour ouvrir son classement.',
      'Ou dans « Mes équipes », déplie ton équipe et touche « Classement ». '
          'Il faut avoir lié le calendrier de la fédé.',
      'Ton équipe est encadrée. Touche une équipe pour voir sa saison. Pas '
          'd’équipe à toi ? Passe par « Gestion », bloc de la fédé.',
    ],
    keywords: ['poule', 'points', 'championnat', 'résultats', 'bande'],
  );
  ManualEntryCopy get standingsNotifications => const ManualEntryCopy(
    title: 'Être prévenu des résultats',
    summary: 'Une notif quand ton équipe a joué ou change de place.',
    steps: [
      'Sur l’accueil, touche la roue crantée, puis « Notifications ».',
      '« Classement » suit tes équipes. Admin ? Active « Classements du '
          'club » pour toutes les suivre.',
    ],
    keywords: ['notification', 'classement', 'match', 'score', 'réglages'],
  );

  // Compo et séance.
  ManualEntryCopy get matchLineup => const ManualEntryCopy(
    title: 'Faire la compo d’un match',
    summary: 'Place tes titulaires sur le terrain avant le coup d’envoi.',
    steps: [
      'Ouvre le match depuis le planning, puis touche « Compos ».',
      'Fais glisser les joueurs disponibles vers leur poste.',
      'Touche « Soumettre ma compo » : l’autre coach peut la voir.',
    ],
    keywords: ['composition', 'titulaires', 'terrain', 'tactique', 'libéro'],
  );
  ManualEntryCopy get savedLineups => const ManualEntryCopy(
    title: 'Retrouver tes compos',
    summary: 'Garde ta compo type et repars de celle d’un autre coach.',
    steps: [
      'Ouvre le match depuis le planning, puis « Compos ». La disquette '
          'enregistre ta compo.',
      'L’icône juste à côté ouvre tes « Compos enregistrées », pour les '
          'réutiliser.',
      'Sur la compo d’un autre coach, touche « Partir de cette compo ».',
    ],
    keywords: ['enregistrer', 'sauvegarder', 'réutiliser', 'composition'],
  );
  ManualEntryCopy get prepareSession => const ManualEntryCopy(
    title: 'Préparer une séance',
    summary: 'Tes exercices dans l’ordre, prêts avant d’arriver au gymnase.',
    steps: [
      'Ouvre l’entraînement depuis le planning, puis touche « Préparer » '
          '(ou « Ma préparation »).',
      'Note tes idées, puis touche « Ajouter un exercice ».',
      'Donne-lui un titre, une durée et des consignes.',
      'Répète pour chaque exercice. La poignée à droite change l’ordre.',
    ],
    keywords: ['entraînement', 'exercice', 'préparation', 'programme'],
  );
  ManualEntryCopy get drawDrill => const ManualEntryCopy(
    title: 'Dessiner un exercice',
    summary: 'Joueurs, ballon et flèches : un schéma vaut mille consignes.',
    steps: [
      'Ouvre l’entraînement depuis le planning, puis « Préparer » (ou « Ma '
          'préparation »). Dans un exercice, touche « Ajouter un schéma ».',
      'Place joueurs, adversaires et ballon, puis trace au crayon ou à la '
          'flèche.',
      'Touche « Valider » pour l’ajouter à l’exercice.',
    ],
    keywords: ['schéma', 'tableau blanc', 'tactique', 'dessin', 'flèche'],
  );
  ManualEntryCopy get sessionLibrary => const ManualEntryCopy(
    title: 'Reprendre une séance passée',
    summary: 'Une séance a bien marché ? Remets-la au programme.',
    steps: [
      'Ouvre l’entraînement depuis le planning, puis « Préparer » (ou « Ma '
          'préparation »), et touche « Bibliothèque ».',
      'Trouve la séance et touche « Dupliquer dans cette séance ».',
    ],
    keywords: ['bibliothèque', 'copier', 'dupliquer', 'historique'],
  );

  // Vestiaire.
  ManualEntryCopy get trophies => const ManualEntryCopy(
    title: 'Les trophées du vestiaire',
    summary: 'Qui est toujours là, qui enchaîne : les stars sur 30 jours.',
    steps: [
      'Sur la page du club, touche « Tout voir » à côté des stars de '
          'l’équipe.',
      'Chaque trophée a son détenteur. Ils sont recalculés chaque nuit.',
    ],
    keywords: ['stars', 'récompense', 'métronome', 'assiduité'],
  );
  ManualEntryCopy get spicyTrophies => const ManualEntryCopy(
    title: 'Activer les trophées piquants',
    summary: 'Le fantôme, le retardataire, le roi du banc : ça chambre.',
    steps: [
      'Dans le vestiaire, choisis ton équipe et active « Trophées '
          'piquants ».',
      'Le « i » explique chaque trophée et qui peut le voir.',
      'Ils s’affichent au plus tard le lendemain. Coupés, ils disparaissent '
          'tout de suite.',
    ],
    keywords: ['fantôme', 'retardataire', 'banc', 'humour', 'chambrer'],
  );
  ManualEntryCopy get trophyRanking => const ManualEntryCopy(
    title: 'Le classement d’un trophée',
    summary: 'Toute l’équipe classée, pas seulement le podium.',
    steps: [
      'Dans le vestiaire, touche « Tout voir » à côté du trophée.',
      'Le classement complet de l’équipe s’ouvre, avec les scores.',
    ],
    keywords: ['podium', 'métronome', 'rang', 'score'],
  );
}
