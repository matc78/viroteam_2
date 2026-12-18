part of 'app_copy.dart';

/// Textes du vestiaire (trophées, carte perso, défi) de la page club.
final class AppCopyClubLocker {
  const AppCopyClubLocker();

  // --- Section ---
  String get sectionTitle => 'Le vestiaire';
  String get sectionSubtitle => 'Les 30 derniers jours, sans pitié ni rancune.';
  String get clubScopeLabel => 'Club';
  String coachScopeLabel(String teamName) => '$teamName · coach';
  String get emptyTitle => 'Rejoins une équipe pour entrer dans le vestiaire';
  String get emptyBody =>
      'Les trophées arrivent dès que ton équipe a quelques séances au compteur.';
  /// Personne n'est encore classé : il faut [min] séances au compteur.
  String notEnoughSessions(int min) =>
      'Il faut $min séances au compteur pour décrocher un trophée';
  String get notEnoughSessionsHint =>
      'Comptées sur les 30 derniers jours, matchs compris.';
  String get loadError => 'Impossible d’ouvrir le vestiaire.';
  String get notEnoughGames => 'Pas assez de matchs';

  // --- Période et fraîcheur ---
  String get periodLabel => '30 derniers jours';
  String updatedAt(String when) => 'Mis à jour le $when';
  String nextUpdateAt(String when) => 'Prochaine mise à jour le $when';

  // --- Repli quand un nom manque ---
  String get unknownPerson => 'Un joueur';
  String get unknownTeam => 'Une équipe';

  // --- Carte perso ---
  String get cardTitle => 'Ta carte';
  String childCardTitle(String firstName) => 'Sa saison, $firstName';
  String get cardPresence => 'Présence';
  String get cardConvoked => 'Convocs';
  String get cardStreak => 'Série en cours';
  String get cardBestStreak => 'Meilleure série';
  String rankOf(int rank, int total) =>
      '${rank == 1 ? '1er' : '${rank}e'} sur $total';

  // --- Trophées : titres et sous-titres ---
  String get presenceTitle => 'Le métronome';
  String get presenceSubtitle => 'Toujours là, séance après séance';
  String get absencesTitle => 'Le fantôme';
  String get absencesSubtitle => 'Souvent attendu, rarement aperçu';
  String get convocationsTitle => 'Le chouchou';
  String get convocationsSubtitle => 'Le plus souvent convoqué';
  String get streakTitle => 'La machine';
  String get streakSubtitle => 'La plus longue série de présences';
  String get startsTitle => 'L’indéboulonnable';
  String get startsSubtitle => 'Titulaire dans la compo, ou presque';
  String get benchTitle => 'Le roi du banc';
  String get benchSubtitle => 'Prêt à rentrer, toujours chaud';
  String get teamPresenceTitle => 'L’équipe la plus assidue';
  String get teamPresenceSubtitle => 'Le meilleur taux de présence';
  String get teamAbsenceTitle => 'L’équipe fantôme';
  String get teamAbsenceSubtitle => 'Le plus de chaises vides';
  String get teamWinStreakTitle => 'L’équipe en feu';
  String get teamWinStreakSubtitle => 'La plus belle série de victoires';
  String get tribeTitle => 'La tribu';
  String get tribeSubtitle => 'Le plus grand effectif';
  String get pillarTitle => 'Le pilier du club';
  String get pillarSubtitle => 'Le plus fidèle, toutes équipes confondues';
  String get quickestTitle => 'L’éclair';
  String get quickestSubtitle => 'Le plus rapide à répondre après la convoc';
  String get slowestTitle => 'Le retardataire';
  String get slowestSubtitle => 'Répond aux convocs sur la ligne d’arrivée';
  String get mostTimeTitle => 'Le plus accro';
  String get mostTimeSubtitle => 'Le plus de temps passé sur l’app';
  String get mostOpensTitle => 'Le plus fidèle';
  String get mostOpensSubtitle => 'Ouvre l’app plus souvent que tout le monde';
  String get goldenFingerTitle => 'Le doigt d’or';
  String get goldenFingerSubtitle => 'Le record de taps en 10 secondes';

