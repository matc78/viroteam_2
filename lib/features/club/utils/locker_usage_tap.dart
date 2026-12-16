/// Ce qu'un tap sur un trophée d'usage (le plus accro, le plus fidèle) doit
/// faire.
enum LockerUsageTapAction {
  /// Proposer l'opt-in (une seule fois par compte).
  showOptInSheet,

  /// Ouvrir le classement existant.
  openRanking,

  /// Compte de moins de 15 ans : message « Réservé aux 15 ans et plus ».
  showUnder15,

  /// Déjà dans la course, mais seul : le classement démarre au deuxième.
  showWaitForSecond,

  /// Pas dans la course (refus, ou vue enfant) : expliquer et pointer le
  /// réglage.
  showJoinExplanation,
}

/// Décide l'action d'un tap sur un trophée d'usage.
///
/// [canJoin] : le compte peut entrer dans la course (vue « Moi », pas de
/// moins de 15 ans). [optedIn] : déjà inscrit. [asked] : la feuille a déjà
/// été montrée. [hasRows] : un classement existe (au moins 2 inscrits).
/// La feuille passe avant tout le reste ; sans classement, un compte de moins
/// de 15 ans ne voit que le message d'âge.
LockerUsageTapAction decideUsageTrophyTap({
  required bool under15,
  required bool canJoin,
  required bool optedIn,
  required bool asked,
  required bool hasRows,
}) {
  if (canJoin && !optedIn && !asked) return LockerUsageTapAction.showOptInSheet;
  if (hasRows) return LockerUsageTapAction.openRanking;
  if (under15) return LockerUsageTapAction.showUnder15;
  if (optedIn) return LockerUsageTapAction.showWaitForSecond;
  return LockerUsageTapAction.showJoinExplanation;
}
