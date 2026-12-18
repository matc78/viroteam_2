import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_audience_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_detail_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_home_matches_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_locker_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_showcase_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_team_showcase_providers.dart';
import 'package:viro_team_v2/features/club/screens/club_detail_screen.dart';
import 'package:viro_team_v2/features/club/services/club_analytics.dart';
import 'package:viro_team_v2/features/club/utils/club_menu_sections.dart';
import 'package:viro_team_v2/features/club/utils/locker_scopes.dart';
import 'package:viro_team_v2/features/club/utils/locker_view.dart';
import 'package:viro_team_v2/features/club/widgets/club_headliners_section.dart';
import 'package:viro_team_v2/features/club/widgets/club_home_match_card.dart';
import 'package:viro_team_v2/features/club/widgets/club_home_matches_carousel.dart';
import 'package:viro_team_v2/features/club/widgets/club_team_band.dart';
import 'package:viro_team_v2/features/club/widgets/locker_headliner_avatar.dart';
import 'package:viro_team_v2/features/fees/providers/fee_providers.dart';
import 'package:viro_team_v2/features/planning/providers/planning_notice_providers.dart';
import 'package:viro_team_v2/features/planning/widgets/club_planning_notices.dart';
import 'package:viro_team_v2/features/teams/providers/team_providers.dart';
import 'package:viro_team_v2/models/club.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/club_member.dart';
import 'package:viro_team_v2/models/club_team.dart';
import 'package:viro_team_v2/models/planning_notice.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/services/analytics_service.dart';
import 'package:viro_team_v2/widgets/common/section_shimmer.dart';
import 'package:viro_team_v2/widgets/common/viro_count_up.dart';
import 'package:viro_team_v2/widgets/common/viro_entrance.dart';
import 'package:viro_team_v2/widgets/common/viro_scaffold.dart';
import 'package:viro_team_v2/widgets/lists/planning_notice_list_tile.dart';

import '../../helpers/recording_analytics_client.dart';

const _clubId = 'c1';
const _club = Club(id: _clubId, name: 'AS Viro', sport: 'volley', memberCount: 42);
const _member = ClubMember(memberId: 'u1', status: 'active');

const _teams = [
  ClubTeam(id: 't1', clubId: _clubId, name: 'Seniors M', playerIds: ['u1', 'u2']),
  ClubTeam(id: 't2', clubId: _clubId, name: 'U15 F', playerIds: ['u3']),
];

LockerScope _teamScope(ClubTeam team) => LockerScope(
      id: 'played:${team.id}',
      kind: LockerScopeKind.playedTeam,
      teamName: team.name,
      showsCard: true,
      showsLineupTrophies: true,
      teamId: team.id,
    );

const _view = LockerView(
  podium: LockerTrophy(
    key: LockerTrophyKey.presence,
    rows: [LockerRow(id: 'u2', name: 'Léo Martin', value: 96, isMe: false, rank: 1)],
  ),
  card: LockerCardData(
    presencePercent: 92,
    convoked: 10,
    streak: 6,
    bestStreak: 9,
    rank: 4,
    rankedCount: 12,
  ),
);

const _sections = [
  ClubMenuSection(
    title: 'Moi',
    entries: [ClubMenuEntry(action: ClubMenuAction.planning, badgeCount: 2)],
  ),
];

/// Fiche club isolée de Firestore : club, fiche, menu et vestiaire figés.
Widget _host(
  RecordingAnalyticsClient analytics, {
  AsyncValue<List<LockerScope>>? lockerScopes,
  bool lateView = false,
  List<ClubHomeMatch> homeMatches = const [],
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
      GoRoute(
        path: '/club/:clubId/locker',
        builder: (_, state) => SizedBox(
          key: Key('locker:${state.uri.queryParameters['scope']}'),
        ),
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
      clubTeamsProvider.overrideWith((ref, _) => Stream.value(_teams)),
      activeSeasonProvider.overrideWith((ref, _) => Stream.value(null)),
      clubMenuSectionsProvider.overrideWith((ref, _) => _sections),
      clubHomeMatchesProvider.overrideWith(
        (ref, _) => AsyncValue.data(homeMatches),
      ),
      lockerScopesProvider.overrideWith(
        (ref, _) =>
            lockerScopes ??
            AsyncValue.data([for (final team in _teams) _teamScope(team)]),
      ),
      teamLockerStatsProvider.overrideWith((ref, _) => Stream.value(null)),
      teamUpcomingEventsProvider.overrideWith(
        (ref, _) => Stream.value(const <ClubEvent>[]),
      ),
      lockerViewForScopeProvider.overrideWith(
        (ref, _) => lateView ? ref.watch(_lateViewProvider) : const AsyncValue.data(_view),
      ),
    ],
    child: MaterialApp.router(theme: ViroTheme.light, routerConfig: router),
  );
}

Future<void> _open(WidgetTester tester, Widget host) async {
  tester.view.physicalSize = const Size(375, 812);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(host);
  await tester.pump();
  await tester.pumpAndSettle();
}