  // --- Réglage coach : trophées piquants ---
  String get spicyToggleTitle => 'Trophées piquants';
  String get spicyToggleError => 'Impossible de modifier ce réglage.';
  String get spicyInfoLabel => 'C’est quoi, les trophées piquants ?';
  String get spicyInfoIntro =>
      'Trois trophées qui chambrent. Coupés, personne ne les voit ; activés, '
      'ils s’affichent dans le vestiaire de l’équipe.';
  String get absencesInfo => 'Le plus absent aux convocs.';
  String get slowestInfo => 'Le plus lent à répondre après la convoc.';
  String get benchInfo =>
      'Le plus souvent sur le banc en match (vu des coachs et des admins).';
  String get spicyInfoTiming =>
      'Activés, ils apparaissent au plus tard après la mise à jour de la nuit. '
      'Coupés, ils disparaissent tout de suite.';
  String get spicyInfoClose => 'Compris';

  // --- Unités ---
  String presenceValue(int percent) => '$percent\u00A0%';
  String absencesValue(int count) => count <= 1 ? '$count absence' : '$count absences';
  String convocationsValue(int count) => count <= 1 ? '$count convoc' : '$count convocs';
  String streakValue(int count) => '$count d’affilée';
  String startsValue(int count) => count <= 1 ? '$count match' : '$count matchs';
  String benchValue(int count) => '$count fois';
  String winsValue(int count) => count <= 1 ? '$count victoire' : '$count victoires';
  String playersValue(int count) => count <= 1 ? '$count joueur' : '$count joueurs';

  /// Durée courte : « 2 j 4 h » (un jour ou plus), « 5 h 20 » (une heure ou
  /// plus), sinon « 12 min ». Les zéros de fin sont omis (« 2 j », « 5 h »).
  String leadValue(Duration duration) {
    final minutes = duration.inMinutes < 0 ? 0 : duration.inMinutes;
    final days = minutes ~/ (24 * 60);
    final hours = (minutes ~/ 60) % 24;
    final rest = minutes % 60;
    if (minutes < 1) return '< 1 min';
    if (days > 0) return hours == 0 ? '$days j' : '$days j $hours h';
    if (minutes >= 60) return rest == 0 ? '$hours h' : '$hours h ${_twoDigits(rest)}';
    return '$rest min';
  }

  /// Score court du retardataire : délai médian, « 2 j de délai ».
  String delayRowValue(String delay) => '$delay de délai';
  String unansweredValue(int count) => '$count sans réponse';

  /// Temps passé sur l'app (cumul) : « 14 h 20 », « 45 min ».
  String timeValue(int seconds) {
    final minutes = seconds < 0 ? 0 : seconds ~/ 60;
    final hours = minutes ~/ 60;
    final rest = minutes % 60;
    if (minutes < 1) return '< 1 min';
    if (hours == 0) return '$rest min';
    return rest == 0 ? '$hours h' : '$hours h ${_twoDigits(rest)}';
  }

  String opensValue(int count) => count <= 1 ? '$count ouverture' : '$count ouvertures';
  String tapsValue(int count) => count <= 1 ? '$count tap' : '$count taps';

  String _twoDigits(int value) => value.toString().padLeft(2, '0');

  // --- Carte perso : réactivité ---
  String cardLead(String lead) =>
      'Tu réponds en moyenne $lead avant l’événement';
  String childCardLead(String lead) =>
      'Répond en moyenne $lead avant l’événement';
  String cardDelay(String delay) => 'Tu réponds en $delay après la convoc';
  String childCardDelay(String delay) => 'Répond en $delay après la convoc';

  // --- Course au plus accro (opt-in d'usage) ---
  /// Appel de la ligne : « aide le dev » tant que la mesure d'audience n'est
  /// pas répondue (le tap ouvre son écran), sinon l'invitation simple à la
  /// course.
  String joinRaceTitle({required bool askHelp}) =>
      askHelp ? 'Aide le dev, stp 🥺' : 'Rejoins la course';
  String joinRaceSemantics(String title, String subtitle) =>
      '$title, $subtitle. Rejoins la course';
  String get joinRaceWaiting => 'T’es dedans, il manque un coéquipier';
  String get joinRaceBody =>
      'Il faut au moins deux joueurs dans la course pour un classement.';
  String get usageUnder15 => 'Réservé aux 15 ans et plus';
  String get usageWaitForSecond =>
      'T’es dans la course. Le classement démarre dès qu’un deuxième '
      'coéquipier la rejoint.';
  String get usageJoinInSettings =>
      'Pour y entrer, active les statistiques d’usage dans Paramètres > '
      'Confidentialité.';
  String get usageRaceNotice =>
      'T’es dans la course au plus accro : ton équipe voit ton temps sur '
      'l’app. Tu peux en sortir dans Paramètres > Confidentialité.';

