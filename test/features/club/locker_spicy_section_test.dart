import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/features/teams/widgets/team_locker_spicy_section.dart';
import 'package:viro_team_v2/models/club_team.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/services/locker/locker_stats_service.dart';

class _FakeLockerStatsService implements LockerStatsService {
  _FakeLockerStatsService({this.fail = false});

  final bool fail;

  @override
  Future<void> setSpicyTrophies({
    required String clubId,
    required String teamId,
    required bool enabled,
  }) async {
    if (fail) throw Exception('échec');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ClubTeam _team(bool spicy) => ClubTeam(
  id: 't1',
  clubId: 'c1',
  name: 'Équipe',
  lockerSpicyTrophies: spicy,
);

Widget _host(ClubTeam team, LockerStatsService service) => ProviderScope(
  overrides: [lockerStatsServiceProvider.overrideWithValue(service)],
  child: MaterialApp(
    theme: ViroTheme.light,
    home: Scaffold(body: TeamLockerSpicySection(team: team)),
  ),
);

bool _switchValue(WidgetTester tester) =>
    tester.widget<Switch>(find.byType(Switch)).value;

void main() {
  testWidgets('la valeur du flux reprend la main une fois rattrapée', (
    tester,
  ) async {
    await tester.pumpWidget(_host(_team(false), _FakeLockerStatsService()));
    await tester.tap(find.byType(Switch));
    await tester.pump();
    expect(_switchValue(tester), isTrue);

    await tester.pumpWidget(_host(_team(true), _FakeLockerStatsService()));
    await tester.pumpWidget(_host(_team(false), _FakeLockerStatsService()));
    expect(_switchValue(tester), isFalse);
  });

  testWidgets('un échec revient à la valeur de l’équipe', (tester) async {
    await tester.pumpWidget(
      _host(_team(false), _FakeLockerStatsService(fail: true)),
    );
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(_switchValue(tester), isFalse);
    expect(find.byType(SnackBar), findsOneWidget);
  });
}