/// Bas du widget [finder] dans l'écran (doit rester sous 812 sans défiler).
double _bottom(WidgetTester tester, Finder finder) =>
    tester.getBottomLeft(finder.first).dy;

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));
  _lateDataTests();
  _carouselToneTests();

  testWidgets('le nom du club n’apparaît qu’une fois à l’ouverture', (
    tester,
  ) async {
    await _open(tester, _host(RecordingAnalyticsClient()));
    expect(find.text('AS Viro').hitTestable(), findsOneWidget);
    expect(find.bySemanticsLabel(AppCopy.club.menuOpenLabel), findsOneWidget);
    expect(find.text('Prochain événement'), findsNothing);
  });

  testWidgets('au défilement, la barre se replie : nom et fond opaque', (
    tester,
  ) async {
    await _open(
      tester,
      _host(RecordingAnalyticsClient(), homeMatches: _homeMatches),
    );
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
    await tester.pumpAndSettle();
    final bar = tester.widget<ViroAppBar>(find.byType(ViroAppBar));
    expect(bar.collapsed, isTrue);
    expect(
      find.descendant(
        of: find.byType(ViroAppBar),
        matching: find.text('AS Viro'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('bande, têtes d’affiche et carrousel visibles sans défiler', (
    tester,
  ) async {
    await _open(
      tester,
      _host(RecordingAnalyticsClient(), homeMatches: _homeMatches),
    );
    expect(find.byType(ClubTeamBand), findsOneWidget);
    expect(find.byType(ClubHeadlinersSection), findsOneWidget);
    expect(find.byType(ClubHomeMatchesCarousel), findsOneWidget);
    expect(_bottom(tester, find.byType(ClubHeadlinersSection)), lessThan(812));
    // Le haut des cartes du carrousel tient dans l'écran.
    expect(
      tester.getTopLeft(find.text(AppCopy.clubLocker.homeMatchesTitle)).dy,
      lessThan(812 - 120),
    );
  });

  testWidgets('« Tout voir » ouvre le vestiaire sur l’équipe de la bande', (
    tester,
  ) async {
    await _open(tester, _host(RecordingAnalyticsClient()));
    await tester.drag(find.byType(PageView).first, const Offset(-400, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppCopy.clubLocker.seeAll));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('locker:played:t2')), findsOneWidget);
  });

  testWidgets('rafraîchir ne rejoue pas les entrées', (tester) async {
    await _open(tester, _host(RecordingAnalyticsClient()));
    final entrances = tester.widgetList<ViroEntrance>(find.byType(ViroEntrance));
    expect(entrances, isNotEmpty);
    expect(entrances.every((entrance) => !entrance.play), isTrue);
  });

  testWidgets('membre sans équipe : pas de bande, ligne d’attente', (
    tester,
  ) async {
    await _open(
      tester,
      _host(RecordingAnalyticsClient(), lockerScopes: const AsyncValue.data([])),
    );
    expect(find.byType(ClubTeamBand), findsNothing);
    expect(find.text(AppCopy.clubLocker.emptyTitle), findsOneWidget);
  });

  testWidgets('vestiaire en chargement : squelette, pas de faux état vide', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(RecordingAnalyticsClient(), lockerScopes: const AsyncValue.loading()),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text(AppCopy.clubLocker.emptyTitle), findsNothing);
    expect(find.byType(SectionShimmer), findsWidgets);
  });

  testWidgets('stats absentes : la bande garde les joueurs seuls', (
    tester,
  ) async {
    await _open(tester, _host(RecordingAnalyticsClient()));
    final band = find.byType(ClubTeamBandPage).first;
    expect(
      find.descendant(of: band, matching: find.byType(ViroCountUp)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: band, matching: find.text(AppCopy.clubLocker.bandPlayers)),
      findsOneWidget,
    );
  });

  testWidgets('ta saison : présence et série depuis la carte perso', (
    tester,
  ) async {
    await _open(tester, _host(RecordingAnalyticsClient()));
    await tester.scrollUntilVisible(
      find.text(AppCopy.clubLocker.seasonTitle),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text(AppCopy.clubLocker.seasonPresenceTitle(92)), findsOneWidget);
  });

  testWidgets('le menu signale son ouverture puis l’entrée choisie (zone '
      'menu) et ouvre le planning', (tester) async {
    final analytics = RecordingAnalyticsClient();
    await _open(tester, _host(analytics));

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

final _homeMatches = [
  ClubHomeMatch(
    event: ClubEvent(
      id: 'm1',
      clubId: _clubId,
      type: EventTypes.match,
      title: 'Match',
      date: DateTime(2026, 12, 19),
      startTime: '15:00',
      teamIds: const ['t1'],
    ),
    team: _teams.first,
  ),
];

/// Vue du vestiaire qui arrive après l'ouverture de la fiche.
class _LateView extends Notifier<AsyncValue<LockerView>> {
  @override
  AsyncValue<LockerView> build() => const AsyncValue.loading();

  void load() => state = const AsyncValue.data(_view);
}

final _lateViewProvider =
    NotifierProvider<_LateView, AsyncValue<LockerView>>(_LateView.new);

void _lateDataTests() {
  testWidgets('têtes d’affiche arrivées après l’ouverture : elles rebondissent', (
    tester,
  ) async {
    // Le squelette anime en boucle : pas de pumpAndSettle avant les données.
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_host(RecordingAnalyticsClient(), lateView: true));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(LockerHeadlinerAvatar), findsNothing);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ClubDetailScreen)),
    );
    container.read(_lateViewProvider.notifier).load();
    await tester.pump();
    final avatars = tester.widgetList<LockerHeadlinerAvatar>(
      find.byType(LockerHeadlinerAvatar),
    );
    expect(avatars, isNotEmpty);
    expect(avatars.every((avatar) => avatar.play), isTrue);
    await tester.pumpAndSettle();
  });
}

void _carouselToneTests() {
  testWidgets('carte de match aux couleurs du club, pas de la catégorie', (
    tester,
  ) async {
    await _open(
      tester,
      _host(RecordingAnalyticsClient(), homeMatches: _homeMatches),
    );
    final card = tester.widget<ClubHomeMatchCard>(find.byType(ClubHomeMatchCard));
    expect(card.toneColor, Colors.blue);
  });
}