  // --- Le doigt d'or (clicker) ---
  String get gameIntro => 'Tape le plus vite possible pendant 10 secondes.';
  String get gameStart => 'C’est parti';
  String gameCountdown(int seconds) => '$seconds';
  String get gameTap => 'Tape !';
  String gameTimeLeft(int seconds) => '$seconds s';
  String gameScore(int taps) => tapsValue(taps);
  String get gameResultTitle => 'Fin de la partie';
  String get gameNewRecord => 'Nouveau record !';
  String gameRecord(int best) => 'Ton record : ${tapsValue(best)}';
  String gameRank(int rank) => '${_ordinal(rank)} de l’équipe';
  String get gameNextMonday => 'Prochaine partie lundi';
  String get gameScoreRefused => 'Score non retenu';
  String get gameScoreRefusedBody =>
      'Cette partie ne compte pas au classement. Prochaine partie lundi.';
  String get gameAlreadyPlayed => 'Tu as déjà joué cette semaine.';
  String get gamePlayersOnly => 'Réservé aux joueurs de l’équipe';
  String get gameError => 'Impossible de lancer la partie.';
  String get gameSubmitError => 'Impossible d’enregistrer ton score.';
  String get gameSeeRanking => 'Voir le classement';
  String get gameNoRecord => 'Aucun record pour l’instant : à toi de jouer.';
  String gameTargetSemantics(int taps) => 'Cible, ${tapsValue(taps)}';
  String get gamePlay => 'Jouer';
  String get gameRetry => 'Réessayer';
  String get gameSubmitErrorBody =>
      'Ton score n’a pas pu être envoyé. Cette partie compte pour la '
      'semaine. Prochaine partie lundi.';
  String get gameRecordsTitle => 'Les records';
  String get goldenFingerNoRecord => 'Personne n’a encore joué';
  String trophyCalloutSemantics(
    String title,
    String subtitle,
    String callout,
  ) => '$title, $subtitle. $callout';

  // --- Podium, trophées et classement complet ---
  String get seeAll => 'Tout voir';
  String seeAllSemantics(String trophyTitle) =>
      'Voir tout le classement : $trophyTitle';
  String get trophiesTitle => 'Les trophées du vestiaire';
  String holderLine(String name, String value) => '$name · $value';
  String trophySemantics(
    String title,
    String subtitle,
    String holder,
    String value,
  ) =>
      '$title, $subtitle. En tête : $holder, $value. Voir le classement';
  String podiumSemantics(int rank, String name, String value) =>
      '${_ordinal(rank)} : $name, $value';
  String rankingSubtitle(String subtitle, String scopeLabel) =>
      '$subtitle · $scopeLabel';
  String get unrankedMark => '–';
  String rankingRowSemantics(int? rank, String name, String value) =>
      rank == null
          ? '$name, $notEnoughGames'
          : '${_ordinal(rank)} : $name, $value';
  String cardSubtitle(String teamName) => '$teamName · $periodLabel';
  String cardStatSemantics(String label, String value) => '$label : $value';

  String _ordinal(int rank) => rank == 1 ? '1er' : '${rank}e';

  // --- Vitrine : en-tête et matchs à domicile ---
  String seasonLabel(String season) => 'Saison $season';
  String teamsCount(int count) =>
      count <= 1 ? '$count équipe' : '$count équipes';
  String get homeMatchesTitle => 'Viens supporter à domicile';
  String homeMatchesCount(int count) =>
      count <= 1 ? '$count match' : '$count matchs';

