/// Version publiée de l'app et ses nouveautés, telles qu'écrites pour les
/// stores.
class AppRelease {
  const AppRelease({required this.version, required this.changes});

  /// Lit les notes [text] de la [version] : chaque ligne « - … » est une
  /// nouveauté, une ligne sans tiret prolonge la précédente.
  factory AppRelease.parse(String version, String text) {
    final changes = <String>[];
    for (final rawLine in text.split('\n')) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;
      if (line.startsWith('- ')) {
        changes.add(line.substring(2).trim());
      } else if (changes.isEmpty) {
        changes.add(line);
      } else {
        changes.last = '${changes.last} $line';
      }
    }
    return AppRelease(version: version, changes: changes);
  }

  /// Numéro `X.Y.Z`.
  final String version;
  final List<String> changes;

  /// Ordre d'affichage, la version la plus récente d'abord (2.2.12 avant
  /// 2.2.9).
  static int compareNewestFirst(AppRelease a, AppRelease b) {
    final left = _parts(a.version);
    final right = _parts(b.version);
    for (var i = 0; i < left.length; i++) {
      final order = right[i].compareTo(left[i]);
      if (order != 0) return order;
    }
    return 0;
  }

  static List<int> _parts(String version) => [
    for (final part in version.split('.')) int.parse(part),
  ];
}
