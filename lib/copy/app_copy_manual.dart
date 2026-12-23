part of 'app_copy.dart';

/// Mode d'emploi (admins et coachs) : libellés de l'interface. Les fiches
/// sont dans [AppCopyManualPlay] et [AppCopyManualClub].
final class AppCopyManual {
  const AppCopyManual();

  AppCopyManualPlay get play => const AppCopyManualPlay();
  AppCopyManualClub get club => const AppCopyManualClub();

  String get title => 'Mode d’emploi';
  String get entrySubtitle => 'Toutes les fonctionnalités, en images';

  // Page.
  String get featuredLabel => 'À LA UNE';
  String get searchHint => 'Cherche une fonctionnalité…';
  String get searchClear => 'Effacer la recherche';
  String get usefulTitle => 'Les plus utiles';
  String get adminBadge => 'Admin';
  String entryCount(int count) => count > 1 ? '$count fiches' : '$count fiche';
  String get searchEmpty => 'Rien trouvé, même en prolongation.';
  String get searchEmptyHint =>
      'Essaie un autre mot : « match », « code », « cotisation »…';

  String categoryName(String categoryId) => switch (categoryId) {
    'planning' => 'Planning',
    'teams' => 'Équipes',
    'lineup' => 'Compo et séance',
    'locker' => 'Vestiaire',
    'messages' => 'Messages',
    'members' => 'Membres',
    _ => 'Club',
  };

  // Nouveautés (textes : distribution/release-notes/).
  String get releasesTitle => 'Quoi de neuf';
  String get currentRelease => 'Actuelle';
  String releaseVersion(String version) => 'Version $version';
  String releaseChangeCount(int count) =>
      count > 1 ? '$count nouveautés' : '$count nouveauté';
  String get releasesError => 'Impossible de charger les nouveautés.';

  // Fiche.
  String stepPosition(int step, int total) => 'Étape $step sur $total';
  String get previousStep => 'Étape précédente';
  String get nextStep => 'Étape suivante';
  String get go => 'Y aller';
  String get goIn => 'Y aller dans';
  String goInClub(String clubName) => 'Y aller dans $clubName';
  String get deniedAdminOnly =>
      'Réservé aux admins du club — demande à un admin si tu en as besoin.';
  String get deniedClosedByClub =>
      'Ton club ne t’a pas ouvert cette action, demande à un admin.';
  String get deniedCoachOnly =>
      'Réservé aux coachs de l’équipe : il faut en entraîner une pour s’en '
      'servir.';

  String get deniedNoTeam =>
      'Il faut être dans une équipe du club pour s’en servir.';

  // Compte ni admin ni coach.
  String get staffOnly => 'Le mode d’emploi est réservé aux admins et aux coachs.';
  String get backHome => 'Revenir à l’accueil';

  // Fiche ou rubrique introuvable.
  String get notFound => 'Cette fiche n’est pas disponible pour tes clubs.';
  String get backToManual => 'Voir le mode d’emploi';
}
