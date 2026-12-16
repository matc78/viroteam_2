import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_locker_providers.dart';
import 'package:viro_team_v2/features/club/utils/locker_usage_tap.dart';
import 'package:viro_team_v2/features/club/utils/locker_view.dart';
import 'package:viro_team_v2/features/club/widgets/locker_usage_opt_in_sheet.dart';
import 'package:viro_team_v2/features/members/providers/my_parent_providers.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/providers/usage_tracking_provider.dart';
import 'package:viro_team_v2/services/usage/usage_opt_in_preference_service.dart';
import 'package:viro_team_v2/services/usage/usage_opt_in_service.dart';

class _FakeUser extends Fake implements User {
  @override
  String get uid => 'u1';
}

class _FakeOptInService extends Fake implements UsageOptInService {
  final List<bool> calls = [];
  bool fail = false;

  @override
  Future<void> setOptIn(bool enabled) async {
    calls.add(enabled);
    if (fail) throw Exception('callable');
  }
}

class _FakePrefs extends Fake implements UsageOptInPreferenceService {
  final Set<String> asked = {};

  @override
  Future<bool> wasAsked(String uid) async => asked.contains(uid);

  @override
  Future<void> markAsked(String uid) async => asked.add(uid);
}

const _joinRaceTrophy = LockerTrophy(
  key: LockerTrophyKey.mostTime,
  rows: [],
  joinRace: true,
);

Future<void> _pumpTap(
  WidgetTester tester, {
  required _FakeOptInService service,
  required _FakePrefs prefs,
  bool under15 = false,
  bool canJoin = true,
  bool optedIn = false,
  void Function()? onRanking,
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
        myHasUnder15TeamProvider('c1').overrideWithValue(under15),
        lockerCanJoinUsageRaceProvider('c1').overrideWithValue(canJoin),
      ],
      child: MaterialApp(
        theme: ViroTheme.light,
        home: Scaffold(
          body: Consumer(
            // En vrai, ces flux sont déjà écoutés par la racine de l'app.
            builder: (context, ref, _) {
              ref.watch(firestoreAuthReadyProvider);
              ref.watch(usageStatsOptInProvider);
              return TextButton(
              onPressed: () => handleUsageTrophyTap(
                context,
                ref,
                clubId: 'c1',
                trophy: _joinRaceTrophy,
                openRanking: onRanking ?? () {},
              ),
              child: const Text('tap'),
              );
            },
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

Future<void> _tap(WidgetTester tester) async {
  await tester.tap(find.text('tap'));
  await tester.pumpAndSettle();
}

void main() {
  final copy = AppCopy.clubLocker;

  testWidgets('feuille : deux boutons, accepter appelle setOptIn(true)', (
    tester,
  ) async {
    final service = _FakeOptInService();
    final prefs = _FakePrefs();
    await _pumpTap(tester, service: service, prefs: prefs);

    await _tap(tester);
    expect(find.text(copy.usageOptInTitle), findsOneWidget);
    expect(find.byType(OutlinedButton), findsNWidgets(2));
    expect(find.text(copy.usageOptInDecline), findsOneWidget);

    await tester.tap(find.text(copy.usageOptInAccept));
    await tester.pumpAndSettle();

    expect(service.calls, [true]);
    expect(prefs.asked, {'u1'});
  });

  testWidgets('refus : ne se rouvre pas au tap suivant', (tester) async {
    final service = _FakeOptInService();
    final prefs = _FakePrefs();
    await _pumpTap(tester, service: service, prefs: prefs);

    await _tap(tester);
    await tester.tap(find.text(copy.usageOptInDecline));
    await tester.pumpAndSettle();
    expect(service.calls, isEmpty);
    expect(prefs.asked, {'u1'});

    await _tap(tester);
    expect(find.text(copy.usageOptInTitle), findsNothing);
    expect(
      find.textContaining(copy.usageJoinInSettings),
      findsOneWidget,
    );
  });

  testWidgets('accepter : erreur sobre si la callable échoue', (tester) async {
    final service = _FakeOptInService()..fail = true;
    final prefs = _FakePrefs();
    await _pumpTap(tester, service: service, prefs: prefs);

    await _tap(tester);
    await tester.tap(find.text(copy.usageOptInAccept));
    await tester.pumpAndSettle();

    expect(find.text(copy.usageOptInError), findsOneWidget);
    expect(prefs.asked, isEmpty);
  });

  testWidgets('U15 : pas de feuille, message réservé', (tester) async {
    final service = _FakeOptInService();
    final prefs = _FakePrefs();
    await _pumpTap(
      tester,
      service: service,
      prefs: prefs,
      under15: true,
      canJoin: false,
    );

    await _tap(tester);
    expect(find.text(copy.usageOptInTitle), findsNothing);
    expect(find.text(copy.usageUnder15), findsOneWidget);
  });

  testWidgets('déjà inscrit sans classement : attend un deuxième', (
    tester,
  ) async {
    final service = _FakeOptInService();
    final prefs = _FakePrefs();
    await _pumpTap(tester, service: service, prefs: prefs, optedIn: true);

    await _tap(tester);
    expect(find.text(copy.usageOptInTitle), findsNothing);
    expect(find.text(copy.usageWaitForSecond), findsOneWidget);
  });

  group('decideUsageTrophyTap', () {
    LockerUsageTapAction decide({
      bool under15 = false,
      bool canJoin = true,
      bool optedIn = false,
      bool asked = false,
      bool hasRows = false,
    }) => decideUsageTrophyTap(
      under15: under15,
      canJoin: canJoin,
      optedIn: optedIn,
      asked: asked,
      hasRows: hasRows,
    );

    test('jamais demandé : la feuille, même avec un classement', () {
      expect(decide(), LockerUsageTapAction.showOptInSheet);
      expect(decide(hasRows: true), LockerUsageTapAction.showOptInSheet);
    });

    test('déjà demandé ou inscrit : classement s\'il existe', () {
      expect(
        decide(asked: true, hasRows: true),
        LockerUsageTapAction.openRanking,
      );
      expect(
        decide(optedIn: true, hasRows: true),
        LockerUsageTapAction.openRanking,
      );
    });

    test('U15 : classement en lecture, sinon message', () {
      expect(
        decide(under15: true, canJoin: false, hasRows: true),
        LockerUsageTapAction.openRanking,
      );
      expect(
        decide(under15: true, canJoin: false),
        LockerUsageTapAction.showUnder15,
      );
    });

    test('sans classement : attente ou explication', () {
      expect(decide(optedIn: true), LockerUsageTapAction.showWaitForSecond);
      expect(decide(asked: true), LockerUsageTapAction.showJoinExplanation);
    });
  });
}
