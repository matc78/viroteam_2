import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/rendering.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/standings/providers/standings_providers.dart';
import 'package:viro_team_v2/features/teams/widgets/team_federation_section.dart';
import 'package:viro_team_v2/models/club_team.dart';
import 'package:viro_team_v2/models/team_federation.dart';
import 'package:viro_team_v2/services/federation/federation_provider.dart';
import 'package:viro_team_v2/widgets/common/viro_pressable.dart';
import 'package:viro_team_v2/widgets/common/viro_status_badge.dart';

const _badgeText = 'Nouvelle phase ?';
const _hintText =
    'Plus de match dans cette poule. Colle le lien de ta nouvelle poule.';

final _venuesNotProvidedFfr = AppCopy.standings.venuesNotProvided(
  FederationProvider.ffr,
);

const _team = ClubTeam(
  id: 't1',
  clubId: 'c1',
  name: 'Seniors',
  federation: TeamFederationLink(
    provider: 'ffhb',
    teamKey: 'mon-equipe',
    teamName: 'MON EQUIPE',
    url: 'https://www.ffhandball.fr/competitions/x/poule-1',
    pool: '190525',
    poolLabel: 'Régionale 2 · Poule 1',
  ),
);

const _ffrTeam = ClubTeam(
  id: 't2',
  clubId: 'c1',
  name: 'Seniors Rugby',
  federation: TeamFederationLink(
    provider: 'ffr',
    teamKey: 'mon-equipe',
    teamName: 'MON EQUIPE',
    url: 'https://monclubhouse.ffr.fr/nationales/federale-1/qualification-50112/72959',
    pool: '72959',
    poolLabel: 'Fédérale 1 · Poule 1',
  ),
);

const _ffvbTeam = ClubTeam(
  id: 't3',
  clubId: 'c1',
  name: 'Seniors Volley',
  federation: TeamFederationLink(
    provider: 'ffvb',
    teamKey: 'mon-equipe',
    teamName: 'MON EQUIPE',
    url: 'https://www.ffvbbeach.org/ffvbapp/resu/vbspo_calendrier.php',
    pool: 'poule-a',
    poolLabel: 'Nationale 3 · Poule A',
  ),
);

PoolMatch _match(DateTime? date) => PoolMatch(
  code: 'M${date?.millisecondsSinceEpoch}',
  round: 1,
  date: date,
  homeKey: 'mon-equipe',
  homeName: 'MON EQUIPE',
  awayKey: 'autre',
  awayName: 'AUTRE',
);

Future<void> _pump(
  WidgetTester tester,
  List<PoolMatch> matches, {
  ClubTeam team = _team,
  FederationProvider provider = FederationProvider.ffhb,
}) {
  return tester.pumpWidget(
    ProviderScope(
      overrides: [
        poolMatchesProvider.overrideWith((ref, team) => Stream.value(matches)),
      ],
      child: MaterialApp(
        theme: ViroTheme.light,
        home: Scaffold(
          body: TeamFederationSection(
            team: team,
            accent: Colors.deepOrange,
            provider: provider,
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('poule terminée : badge info cliquable qui ouvre la sheet vide', (
    tester,
  ) async {
    await _pump(tester, [_match(DateTime(2020, 1, 1))]);
    await tester.pump();

    expect(find.text(_badgeText), findsOneWidget);
    expect(find.text(_hintText), findsOneWidget);
    final badge = tester.widget<ViroStatusBadge>(find.byType(ViroStatusBadge));
    expect(badge.tone, ViroStatusTone.info);

    await tester.tap(find.text(_badgeText));
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(find.byType(TextField).first);
    expect(field.controller?.text, isEmpty);
  });

  testWidgets('le résumé affiche l’intitulé de la poule, pas son identifiant', (
    tester,
  ) async {
    await _pump(tester, const []);
    await tester.pump();
    expect(find.text('FFHandball · Régionale 2 · Poule 1'), findsOneWidget);
    expect(find.textContaining('190525'), findsNothing);
  });

  testWidgets('match à venir : pas de rappel', (tester) async {
    await _pump(tester, [
      _match(DateTime(2020, 1, 1)),
      _match(DateTime.now().add(const Duration(days: 7))),
    ]);
    await tester.pump();
    expect(find.text(_badgeText), findsNothing);
    expect(find.byType(ViroStatusBadge), findsNothing);
  });

  testWidgets('aucun match de l’équipe : pas de rappel', (tester) async {
    await _pump(tester, const []);
    await tester.pump();
    expect(find.text(_badgeText), findsNothing);
  });

  testWidgets('écran 360 px : badge et explication ne sont pas tronqués', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pump(tester, [_match(DateTime(2020, 1, 1))]);
    await tester.pump();

    for (final text in [_badgeText, _hintText]) {
      final paragraph = tester.renderObject<RenderParagraph>(find.text(text));
      expect(paragraph.didExceedMaxLines, isFalse, reason: text);
    }
    final target = tester.getSize(find.byType(ViroPressable).last);
    expect(target.height, greaterThanOrEqualTo(ViroSpacing.minTouchTarget));
  });

  testWidgets('équipe liée FFR : affiche le rappel lieux non importés', (
    tester,
  ) async {
    await _pump(
      tester,
      const [],
      team: _ffrTeam,
      provider: FederationProvider.ffr,
    );
    await tester.pump();
    expect(find.text(_venuesNotProvidedFfr), findsOneWidget);
  });

  testWidgets('équipe liée FFVB : pas de rappel lieux non importés', (
    tester,
  ) async {
    await _pump(
      tester,
      const [],
      team: _ffvbTeam,
      provider: FederationProvider.ffvb,
    );
    await tester.pump();
    expect(find.text(_venuesNotProvidedFfr), findsNothing);
  });
}
