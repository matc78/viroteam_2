/// Ce qu'un tap sur un trophée d'usage (le plus accro, le plus fidèle) doit
/// faire.
enum LockerUsageTapAction {
  /// Mesure d'audience jamais répondue : montrer son écran (l'accepter fait
  /// entrer dans la course).
  askAnalyticsConsent,

  /// Ouvrir le classement existant.
  openRanking,

  /// Compte de moins de 15 ans : message « Réservé aux 15 ans et plus ».
  showUnder15,

  /// Déjà dans la course, mais seul : le classement démarre au deuxième.
  showWaitForSecond,

  /// Pas dans la course (mesure d'audience refusée, ou vue enfant) :
  /// expliquer et pointer le réglage.
  showJoinExplanation,
}

/// Décide l'action d'un tap sur un trophée d'usage.
///
/// [canJoin] : le compte peut entrer dans la course (vue « Moi », pas de
/// moins de 15 ans). [optedIn] : déjà inscrit. [consentUnknown] : la mesure
/// d'audience n'a jamais été acceptée ni refusée sur cet appareil.
/// [hasRows] : un classement existe (au moins 2 inscrits). L'écran de
/// consentement passe avant tout le reste ; sans classement, un compte de
/// moins de 15 ans ne voit que le message d'âge.
LockerUsageTapAction decideUsageTrophyTap({
  required bool under15,
  required bool canJoin,
  required bool optedIn,
  required bool consentUnknown,
  required bool hasRows,
}) {
  if (canJoin && !optedIn && consentUnknown) {
    return LockerUsageTapAction.askAnalyticsConsent;
  }
  if (hasRows) return LockerUsageTapAction.openRanking;
  if (under15) return LockerUsageTapAction.showUnder15;
  if (optedIn) return LockerUsageTapAction.showWaitForSecond;
  return LockerUsageTapAction.showJoinExplanation;
}
