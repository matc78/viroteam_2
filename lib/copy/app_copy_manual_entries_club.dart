part of 'app_copy.dart';

/// Fiches du mode d'emploi : messages, membres, club.
final class AppCopyManualClub {
  const AppCopyManualClub();

  // Messages.
  ManualEntryCopy get chats => const ManualEntryCopy(
    title: 'Écrire dans les discussions',
    summary: 'Tes équipes, les parents et le staff, au même endroit.',
    steps: [
      'Choisis une discussion dans la liste, ou touche « + » pour en ouvrir '
          'une.',
      'Choisis le club et la personne, puis « Démarrer ».',
      'Écris ton message et envoie. Le « + » ajoute une pièce jointe.',
    ],
    keywords: ['message', 'chat', 'conversation', 'parents', 'messagerie'],
  );
  ManualEntryCopy get createChannel => const ManualEntryCopy(
    title: 'Créer un canal',
    summary: 'Un fil en lecture seule pour informer plusieurs équipes.',
    steps: [
      'Dans les discussions, touche le mégaphone en haut.',
      'Choisis catégories, équipes ou parents, donne un titre, puis « Créer '
          'le canal ».',
    ],
    keywords: ['groupe', 'diffusion', 'catégorie', 'message', 'chat'],
  );
  ManualEntryCopy get publishAnnouncement => const ManualEntryCopy(
    title: 'Publier une annonce',
    summary: 'L’info à ne pas rater, avec une date de fin.',
    steps: [
      'Dans « Annonces », touche « Nouvelle annonce ».',
      'Écris ton message et choisis jusqu’à quand il s’affiche.',
      'Choisis les destinataires, puis « Publier ».',
    ],
    keywords: ['information', 'communiquer', 'prévenir', 'message'],
  );

  // Membres.
  ManualEntryCopy get importMembers => const ManualEntryCopy(
    title: 'Importer ta liste de membres',
    summary: 'Tout le club d’un coup, depuis un fichier CSV ou Excel.',
    steps: [
      'Dans « Gérer les membres », touche l’icône d’import en haut à droite.',
      'L’import se fait sur le site : copie le lien et ouvre-le sur ton '
          'ordi.',
    ],
    keywords: ['CSV', 'Excel', 'fichier', 'tableur', 'site', 'ordinateur'],
  );
  ManualEntryCopy get inviteUnregistered => const ManualEntryCopy(
    title: 'Inviter les non-inscrits',
    summary: 'Un e-mail d’invitation à tous ceux qui n’ont pas de compte.',
    steps: [
      'Touche « Inviter les non inscrits », ou « Envoyer » sur une ligne pour '
          'un seul membre.',
    ],
    keywords: ['invitation', 'e-mail', 'mail', 'relance', 'compte'],
  );
  ManualEntryCopy get memberPermissions => const ManualEntryCopy(
    title: 'Donner des droits',
    summary: 'Partage le boulot : chacun ses responsabilités.',
    steps: [
      'Touche les trois points sur la ligne du membre, puis « Gérer les '
          'droits ».',
      '« Administrateur » donne tous les droits, y compris celui d’en '
          'attribuer.',
      'Sinon, un raccourci (« Responsable cotisations »…) coche les droits '
          'utiles d’un coup.',
      'Ajuste au détail si besoin, puis « Enregistrer ».',
    ],
    keywords: ['admin', 'rôle', 'permission', 'responsable', 'bureau'],
  );
  ManualEntryCopy get inviteParent => const ManualEntryCopy(
    title: 'Inviter un parent',
    summary: 'Le parent suit son enfant et répond à sa place.',
    steps: [
      'Touche les trois points sur la ligne du joueur, puis « Inviter un '
          'parent ».',
      'C’est aussi possible depuis sa fiche, avec « Accès parent » ou '
          '« Parent ».',
    ],
    keywords: ['famille', 'enfant', 'tuteur', 'mineur'],
  );
  ManualEntryCopy get memberSheet => const ManualEntryCopy(
    title: 'La fiche d’un membre',
    summary: 'Identité, e-mail et parents, au même endroit.',
    steps: [
      'Filtre ou cherche dans la liste, puis touche le membre.',
      'Pas encore inscrit ? Corrige, puis « Enregistrer ». Une fois inscrit, '
          'son nom et son e-mail viennent de son compte.',
    ],
    keywords: ['profil', 'modifier', 'nom', 'licence', 'contact'],
  );

  // Club.
  ManualEntryCopy get feesTracking => const ManualEntryCopy(
    title: 'Suivre les cotisations',
    summary: 'Qui a payé, qui est en retard, combien il reste.',
    steps: [
      'Sur la page du club, ouvre le menu et touche « Suivi cotisations ».',
      'Le total encaissé est en haut, puis les membres en attente et à jour.',
    ],
    keywords: ['paiement', 'argent', 'payer', 'retard', 'trésorier'],
  );
  ManualEntryCopy get feesSetup => const ManualEntryCopy(
    title: 'Configurer les cotisations',
    summary: 'La saison, la date limite et les tarifs du club.',
    steps: [
      'Dans l’onglet « Configuration », choisis la saison et la date limite '
          'de paiement.',
      'Touche « Ajouter un palier » pour chaque tarif, puis « Enregistrer ».',
    ],
    keywords: ['tarif', 'palier', 'prix', 'montant', 'paiement', 'IBAN'],
  );
  ManualEntryCopy get attendance => const ManualEntryCopy(
    title: 'Suivre les présences',
    summary: 'Le taux de présence par équipe, puis joueur par joueur.',
    steps: [
      'Choisis la période : 30 jours, 3 mois ou la saison.',
      'Touche une équipe pour voir le détail de chaque joueur.',
    ],
    keywords: ['assiduité', 'absence', 'statistiques', 'taux'],
  );
  ManualEntryCopy get activityLog => const ManualEntryCopy(
    title: 'Voir les dernières actions',
    summary: 'Qui a créé ou modifié quoi dans le club.',
    steps: [
      'Dans le menu du club, « Dernières actions » liste les changements, '
          'du plus récent au plus ancien.',
    ],
    keywords: ['journal', 'historique', 'activité', 'modification'],
  );
  ManualEntryCopy get clubLook => const ManualEntryCopy(
    title: 'Logo, couleur et lieux du club',
    summary: 'L’app aux couleurs du club, et tes gymnases déjà prêts.',
    steps: [
      'Dans « Apparence », change le logo et la couleur, puis '
          '« Enregistrer ».',
      'Dans « Lieux », ajoute tes gymnases et stades : ils seront proposés '
          'au planning.',
    ],
    keywords: ['apparence', 'gymnase', 'stade', 'adresse', 'image'],
  );
  ManualEntryCopy get equipment => const ManualEntryCopy(
    title: 'Gérer les équipements',
    summary: 'Ballons, chasubles, filets : combien, où et dans quel état.',
    steps: [
      'Dans « Équipements », touche « + » pour ajouter du matériel, sa '
          'quantité et son état.',
    ],
    keywords: ['matériel', 'inventaire', 'stock', 'ballon', 'maillot'],
  );
  ManualEntryCopy get coachRights => const ManualEntryCopy(
    title: 'Régler les droits des coachs',
    summary: 'Ce que chaque coach peut faire sur ses équipes.',
    steps: [
      'Dans les paramètres du club, descends jusqu’à « Droits de coach ».',
      'Active ou coupe chaque droit, puis enregistre. C’est le même réglage '
          'pour tous les coachs.',
    ],
    keywords: ['permission', 'entraîneur', 'autoriser', 'paramètres'],
  );
}
