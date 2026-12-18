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
import 'package:viro_team_v2/features/club/widgets/locker_usage_tap_handler.dart';
import 'package:viro_team_v2/features/members/providers/my_parent_providers.dart';
import 'package:viro_team_v2/features/settings/providers/analytics_consent_provider.dart';
import 'package:viro_team_v2/features/settings/widgets/analytics_consent_sheet.dart';
import 'package:viro_team_v2/providers/usage_tracking_provider.dart';
import 'package:viro_team_v2/services/analytics_consent_service.dart';

class _FakeUser extends Fake implements User {
  @override
  String get uid => 'u1';
}

/// Consentement figé, sans PostHog ni préférences.
class _FixedConsent extends AnalyticsConsentNotifier {
  _FixedConsent(this._initial);

  final AnalyticsConsent _initial;

  @override
  AnalyticsConsent build() => _initial;
}

const _joinRaceTrophy = LockerTrophy(
  key: LockerTrophyKey.mostTime,
  rows: [],
  joinRace: true,
);

Future<void> _pumpTap(
  WidgetTester tester, {
  AnalyticsConsent consent = AnalyticsConsent.unknown,
  bool under15 = false,
  bool canJoin = true,
  bool optedIn = false,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        analyticsConsentProvider.overrideWith(() => _FixedConsent(consent)),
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
                  openRanking: () {},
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

  testWidgets('mesure d’audience jamais répondue : son écran, pas de feuille '
      'propre à la course', (tester) async {
    await _pumpTap(tester);
    await _tap(tester);
    expect(find.byType(AnalyticsConsentSheet), findsOneWidget);
    // Fermer sans choisir : libère le verrou anti double tap.
    Navigator.of(tester.element(find.byType(AnalyticsConsentSheet))).pop();
    await tester.pumpAndSettle();
  });

  testWidgets('mesure refusée : explication et réglage', (tester) async {
    await _pumpTap(tester, consent: AnalyticsConsent.denied);
    await _tap(tester);
    expect(find.byType(AnalyticsConsentSheet), findsNothing);
    expect(find.textContaining(copy.usageJoinInSettings), findsOneWidget);
  });

  testWidgets('U15 : pas d’écran, message réservé', (tester) async {
    await _pumpTap(tester, under15: true, canJoin: false);
    await _tap(tester);
    expect(find.byType(AnalyticsConsentSheet), findsNothing);
    expect(find.text(copy.usageUnder15), findsOneWidget);
  });

  testWidgets('déjà inscrit sans classement : attend un deuxième', (
    tester,
  ) async {
    await _pumpTap(
      tester,
      consent: AnalyticsConsent.granted,
      optedIn: true,
    );
    await _tap(tester);
    expect(find.text(copy.usageWaitForSecond), findsOneWidget);
  });

  group('decideUsageTrophyTap', () {
    LockerUsageTapAction decide({
      bool under15 = false,
      bool canJoin = true,
      bool optedIn = false,
      bool consentUnknown = true,
      bool hasRows = false,
    }) => decideUsageTrophyTap(
      under15: under15,
      canJoin: canJoin,
      optedIn: optedIn,
      consentUnknown: consentUnknown,
      hasRows: hasRows,
    );

    test('mesure jamais répondue : son écran, même avec un classement', () {
      expect(decide(), LockerUsageTapAction.askAnalyticsConsent);
      expect(decide(hasRows: true), LockerUsageTapAction.askAnalyticsConsent);
    });

    test('mesure répondue ou inscrit : classement s\'il existe', () {
      expect(
        decide(consentUnknown: false, hasRows: true),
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
      expect(
        decide(consentUnknown: false),
        LockerUsageTapAction.showJoinExplanation,
      );
    });
  });
}
