import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_audience_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_detail_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_home_matches_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_locker_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_showcase_providers.dart';
import 'package:viro_team_v2/features/club/screens/club_detail_screen.dart';
import 'package:viro_team_v2/features/club/services/club_analytics.dart';
import 'package:viro_team_v2/features/club/utils/club_menu_sections.dart';
import 'package:viro_team_v2/features/club/utils/locker_scopes.dart';
import 'package:viro_team_v2/features/club/widgets/club_showcase_header.dart';
import 'package:viro_team_v2/features/fees/providers/fee_providers.dart';
import 'package:viro_team_v2/features/planning/providers/planning_notice_providers.dart';
import 'package:viro_team_v2/features/planning/widgets/club_planning_notices.dart';
import 'package:viro_team_v2/features/teams/providers/team_providers.dart';
import 'package:viro_team_v2/models/club.dart';
import 'package:viro_team_v2/models/club_member.dart';
import 'package:viro_team_v2/models/planning_notice.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/services/analytics_service.dart';
import 'package:viro_team_v2/widgets/common/section_shimmer.dart';
import 'package:viro_team_v2/widgets/common/viro_role_badge.dart';
import 'package:viro_team_v2/widgets/lists/planning_notice_list_tile.dart';

import '../../helpers/recording_analytics_client.dart';

const _clubId = 'c1';
const _club = Club(id: _clubId, name: 'AS Viro', sport: 'volley', memberCount: 42);
const _member = ClubMember(memberId: 'u1', status: 'active');

const _sections = [
  ClubMenuSection(
    title: 'Moi',
    entries: [ClubMenuEntry(action: ClubMenuAction.planning, badgeCount: 2)],
  ),
];

/// Fiche club isolée de Firestore : club, fiche, menu et vestiaire figés.
Widget _host(
  RecordingAnalyticsClient analytics, {
  AsyncValue<List<LockerScope>> lockerScopes = const AsyncValue.data([]),
}) {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const ClubDetailScreen(clubId: _clubId),
      ),
      GoRoute(
        path: '/club/:clubId/planning',
        builder: (_, _) => const SizedBox(key: Key('planning')),
      ),
    ],
  );
  return ProviderScope(
    overrides: [
      authUidProvider.overrideWithValue('u1'),
      viroUserProvider.overrideWith((ref) => Stream.value(null)),
      analyticsServiceProvider.overrideWithValue(
        AnalyticsService(client: analytics),
      ),
      clubProvider.overrideWith((ref, _) => Stream.value(_club)),
      clubMemberProvider.overrideWith((ref, _) => Stream.value(_member)),
      clubMemberAccentProvider.overrideWith((ref, _) => Colors.blue),
      clubFamilyTargetsProvider.overrideWith((ref, _) async => const []),
      clubAudienceResolvingProvider.overrideWith((ref, _) => false),
      clubTeamsProvider.overrideWith((ref, _) => Stream.value(const [])),
      activeSeasonProvider.overrideWith((ref, _) => Stream.value(null)),
      clubShowcasePillsProvider.overrideWith(
        (ref, _) => const [ClubShowcaseRolePill(role: ViroRole.member)],
      ),
      clubMenuSectionsProvider.overrideWith((ref, _) => _sections),
      clubHomeMatchesProvider.overrideWith(
        (ref, _) => const AsyncValue.data([]),
      ),
      lockerScopesProvider.overrideWith((ref, _) => lockerScopes),
    ],
    child: MaterialApp.router(theme: ViroTheme.light, routerConfig: router),
  );
}

void main() {
  testWidgets('affiche l’en-tête, le vestiaire et le menu, plus l’ancienne '
      'fiche', (tester) async {
    await tester.pumpWidget(_host(RecordingAnalyticsClient()));
    await tester.pump();
    await tester.pump();

    expect(find.text('AS Viro'), findsWidgets);
    expect(find.byType(ClubShowcaseHeader), findsOneWidget);
    expect(find.text(AppCopy.clubLocker.sectionTitle), findsOneWidget);
    expect(find.bySemanticsLabel(AppCopy.club.menuOpenLabel), findsOneWidget);
    // Plus de prochain événement, de « À faire » ni de liste de gestion.
    expect(find.text('Prochain événement'), findsNothing);
    expect(find.text('À faire'), findsNothing);
    expect(find.text(AppCopy.club.clubManagementSection), findsNothing);
    expect(find.text(AppCopy.club.actionAppearance), findsNothing);
  });

  testWidgets('vestiaire en chargement : squelette, pas de faux état vide',
      (tester) async {
    await tester.pumpWidget(
      _host(
        RecordingAnalyticsClient(),
        lockerScopes: const AsyncValue.loading(),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text(AppCopy.clubLocker.emptyTitle), findsNothing);
    expect(find.byType(SectionShimmer), findsWidgets);
  });

  testWidgets('vestiaire chargé sans puce : état vide', (tester) async {
    await tester.pumpWidget(_host(RecordingAnalyticsClient()));
    await tester.pump();
    await tester.pump();
    expect(find.text(AppCopy.clubLocker.emptyTitle), findsOneWidget);
  });

  testWidgets('le menu signale son ouverture puis l’entrée choisie (zone '
      'menu) et ouvre le planning', (tester) async {
    final analytics = RecordingAnalyticsClient();
    await tester.pumpWidget(_host(analytics));
    await tester.pump();
    await tester.pump();

    await tester.tap(find.bySemanticsLabel(AppCopy.club.menuOpenLabel));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppCopy.club.actionPlanning));
    await tester.pumpAndSettle();

    final events = analytics.captures.map((c) => c.eventName).toList();
    expect(events, [
      ClubAnalytics.menuOpenedEvent,
      ClubAnalytics.actionTappedEvent,
    ]);
    final tapped = analytics.captures.last.properties!;
    expect(tapped['action'], ClubAnalytics.actionPlanning);
    expect(tapped['zone'], ClubAnalytics.zoneMenu);
    expect(tapped['role'], 'member');
    expect(find.byKey(const Key('planning')), findsOneWidget);
  });

  testWidgets('le planning du club affiche un avis fédération en attente',
      (tester) async {
    const notice = PlanningNotice(
      id: 'n1',
      kind: PlanningNoticeKinds.applied,
      eventId: 'e1',
      teamId: 't1',
      summary: 'Match avancé à 18h',
      recipientMemberIds: ['u1'],
      ackedBy: {},
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          clubMemberProvider.overrideWith((ref, _) => Stream.value(_member)),
          pendingPlanningNoticesProvider.overrideWith(
            (ref, _) => Stream.value(const [notice]),
          ),
        ],
        child: MaterialApp(
          theme: ViroTheme.light,
          home: const Scaffold(
            body: Column(children: [ClubPlanningNotices(clubId: _clubId)]),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.byType(PlanningNoticeListTile), findsOneWidget);
    expect(find.text('Match avancé à 18h'), findsOneWidget);
  });
}
