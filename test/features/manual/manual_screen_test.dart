import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_manual.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/manual/widgets/manual_category_grid.dart';
import 'package:viro_team_v2/features/manual/widgets/manual_featured_card.dart';
import 'package:viro_team_v2/features/manual/widgets/manual_useful_carousel.dart';
import 'package:viro_team_v2/widgets/common/viro_card.dart';
import 'package:viro_team_v2/widgets/common/viro_empty_error_state.dart';
import 'package:viro_team_v2/widgets/common/viro_status_badge.dart';
import 'package:viro_team_v2/widgets/lists/manual_entry_list_tile.dart';

import 'manual_test_app.dart';

const _url = '/manual';
final _copy = AppCopy.manual;

/// Carte de la rubrique [id] dans la grille.
Finder _category(String id) => find.ancestor(
  of: find.descendant(
    of: find.byType(ManualCategoryGrid),
    matching: find.text(_copy.categoryName(id)),
  ),
  matching: find.byType(ViroCard),
);

Finder _in(Finder card, Finder what) =>
    find.descendant(of: card, matching: what);

void main() {
  testWidgets('page : à la une, recherche, rubriques, utiles', (tester) async {
    useSurface(tester, const Size(400, 1600));
    final analytics = await pumpManual(tester, _url);
    expect(find.byType(ManualFeaturedCard), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.byType(ManualUsefulCarousel), findsOneWidget);
    expect(_in(_category('planning'), find.text('8 fiches')), findsOneWidget);
    expect(_in(_category('messages'), find.text('3 fiches')), findsOneWidget);
    expect(analytics.calls, ['opened']);
  });

  testWidgets('pastille Admin : rubrique entièrement réservée seulement', (
    tester,
  ) async {
    useSurface(tester, const Size(400, 1600));
    await pumpManual(tester, _url, clubs: const {'c1': manualCoach});
    final badge = find.byType(ViroStatusBadge);
    expect(_in(_category('members'), badge), findsOneWidget);
    expect(_in(_category('club'), badge), findsNothing);
    expect(_in(_category('planning'), badge), findsNothing);
  });

  testWidgets('compteurs selon les fiches visibles', (tester) async {
    useSurface(tester, const Size(400, 1600));
    await pumpManual(tester, _url, chatLive: false, sport: 'Tennis');
    expect(_in(_category('messages'), find.text('1 fiche')), findsOneWidget);
    expect(_in(_category('teams'), find.text('4 fiches')), findsOneWidget);
    expect(_in(_category('lineup'), find.text('3 fiches')), findsOneWidget);
  });

  testWidgets('recherche : résultats, puis retour à la page', (tester) async {
    useSurface(tester, const Size(400, 1600));
    await pumpManual(tester, _url);
    await tester.enterText(find.byType(TextField), 'excel');
    await tester.pumpAndSettle();
    expect(find.byType(ManualCategoryGrid), findsNothing);
    expect(find.byType(ManualUsefulCarousel), findsNothing);
    expect(find.byType(ManualEntryListTile), findsOneWidget);
    expect(find.text(_copy.club.importMembers.title), findsOneWidget);
    // Le champ garde le focus : la saisie n'est pas coupée.
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus,
      isTrue,
    );
    await tester.tap(find.byTooltip(_copy.searchClear));
    await tester.pumpAndSettle();
    expect(find.byType(ManualCategoryGrid), findsOneWidget);
  });

  testWidgets('recherche sans résultat : comptée une fois, après une pause', (
    tester,
  ) async {
    final analytics = await pumpManual(tester, _url);
    await tester.enterText(find.byType(TextField), 'zz');
    await tester.pump(const Duration(milliseconds: 200));
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump();
    expect(find.byType(ViroEmptyState), findsOneWidget);
    expect(analytics.calls, isNot(contains('searchEmpty')));
    await tester.pump(ViroManual.searchSettle);
    await tester.pump(ViroManual.searchSettle);
    expect(analytics.calls.where((c) => c == 'searchEmpty'), hasLength(1));
  });

  testWidgets('joueur seulement : page fermée', (tester) async {
    final analytics = await pumpManual(
      tester,
      _url,
      clubs: const {'c1': manualPlayer},
    );
    expect(find.text(_copy.staffOnly), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(analytics.calls, isEmpty);
  });

  testWidgets('cartes lues une seule fois', (tester) async {
    useSurface(tester, const Size(400, 1600));
    final semantics = tester.ensureSemantics();
    await pumpManual(tester, _url);
    expect(
      find.bySemanticsLabel(
        RegExp('${_copy.categoryName('planning')}.*\n', dotAll: true),
      ),
      findsNothing,
    );
    expect(
      find.bySemanticsLabel('${_copy.categoryName('planning')}, 8 fiches'),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('rubrique puis fiche', (tester) async {
    useSurface(tester, const Size(400, 1600));
    final analytics = await pumpManual(tester, _url);
    await tester.tap(_category('locker'));
    await tester.pumpAndSettle();
    expect(find.byType(ManualEntryListTile), findsNWidgets(3));
    await tester.tap(find.text(_copy.play.spicyTrophies.title));
    await tester.pumpAndSettle();
    expect(find.text(_copy.play.spicyTrophies.steps.first), findsOneWidget);
    expect(analytics.calls, contains('entry:spicy_trophies'));
  });

  testWidgets('rubrique inconnue : état vide, retour au mode d\'emploi', (
    tester,
  ) async {
    await pumpManual(tester, '$_url/category/nope');
    expect(find.text(_copy.notFound), findsOneWidget);
    await tester.tap(find.text(_copy.backToManual));
    await tester.pumpAndSettle();
    expect(find.byType(ManualCategoryGrid), findsOneWidget);
  });

  testWidgets('petit écran et grands caractères : pas de débordement', (
    tester,
  ) async {
    useSurface(tester, const Size(320, 568));
    await pumpManual(tester, _url, textScale: 2);
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -1500));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
