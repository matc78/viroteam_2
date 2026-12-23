import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/manual/widgets/manual_featured_card.dart';
import 'package:viro_team_v2/features/manual/widgets/manual_release_carousel.dart';
import 'package:viro_team_v2/models/app_release.dart';
import 'package:viro_team_v2/widgets/common/viro_new_dot.dart';
import 'package:viro_team_v2/widgets/lists/app_release_list_tile.dart';

import 'manual_test_app.dart';

final _copy = AppCopy.manual;

/// De 3.11.0 à 3.0.0, cinq nouveautés chacune.
final _releases = [
  for (var minor = 11; minor >= 0; minor--)
    AppRelease(
      version: '3.$minor.0',
      changes: [
        for (var i = 1; i <= 5; i++)
          'Nouveauté $i de la 3.$minor, avec un texte assez long pour passer '
              'sur plusieurs lignes de la carte',
      ],
    ),
];

/// Version de la carte qui porte la pastille.
Finder _dotOn(String version) => find.ancestor(
  of: find.text(_copy.releaseVersion(version)),
  matching: find.byWidgetPredicate((w) => w is ViroNewDot && w.visible),
);

double _top(WidgetTester tester, String version) => tester
    .getTopLeft(
      find.ancestor(
        of: find.text(_copy.releaseVersion(version)),
        matching: find.byType(AppReleaseListTile),
      ),
    )
    .dy;

void main() {
  testWidgets('carrousel au-dessus de la une, masqué en recherche', (
    tester,
  ) async {
    useSurface(tester, const Size(400, 1600));
    await pumpManual(tester, AppRoutes.manual, releases: _releases);
    final carousel = find.byType(ManualReleaseCarousel);
    expect(
      tester.getBottomLeft(carousel).dy,
      lessThanOrEqualTo(
        tester.getTopLeft(find.byType(ManualFeaturedCard)).dy,
      ),
    );
    final newest = tester.getTopLeft(find.text(_copy.releaseVersion('3.11.0')));
    final previous = tester.getTopLeft(
      find.text(_copy.releaseVersion('3.10.0')),
    );
    expect(newest.dx, lessThan(previous.dx));
    await tester.enterText(find.byType(TextField), 'excel');
    await tester.pumpAndSettle();
    expect(carousel, findsNothing);
  });

  testWidgets('sans notes : la page s\'affiche sans carrousel', (tester) async {
    await pumpManual(tester, AppRoutes.manual);
    expect(find.byType(ManualReleaseCarousel), findsNothing);
    expect(find.byType(ManualFeaturedCard), findsOneWidget);
  });

  testWidgets('tap sur une carte : page ouverte sur cette version', (
    tester,
  ) async {
    useSurface(tester, const Size(400, 800));
    await pumpManual(tester, AppRoutes.manual, releases: _releases);
    await tester.tap(find.text(_copy.releaseVersion('3.10.0')));
    await tester.pumpAndSettle();
    expect(find.byType(AppReleaseListTile), findsNWidgets(_releases.length));
    expect(_top(tester, '3.11.0'), lessThan(0));
    expect(_top(tester, '3.10.0'), inInclusiveRange(0, 200));
  });

  testWidgets('pastille sur la dernière version, effacée une fois ouverte', (
    tester,
  ) async {
    useSurface(tester, const Size(400, 800));
    await pumpManual(
      tester,
      AppRoutes.manual,
      releases: _releases,
      seenRelease: '3.10.0',
    );
    expect(_dotOn('3.11.0'), findsOneWidget);
    expect(_dotOn('3.10.0'), findsNothing);
    await tester.tap(find.text(_copy.releaseVersion('3.10.0')));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ManualReleaseCarousel), findsOneWidget);
    expect(_dotOn('3.11.0'), findsNothing);
  });

  testWidgets('dernière version déjà vue : pas de pastille', (tester) async {
    await pumpManual(
      tester,
      AppRoutes.manual,
      releases: _releases,
      seenRelease: '3.11.0',
    );
    expect(_dotOn('3.11.0'), findsNothing);
  });

  testWidgets('version inconnue : haut de la page', (tester) async {
    useSurface(tester, const Size(400, 800));
    await pumpManual(
      tester,
      AppRoutes.manualReleasesPath('9.9.9'),
      releases: _releases,
    );
    expect(_top(tester, '3.11.0'), inInclusiveRange(0, 200));
  });

  testWidgets('joueur seulement : page fermée', (tester) async {
    await pumpManual(
      tester,
      AppRoutes.manualReleases,
      clubs: const {'c1': manualPlayer},
      releases: _releases,
    );
    expect(find.text(_copy.staffOnly), findsOneWidget);
    expect(find.byType(AppReleaseListTile), findsNothing);
  });

  testWidgets('petit écran et grands caractères : pas de débordement', (
    tester,
  ) async {
    useSurface(tester, const Size(320, 568));
    await pumpManual(
      tester,
      AppRoutes.manual,
      textScale: 2,
      releases: _releases,
    );
    expect(tester.takeException(), isNull);
    await tester.tap(find.text(_copy.releaseVersion('3.11.0')));
    await tester.pumpAndSettle();
    expect(find.byType(AppReleaseListTile), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
