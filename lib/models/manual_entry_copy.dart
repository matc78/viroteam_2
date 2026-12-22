/// Textes d'une fiche du mode d'emploi (rédigés dans `AppCopy.manual`).
class ManualEntryCopy {
  const ManualEntryCopy({
    required this.title,
    required this.summary,
    required this.steps,
    this.keywords = const [],
  });

  final String title;

  /// Une phrase : à quoi ça sert.
  final String summary;

  /// Un texte par étape, dans l'ordre des captures.
  final List<String> steps;

  /// Synonymes cherchés mais jamais affichés.
  final List<String> keywords;
}
