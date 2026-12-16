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
  String get noStatsYetTitle => 'Pas encore de trophée à distribuer';
  String get loadError => 'Impossible d’ouvrir le vestiaire.';
  String get notEnoughGames => 'Pas assez de matchs';

  // --- Période et fraîcheur ---
  String get periodLabel => '30 derniers jours';
  String updatedAt(String day) => 'Mis à jour $day';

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

  // --- Réglage coach : trophée piquant ---
  String get spicyToggleTitle => 'Trophée du fantôme';
  String get spicyToggleSubtitle =>
      'Le fantôme : le plus absent de l’équipe, nommé devant tout le monde. '
      'Visible dès la prochaine mise à jour, cette nuit.';
  String get spicyToggleError => 'Impossible de modifier ce réglage.';

  // --- Unités ---
  String presenceValue(int percent) => '$percent\u00A0%';
  String absencesValue(int count) => count <= 1 ? '$count absence' : '$count absences';
  String convocationsValue(int count) => count <= 1 ? '$count convoc' : '$count convocs';
  String streakValue(int count) => '$count d’affilée';
  String startsValue(int count) => count <= 1 ? '$count match' : '$count matchs';
  String benchValue(int count) => '$count fois';
  String winsValue(int count) => count <= 1 ? '$count victoire' : '$count victoires';
  String playersValue(int count) => count <= 1 ? '$count joueur' : '$count joueurs';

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
  String get homeMatchesTitle => 'À domicile cette semaine';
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
}
