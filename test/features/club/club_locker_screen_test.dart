import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_audience_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_detail_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_locker_providers.dart';
import 'package:viro_team_v2/features/club/screens/club_locker_screen.dart';
import 'package:viro_team_v2/features/club/utils/locker_scopes.dart';
import 'package:viro_team_v2/features/club/utils/locker_trophy_display.dart';
import 'package:viro_team_v2/features/club/utils/locker_view.dart';
import 'package:viro_team_v2/features/club/widgets/locker_ranking_sheet.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/services/analytics_service.dart';

import '../../helpers/recording_analytics_client.dart';

const _clubId = 'c1';

const _scopes = [
  LockerScope(
    id: 'played:t1',
    kind: LockerScopeKind.playedTeam,
    teamName: 'Seniors M',
    showsCard: true,
    showsLineupTrophies: true,
    teamId: 't1',
  ),
  LockerScope(
    id: 'played:t2',
    kind: LockerScopeKind.playedTeam,
    teamName: 'U15 F',
    showsCard: true,
    showsLineupTrophies: true,
    teamId: 't2',
  ),
];

const _view = LockerView(
  trophies: [
    LockerTrophy(
      key: LockerTrophyKey.streak,
      rows: [LockerRow(id: 'u2', name: 'Léo', value: 7, isMe: false, rank: 1)],
    ),
  ],
);

Widget _host({String? scopeId}) {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => ClubLockerScreen(
          clubId: _clubId,
          initialScopeId: scopeId,
        ),
      ),
    ],
  );
  return ProviderScope(
    overrides: [
      authUidProvider.overrideWithValue('u1'),
      analyticsServiceProvider.overrideWithValue(
        AnalyticsService(client: RecordingAnalyticsClient()),
      ),
      clubMemberAccentProvider.overrideWith((ref, _) => Colors.blue),
      clubFamilyTargetsProvider.overrideWith((ref, _) async => const []),
      lockerScopesProvider.overrideWith((ref, _) => const AsyncValue.data(_scopes)),
      lockerViewForScopeProvider.overrideWith(
        (ref, _) => const AsyncValue.data(_view),
      ),
    ],
    child: MaterialApp.router(theme: ViroTheme.light, routerConfig: router),
  );
}

void main() {
  _coldStartTests();

  testWidgets('périmètre présélectionné par la route', (tester) async {
    await tester.pumpWidget(_host(scopeId: 'played:t2'));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ClubLockerScreen)),
    );
    expect(container.read(activeLockerScopeProvider(_clubId))?.id, 'played:t2');
    expect(find.text(AppCopy.clubLocker.sectionTitle), findsOneWidget);
  });

  testWidgets('tap sur un trophée : classement complet', (tester) async {
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();
    await tester.tap(find.text(LockerTrophyDisplay.title(LockerTrophyKey.streak)));
    await tester.pumpAndSettle();
    expect(find.byType(LockerRankingSheet), findsOneWidget);
  });
}

/// Périmètres qui arrivent après l'ouverture (lien ouvert à froid).
class _LateScopes extends Notifier<AsyncValue<List<LockerScope>>> {
  @override
  AsyncValue<List<LockerScope>> build() => const AsyncValue.loading();

  void load() => state = const AsyncValue.data(_scopes);
}

final _lateScopesProvider =
    NotifierProvider<_LateScopes, AsyncValue<List<LockerScope>>>(_LateScopes.new);

void _coldStartTests() {
  testWidgets('lien à froid : la puce demandée survit au chargement', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authUidProvider.overrideWithValue('u1'),
          analyticsServiceProvider.overrideWithValue(
            AnalyticsService(client: RecordingAnalyticsClient()),
          ),
          clubMemberAccentProvider.overrideWith((ref, _) => Colors.blue),
          clubFamilyTargetsProvider.overrideWith((ref, _) async => const []),
          lockerScopesProvider.overrideWith(
            (ref, _) => ref.watch(_lateScopesProvider),
          ),
          lockerViewForScopeProvider.overrideWith(
            (ref, _) => const AsyncValue.data(_view),
          ),
        ],
        child: MaterialApp.router(
          theme: ViroTheme.light,
          routerConfig: GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => const ClubLockerScreen(
                  clubId: _clubId,
                  initialScopeId: 'played:t2',
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ClubLockerScreen)),
    );
    container.read(_lateScopesProvider.notifier).load();
    await tester.pumpAndSettle();
    expect(container.read(activeLockerScopeProvider(_clubId))?.id, 'played:t2');
  });
}
