import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/utils/coach_permissions.dart';
import 'package:viro_team_v2/features/manual/widgets/manual_access_notice.dart';
import 'package:viro_team_v2/features/manual/widgets/manual_capture_frame.dart';
import 'package:viro_team_v2/models/club_access.dart';
import 'package:viro_team_v2/models/club_permission.dart';

import 'manual_test_app.dart';

const _phone = Size(400, 1000);
final _copy = AppCopy.manual;
final _sparring = _copy.play.sparring;

void main() {
  group('diaporama', () {
    testWidgets('flèches, texte et position suivent l\'étape', (tester) async {
      useSurface(tester, _phone);
      final semantics = tester.ensureSemantics();
      final analytics = await pumpManual(tester, manualEntryUrl('sparring'));
      expect(analytics.calls, ['entry:sparring']);
      expect(find.text(_sparring.steps[0]), findsOneWidget);
      expect(find.bySemanticsLabel(_copy.stepPosition(1, 3)), findsOneWidget);
      expect(find.byTooltip(_copy.previousStep), findsNothing);

      await tester.tap(find.byTooltip(_copy.nextStep));
      await tester.pumpAndSettle();
      expect(find.text(_sparring.steps[1]), findsOneWidget);
      expect(find.text(_sparring.steps[0]), findsNothing);
      expect(find.bySemanticsLabel(_copy.stepPosition(2, 3)), findsOneWidget);
      expect(find.byTooltip(_copy.previousStep), findsOneWidget);

      await tester.tap(find.byTooltip(_copy.nextStep));
      await tester.pumpAndSettle();
      expect(find.byTooltip(_copy.nextStep), findsNothing);
      semantics.dispose();
    });

    testWidgets('glisser change d\'étape', (tester) async {
      useSurface(tester, _phone);
      await pumpManual(tester, manualEntryUrl('sparring'));
      await tester.drag(find.byType(PageView), const Offset(-250, 0));
      await tester.pumpAndSettle();
      expect(find.text(_sparring.steps[1]), findsOneWidget);
    });

    testWidgets('capture libellée par l\'étape, lue une seule fois', (
      tester,
    ) async {
      useSurface(tester, _phone);
      final semantics = tester.ensureSemantics();
      await pumpManual(tester, manualEntryUrl('sparring'));
      expect(find.bySemanticsLabel(_sparring.steps[0]), findsOneWidget);
      expect(find.bySemanticsLabel(_sparring.steps[1]), findsNothing);
      semantics.dispose();
    });

    testWidgets('une seule étape : ni flèche ni position', (tester) async {
      useSurface(tester, _phone);
      final semantics = tester.ensureSemantics();
      await pumpManual(tester, manualEntryUrl('create_team'));
      expect(find.byType(ManualCaptureFrame), findsOneWidget);
      expect(find.byTooltip(_copy.nextStep), findsNothing);
      expect(find.byTooltip(_copy.previousStep), findsNothing);
      expect(find.bySemanticsLabel(_copy.stepPosition(1, 1)), findsNothing);
      semantics.dispose();
    });

    testWidgets('animations réduites : changement immédiat', (tester) async {
      useSurface(tester, _phone);
      await pumpManual(
        tester,
        manualEntryUrl('sparring'),
        disableAnimations: true,
      );
      await tester.tap(find.byTooltip(_copy.nextStep));
      await tester.pump();
      expect(find.text(_sparring.steps[1]), findsOneWidget);
      final controller = tester
          .widget<PageView>(find.byType(PageView))
          .controller!;
      expect(controller.page, 1);
    });
  });

  group('accès réel', () {
    testWidgets('coach Responsable cotisations : « Y aller »', (tester) async {
      useSurface(tester, _phone);
      final analytics = await pumpManual(
        tester,
        manualEntryUrl('fees_tracking'),
        clubs: const {
          'c1': ClubAccess(
            permissions: {ClubPermission.viewFees},
            coachTeamIds: ['t1'],
            teamIds: ['t1'],
          ),
        },
      );
      expect(find.text(_copy.adminBadge), findsOneWidget);
      await tester.tap(find.text(_copy.go));
      await tester.pumpAndSettle();
      expect(find.text('route:/club/c1/fees'), findsOneWidget);
      expect(analytics.calls.last, 'go:fees_tracking');
    });

    Future<void> expectDenied(
      WidgetTester tester,
      String id,
      ClubAccess access,
      String message,
    ) async {
      useSurface(tester, _phone);
      await pumpManual(tester, manualEntryUrl(id), clubs: {'c1': access});
      expect(find.text(message), findsOneWidget);
      expect(find.text(_copy.go), findsNothing);
    }

    testWidgets('coach sans le droit club', (tester) async {
      await expectDenied(
        tester,
        'fees_tracking',
        manualCoach,
        _copy.deniedAdminOnly,
      );
    });

    testWidgets('capacité fermée par le club', (tester) async {
      await expectDenied(
        tester,
        'create_event',
        ClubAccess(
          permissions: const {},
          coachTeamIds: const ['t1'],
          teamIds: const ['t1'],
          coachPermissions: CoachPermissions.defaults.withFlag(
            CoachFlag.canCreateEvents,
            false,
          ),
        ),
        _copy.deniedClosedByClub,
      );
    });

    testWidgets('admin sans équipe sur une action de coach', (tester) async {
      await expectDenied(
        tester,
        'prepare_session',
        manualAdmin,
        _copy.deniedCoachOnly,
      );
    });
  });

  group('plusieurs clubs', () {
    // Coach dans un club, admin dans deux, joueur dans le dernier.
    const clubs = {
      'coach': manualCoach,
      'admin1': manualAdmin,
      'admin2': manualAdmin,
      'joueur': manualPlayer,
    };

    Future<void> expectClubs(
      WidgetTester tester,
      String id,
      List<String> expected,
    ) async {
      useSurface(tester, const Size(400, 1600));
      await pumpManual(tester, manualEntryUrl(id), clubs: clubs);
      final shown = [
        for (final club in clubs.keys)
          if (find.text('Club $club').evaluate().isNotEmpty) club,
      ];
      expect(shown, expected);
      expect(find.byType(ManualAccessNotice), findsNothing);
    }

    testWidgets('droit club : les clubs où il est admin', (tester) async {
      await expectClubs(tester, 'fees_tracking', ['admin1', 'admin2']);
      await tester.tap(find.text('Club admin2'));
      await tester.pumpAndSettle();
      expect(find.text('route:/club/admin2/fees'), findsOneWidget);
    });

    testWidgets('action de coach : le club où il entraîne', (tester) async {
      await expectClubs(tester, 'prepare_session', ['coach']);
    });

    testWidgets('coach ou admin : les trois', (tester) async {
      await expectClubs(tester, 'create_event', ['coach', 'admin1', 'admin2']);
    });

    testWidgets('ouvert aux joueurs : tous ses clubs', (tester) async {
      await expectClubs(tester, 'planning_views', clubs.keys.toList());
    });

    testWidgets('messagerie, commune aux clubs : un seul bouton', (
      tester,
    ) async {
      await expectClubs(tester, 'chats', []);
      expect(find.text(_copy.go), findsOneWidget);
    });
  });

  group('robustesse', () {
    testWidgets('id inconnu ou fiche masquée : état vide', (tester) async {
      for (final id in ['nope', 'chats']) {
        final analytics = await pumpManual(
          tester,
          manualEntryUrl(id),
          chatLive: false,
        );
        expect(find.text(_copy.notFound), findsOneWidget, reason: id);
        expect(analytics.calls, isEmpty);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('petit écran et texte ×2 : pas de débordement', (tester) async {
      useSurface(tester, const Size(320, 568));
      await pumpManual(
        tester,
        manualEntryUrl('member_permissions'),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
      expect(find.text(_copy.go), findsOneWidget);
    });
  });
}
