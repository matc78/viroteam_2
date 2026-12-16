import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/members/providers/my_parent_providers.dart';
import 'package:viro_team_v2/features/settings/widgets/usage_stats_settings_section.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/providers/session_provider.dart';
import 'package:viro_team_v2/providers/usage_tracking_provider.dart';
import 'package:viro_team_v2/services/usage/usage_opt_in_preference_service.dart';
import 'package:viro_team_v2/services/usage/usage_opt_in_service.dart';

class _FakeUser extends Fake implements User {
  @override
  String get uid => 'u1';
}

class _FakeSession extends SessionNotifier {
  @override
  SessionState build() => const SessionState(activeClubId: 'c1');
}

class _FakeOptInService extends Fake implements UsageOptInService {
  final List<bool> calls = [];
  Completer<void>? gate;
  bool fail = false;

  @override
  Future<void> setOptIn(bool enabled) async {
    calls.add(enabled);
    await gate?.future;
    if (fail) throw Exception('callable');
  }
}

class _FakePrefs extends Fake implements UsageOptInPreferenceService {
  final Set<String> asked = {};

  @override
  Future<void> markAsked(String uid) async => asked.add(uid);
}

Future<void> _pump(
  WidgetTester tester,
  _FakeOptInService service,
  _FakePrefs prefs, {
  bool? under15 = false,
  bool optedIn = false,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        usageOptInServiceProvider.overrideWithValue(service),
        usageOptInPreferenceServiceProvider.overrideWithValue(prefs),
        firestoreAuthReadyProvider.overrideWith(
          (ref) => Stream.value(_FakeUser()),
        ),
        usageStatsOptInProvider.overrideWith((ref) => Stream.value(optedIn)),
        sessionProvider.overrideWith(_FakeSession.new),
        myHasUnder15TeamProvider('c1').overrideWithValue(under15),
      ],
      child: MaterialApp(
        theme: ViroTheme.light,
        home: const Scaffold(body: UsageStatsSettingsSection()),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

void main() {
  final copy = AppCopy.clubLocker;

  testWidgets('U15 : interrupteur désactivé avec explication', (tester) async {
    await _pump(tester, _FakeOptInService(), _FakePrefs(), under15: true);

    expect(find.text(copy.usageUnder15), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);
  });

  testWidgets('U15 en chargement : activation bloquée', (tester) async {
    await _pump(tester, _FakeOptInService(), _FakePrefs(), under15: null);

    expect(find.text(copy.usageUnder15), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);
  });

  testWidgets('U15 ayant opté : interrupteur allumé, retrait possible', (
    tester,
  ) async {
    final service = _FakeOptInService();
    await _pump(tester, service, _FakePrefs(), under15: true, optedIn: true);

    expect(find.text(copy.usageUnder15), findsOneWidget);
    final toggle = tester.widget<Switch>(find.byType(Switch));
    expect(toggle.value, isTrue);
    expect(toggle.onChanged, isNotNull);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(service.calls, [false]);
  });

  testWidgets('optimiste, un seul appel pendant l\'attente', (tester) async {
    final service = _FakeOptInService()..gate = Completer<void>();
    final prefs = _FakePrefs();
    await _pump(tester, service, prefs);

    await tester.tap(find.byType(Switch));
    await tester.pump();
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);

    await tester.tap(find.byType(Switch));
    await tester.pump();
    expect(service.calls, [true]);

    service.gate!.complete();
    await tester.pumpAndSettle();
    expect(prefs.asked, {'u1'});
  });

  testWidgets('échec : retour arrière et erreur sobre', (tester) async {
    final service = _FakeOptInService()..fail = true;
    final prefs = _FakePrefs();
    await _pump(tester, service, prefs);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    expect(find.text(copy.usageOptInError), findsOneWidget);
  });
}
