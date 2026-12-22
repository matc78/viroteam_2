import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/config/routes/route_group_club.dart';
import 'package:viro_team_v2/config/routes/route_group_planning.dart';
import 'package:viro_team_v2/config/routes/route_group_settings.dart';
import 'package:viro_team_v2/config/routes/route_group_teams.dart';
import 'package:viro_team_v2/features/manual/data/manual_catalog.dart';
import 'package:viro_team_v2/features/manual/models/manual_entry.dart';

/// `true` si [path] correspond au motif go_router [pattern].
bool _matches(String pattern, String path) =>
    RegExp('^${pattern.replaceAll(RegExp(r':\w+'), '[^/]+')}\$').hasMatch(path);

void main() {
  final ids = [for (final entry in manualCatalog) entry.id];

  test('38 fiches, ids uniques, chaque rubrique servie', () {
    expect(ids, hasLength(38));
    expect(ids.toSet(), hasLength(38));
    expect({
      for (final entry in manualCatalog) entry.category,
    }, ManualCategory.values.toSet());
  });

  test('textes : 1 à 4 étapes courtes, titre et résumé', () {
    for (final entry in manualCatalog) {
      expect(entry.copy.title, isNotEmpty, reason: entry.id);
      expect(entry.copy.summary, isNotEmpty, reason: entry.id);
      expect(entry.copy.steps.length, inInclusiveRange(1, 4), reason: entry.id);
      for (final step in entry.copy.steps) {
        expect(step.length, inInclusiveRange(10, 140), reason: step);
      }
    }
  });

  test('chaque étape a son image, aucune orpheline, budget tenu', () {
    final expected = {
      for (final entry in manualCatalog)
        for (var i = 0; i < entry.copy.steps.length; i++) entry.imageAsset(i),
    };
    final files = Directory(
      'assets/images/manual',
    ).listSync().whereType<File>().toList();
    final actual = {for (final f in files) f.path.replaceAll(r'\', '/')};
    expect(actual, expected);
    final bytes = files.fold<int>(0, (sum, f) => sum + f.lengthSync());
    expect(bytes, lessThanOrEqualTo(5 * 1024 * 1024));
  });

  test('mises en évidence dans l\'image, sur une étape existante', () {
    for (final entry in manualCatalog) {
      entry.highlights.forEach((step, zone) {
        expect(step, inInclusiveRange(0, entry.copy.steps.length - 1));
        expect(zone.left, greaterThanOrEqualTo(0), reason: entry.id);
        expect(zone.top, greaterThanOrEqualTo(0), reason: entry.id);
        expect(zone.width, greaterThan(0), reason: entry.id);
        expect(zone.height, greaterThan(0), reason: entry.id);
        expect(zone.left + zone.width, lessThanOrEqualTo(1), reason: entry.id);
        expect(zone.top + zone.height, lessThanOrEqualTo(1), reason: entry.id);
      });
    }
  });

  test('à la une et utiles : ids connus et distincts', () {
    for (final list in [manualFeaturedIds, manualUsefulIds]) {
      expect(ids, containsAll(list));
      expect(list.toSet(), hasLength(list.length));
    }
  });

  test('« Y aller » mène à une route de l\'app', () {
    final patterns = [
      for (final GoRoute route in [
        ...clubRoutes(),
        ...planningRoutes(),
        ...teamsRoutes(),
        ...settingsRoutes(),
      ])
        route.path,
      AppRoutes.conversations,
    ];
    for (final entry in manualCatalog) {
      final path = Uri.parse(entry.destination('c1')).path;
      expect(
        patterns.any((pattern) => _matches(pattern, path)),
        isTrue,
        reason: '${entry.id} → $path',
      );
    }
  });
}
