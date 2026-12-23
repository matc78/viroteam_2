import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/config/routes/route_group_manual.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/chat/providers/chat_messaging_live_provider.dart';
import 'package:viro_team_v2/features/club/providers/club_access_providers.dart';
import 'package:viro_team_v2/features/clubs/providers/user_clubs_provider.dart';
import 'package:viro_team_v2/features/manual/services/manual_analytics.dart';
import 'package:viro_team_v2/models/app_release.dart';
import 'package:viro_team_v2/models/club.dart';
import 'package:viro_team_v2/models/club_access.dart';
import 'package:viro_team_v2/models/club_permission.dart';
import 'package:viro_team_v2/providers/app_releases_provider.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/services/analytics_service.dart';
import 'package:viro_team_v2/services/release_seen_preference_service.dart';

/// Coach d'équipe sans droit club.
const manualCoach = ClubAccess(
  permissions: {},
  coachTeamIds: ['t1'],
  teamIds: ['t1'],
);

/// Admin qui n'entraîne aucune équipe.
const manualAdmin = ClubAccess(
  permissions: {ClubPermission.admin},
  coachTeamIds: [],
  teamIds: [],
);

/// Analytics qui notent les appels au lieu de les envoyer.
class RecordingManualAnalytics extends ManualAnalytics {
  RecordingManualAnalytics() : super(analytics: AnalyticsService(apiKey: ''));

  final calls = <String>[];

  @override
  void opened() => calls.add('opened');

  @override
  void entryOpened(String featureId) => calls.add('entry:$featureId');

  @override
  void goTapped(String featureId) => calls.add('go:$featureId');

  @override
  void searchEmpty() => calls.add('searchEmpty');
}

/// Joueur : ni droit club ni équipe entraînée.
const manualPlayer = ClubAccess(
  permissions: {},
  coachTeamIds: [],
  teamIds: ['t1'],
);

/// Clubs du compte, `id → droits` ; le nom d'un club est `Club <id>`.
List<Override> manualClubOverrides(
  Map<String, ClubAccess> clubs, {
  String sport = 'Volley-ball',
  Map<String, String> sports = const {},
}) => [
  firestoreAuthReadyProvider.overrideWith((ref) => Stream.value(null)),
  viroUserProvider.overrideWith((ref) => Stream.value(null)),
  userClubsProvider.overrideWith(
    (ref) async => [
      for (final id in clubs.keys)
        UserClubEntry(
          club: Club(id: id, name: 'Club $id', sport: sports[id] ?? sport),
          isLicensed: true,
        ),
    ],
  ),
  for (final entry in clubs.entries) ...[
    clubAccessProvider(entry.key).overrideWithValue(entry.value),
    clubAccessLoadingProvider(entry.key).overrideWithValue(false),
  ],
];

/// Affiche [location] avec les vraies routes du mode d'emploi ; toute autre
/// route affiche son adresse. [seenRelease] : dernière version dont les
/// nouveautés ont été vues.
Future<RecordingManualAnalytics> pumpManual(
  WidgetTester tester,
  String location, {
  Map<String, ClubAccess> clubs = const {'c1': manualAdmin},
  bool chatLive = true,
  String sport = 'Volley-ball',
  bool disableAnimations = false,
  double textScale = 1,
  List<AppRelease> releases = const [],
  String? seenRelease,
}) async {
  final seenReleases = ReleaseSeenPreferenceService(
    preferences: await _emptyPreferences(),
  );
  if (seenRelease != null) await seenReleases.write(seenRelease);
  final analytics = RecordingManualAnalytics();
  final router = GoRouter(
    initialLocation: location,
    routes: manualRoutes(),
    errorBuilder: (_, state) => Scaffold(body: Text('route:${state.uri}')),
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...manualClubOverrides(clubs, sport: sport),
        chatMessagingLiveProvider.overrideWithValue(chatLive),
        manualAnalyticsProvider.overrideWithValue(analytics),
        appReleasesProvider.overrideWith((ref) => releases),
        releaseSeenPreferenceServiceProvider.overrideWithValue(seenReleases),
      ],
      child: MaterialApp.router(
        theme: ViroTheme.light,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: disableAnimations,
            textScaler: TextScaler.linear(textScale),
          ),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return analytics;
}

Future<SharedPreferences> _emptyPreferences() {
  SharedPreferences.setMockInitialValues({});
  return SharedPreferences.getInstance();
}

/// Fenêtre de test à la taille [size] (pixels logiques).
void useSurface(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Adresse d'une fiche.
String manualEntryUrl(String id) => AppRoutes.manualEntryPath(id);
