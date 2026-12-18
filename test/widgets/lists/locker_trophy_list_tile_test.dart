import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/widgets/locker_avatar.dart';
import 'package:viro_team_v2/widgets/lists/locker_trophy_list_tile.dart';

void main() {
  testWidgets('LockerTrophyListTile : textes, libellé unique et tap', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final copy = AppCopy.clubLocker;
    final value = copy.startsValue(12);
    var tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: ViroTheme.light,
        home: Scaffold(
          body: LockerTrophyListTile(
            title: copy.startsTitle,
            subtitle: copy.startsSubtitle,
            holderName: 'Hugo',
            valueLabel: value,
            icon: ViroIcons.lockerShirt,
            toneColor: ViroColors.rolePlayer,
            onTap: () => tapped = true,
          ),
        ),
      ),
    );

    expect(find.text(copy.startsTitle), findsOneWidget);
    expect(find.text(copy.startsSubtitle), findsOneWidget);
    expect(find.text('Hugo · 12 matchs'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        copy.trophySemantics(
          copy.startsTitle,
          copy.startsSubtitle,
          'Hugo',
          value,
        ),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byType(LockerTrophyListTile));
    expect(tapped, isTrue);
    semantics.dispose();
  });

  testWidgets('joinRace : pas de gagnant, libellé Rejoins la course', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final copy = AppCopy.clubLocker;
    var tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: ViroTheme.light,
        home: Scaffold(
          body: LockerTrophyListTile.joinRace(
            title: copy.mostTimeTitle,
            subtitle: copy.mostTimeSubtitle,
            icon: ViroIcons.lockerScreenTime,
            toneColor: ViroColors.sportOrange,
            onTap: () => tapped = true,
          ),
        ),
      ),
    );

    expect(find.text(copy.mostTimeTitle), findsOneWidget);
    expect(find.text(copy.joinRaceTitle(askHelp: false)), findsOneWidget);
    expect(find.byType(LockerAvatar), findsNothing);
    expect(
      find.bySemanticsLabel(
        copy.joinRaceSemantics(copy.mostTimeTitle, copy.mostTimeSubtitle),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byType(LockerTrophyListTile));
    expect(tapped, isTrue);
    semantics.dispose();
  });

  testWidgets('doigt d’or sans record : Personne n’a encore joué', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final copy = AppCopy.clubLocker;
    var tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: ViroTheme.light,
        home: Scaffold(
          body: LockerTrophyListTile.empty(
            title: copy.goldenFingerTitle,
            subtitle: copy.goldenFingerSubtitle,
            icon: ViroIcons.lockerTap,
            toneColor: ViroColors.rankGold,
            emptyLabel: copy.goldenFingerNoRecord,
            onTap: () => tapped = true,
          ),
        ),
      ),
    );

    expect(find.text(copy.goldenFingerNoRecord), findsOneWidget);
    expect(find.byType(LockerAvatar), findsNothing);
    expect(
      find.bySemanticsLabel(
        copy.trophyCalloutSemantics(
          copy.goldenFingerTitle,
          copy.goldenFingerSubtitle,
          copy.goldenFingerNoRecord,
        ),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byType(LockerTrophyListTile));
    expect(tapped, isTrue);
    semantics.dispose();
  });

  testWidgets('délai de réponse affiché', (tester) async {
    final copy = AppCopy.clubLocker;
    final value = copy.leadValue(const Duration(minutes: 14));

    await tester.pumpWidget(
      MaterialApp(
        theme: ViroTheme.light,
        home: Scaffold(
          body: LockerTrophyListTile(
            title: copy.quickestTitle,
            subtitle: copy.quickestSubtitle,
            holderName: 'Hugo',
            valueLabel: value,
            icon: ViroIcons.lockerQuick,
            toneColor: ViroColors.sportYellow,
            onTap: () {},
          ),
        ),
      ),
    );

    expect(find.text('Hugo · 14 min'), findsOneWidget);
  });

  testWidgets('joinRace + askHelp : appel « aide le dev »', (tester) async {
    final copy = AppCopy.clubLocker;
    await tester.pumpWidget(
      MaterialApp(
        theme: ViroTheme.light,
        home: Scaffold(
          body: LockerTrophyListTile.joinRace(
            title: copy.mostTimeTitle,
            subtitle: copy.mostTimeSubtitle,
            icon: ViroIcons.lockerScreenTime,
            toneColor: ViroColors.sportOrange,
            askHelp: true,
            onTap: () {},
          ),
        ),
      ),
    );
    expect(find.text(copy.joinRaceTitle(askHelp: true)), findsOneWidget);
  });

  testWidgets('joinRace + waiting : déjà dedans, il manque un coéquipier', (
    tester,
  ) async {
    final copy = AppCopy.clubLocker;
    await tester.pumpWidget(
      MaterialApp(
        theme: ViroTheme.light,
        home: Scaffold(
          body: LockerTrophyListTile.joinRace(
            title: copy.mostTimeTitle,
            subtitle: copy.mostTimeSubtitle,
            icon: ViroIcons.lockerScreenTime,
            toneColor: ViroColors.sportOrange,
            askHelp: true,
            waiting: true,
            onTap: () {},
          ),
        ),
      ),
    );
    expect(find.text(copy.joinRaceWaiting), findsOneWidget);
    expect(find.text(copy.joinRaceTitle(askHelp: true)), findsNothing);
  });
}