  /// Position dans le carrousel quand il y a trop de cartes pour des points.
  String homeMatchesPage(int page, int total) => '$page/$total';
  String get opponentTbd => 'Adversaire à venir';
  String get versus => 'vs';
  String rankUpSemantics(int places) =>
      places <= 1 ? 'gagne 1 place' : 'gagne $places places';
  String rankDownSemantics(int places) =>
      places <= 1 ? 'perd 1 place' : 'perd $places places';
  String homeMatchSemantics({
    required String day,
    required String time,
    required String team,
    required String club,
    required String opponent,
    String? venue,
  }) {
    final when = time.isEmpty ? day : '$day à $time';
    final where = venue == null || venue.isEmpty ? '' : ', $venue';
    return '$when, $team : $club contre $opponent$where. Voir le match';
  }

  // --- Phrase de défi (carte perso) ---
  String get challengeFirst =>
      'Tu mènes le classement : garde le maillot de leader.';
  String challengeLast(String aheadName) =>
      'Dernier pour l’instant : $aheadName est à portée, la remontée commence.';
  String challengeTie(String otherName) =>
      'Ex aequo avec $otherName : le prochain match fera la différence.';
  String challengeGap(String aheadName, int points) =>
      '$aheadName n’a que $points ${points <= 1 ? 'point' : 'points'} d’avance : '
      'ça se rattrape.';

  // --- Fiche club : bande d'équipe, têtes d'affiche, ta saison ---
  String rankTrendSemantics(int rank, int movement) {
    final place = '${_ordinal(rank)} du classement';
    if (movement > 0) return '$place, ${rankUpSemantics(movement)}';
    if (movement < 0) return '$place, ${rankDownSemantics(-movement)}';
    return place;
  }

  String get bandWinStreak => 'victoires\nde suite';
  String get bandPresence => 'de présence\nsur 30 jours';
  String get bandPlayers => 'joueurs';
  String bandNextMatchSemantics(String day, String opponent) =>
      'Prochain match $day contre $opponent. Ouvrir le match';
  String get bandNextTraining => 'Prochain entraînement';
  String bandNextTrainingSemantics(String day) =>
      'Prochain entraînement $day. Ouvrir l’entraînement';
  String get bandNothingPlanned => 'Rien de prévu pour l’instant';
  String bandPageSemantics(int page, int total) => 'Équipe $page sur $total';
  String get headlinersTitle => 'Les stars de l’équipe';
  String get headlinersClubTitle => 'Les stars du club';
  String get headlinersSeeAllSemantics => 'Ouvrir le vestiaire';
  String headlinerSemantics(String name, String trophy) =>
      '$name, $trophy. Voir le classement';

  /// Légende d'une tête d'affiche partagée par [count] ex aequo.
  String headlinerTiedPlayers(int count) => '$count joueurs';
  String headlinerTiedTeams(int count) => '$count équipes';
  String headlinerTieMore(int count) => '+$count';
  String get seasonTitle => 'Ta saison';
  String get seasonDetail => 'Détail';
  String get seasonDetailSemantics => 'Voir le détail dans le vestiaire';
  String seasonPresenceTitle(int percent) => '$percent %';
  String seasonPresenceDetail(int? rank) => rank == null
      ? 'de présence'
      : 'de présence · ${_ordinal(rank)} de l’équipe';
  String seasonStreakTitle(int streak) => 'Série de $streak';
  String seasonStreakDetail(int best) => 'record : $best';

  /// Nom court d'un trophée sous une tête d'affiche (sans article).
  String get presenceShort => 'Métronome';
  String get absencesShort => 'Fantôme';
  String get convocationsShort => 'Chouchou';
  String get streakShort => 'Machine';
  String get startsShort => 'Indéboulonnable';
  String get benchShort => 'Roi du banc';
  String get teamPresenceShort => 'Assidue';
  String get teamAbsenceShort => 'Équipe fantôme';
  String get teamWinStreakShort => 'En feu';
  String get tribeShort => 'Tribu';
  String get pillarShort => 'Pilier';
  String get quickestShort => 'Éclair';
  String get slowestShort => 'Retardataire';
  String get mostTimeShort => 'Accro';
  String get mostOpensShort => 'Fidèle';
  String get goldenFingerShort => 'Doigt d’or';
}
