import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Garde-fou badges : pas de `Badge` Material dans l'UI. Un compteur passe
/// par `ViroCountBadge`, un statut par `ViroStatusBadge`, un rôle par
/// `ViroRoleBadge` (`lib/widgets/common/`).
void main() {
  test('aucun Badge Material dans l’UI (hors widgets communs)', () {
    final forbidden = RegExp(r'(?<![\w.])Badge(\.count)?\(');
    const roots = ['lib/features', 'lib/widgets', 'lib/screens'];
    final allowedPrefix = 'lib${Platform.pathSeparator}widgets'
        '${Platform.pathSeparator}common';
    final offending = <String>[];

    for (final root in roots) {
      final directory = Directory(root);
      expect(directory.existsSync(), isTrue, reason: 'lancer depuis la racine');
      for (final entity in directory.listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        final normalized = entity.path.replaceAll('/', Platform.pathSeparator);
        if (normalized.startsWith(allowedPrefix)) continue;
        final lines = entity.readAsLinesSync();
        for (var index = 0; index < lines.length; index++) {
          if (forbidden.hasMatch(lines[index])) {
            offending.add('${entity.path}:${index + 1}');
          }
        }
      }
    }

    expect(
      offending,
      isEmpty,
      reason: 'Utiliser ViroCountBadge / ViroStatusBadge / ViroRoleBadge : '
          '${offending.join(', ')}',
    );
  });
}
