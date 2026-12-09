import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/widgets/common/viro_avatar_stack.dart';

void main() {
  group('avatarStackLayout', () {
    test('largeur confortable : pas de fade, step = size + gap', () {
      final layout = avatarStackLayout(count: 7, width: 300);
      expect(layout.fade, isFalse);
      expect(layout.shown, 7);
      expect(layout.step, 30);
    });

    test('chevauchement sans fade quand step >= minStep', () {
      final layout = avatarStackLayout(count: 7, width: 120);
      expect(layout.fade, isFalse);
      expect(layout.shown, 7);
      expect(layout.step, closeTo(15.666666, 0.01));
    });

    test('trop serré : fade et shown tronqué', () {
      final layout = avatarStackLayout(count: 15, width: 120);
      expect(layout.fade, isTrue);
      expect(layout.shown, 8);
      expect(layout.step, 13);
    });

    test('extraGap : largeur confortable garde step aéré sans fade', () {
      final layout = avatarStackLayout(count: 7, width: 300, extraGap: 4);
      expect(layout.fade, isFalse);
      expect(layout.shown, 7);
      expect(layout.step, 30);
    });
  });

  group('avatarStackFadeOpacity', () {
    test('dernière pastille du fade à 0.12', () {
      expect(
        avatarStackFadeOpacity(index: 7, shown: 8, fade: true),
        0.12,
      );
    });
  });

  testWidgets('ViroAvatarStack affiche les libellés visibles', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 300,
            child: ViroAvatarStack(
              items: [
                ViroAvatarStackItem(label: 'AB', tone: ViroAvatarTone.normal),
                ViroAvatarStackItem(label: '?', tone: ViroAvatarTone.unavailable),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('AB'), findsOneWidget);
    expect(find.text('?'), findsOneWidget);
  });

  testWidgets('pastille separated décalée de gap en mode aéré', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 300,
            child: ViroAvatarStack(
              items: [
                ViroAvatarStackItem(label: 'A1', tone: ViroAvatarTone.normal),
                ViroAvatarStackItem(label: 'A2', tone: ViroAvatarTone.normal),
                ViroAvatarStackItem(label: 'A3', tone: ViroAvatarTone.normal),
                ViroAvatarStackItem(label: 'A4', tone: ViroAvatarTone.normal),
                ViroAvatarStackItem(label: 'A5', tone: ViroAvatarTone.normal),
                ViroAvatarStackItem(label: 'A6', tone: ViroAvatarTone.normal),
                ViroAvatarStackItem(
                  label: 'LI',
                  tone: ViroAvatarTone.libero,
                  separated: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final libero = tester.getTopLeft(find.text('LI'));
    final first = tester.getTopLeft(find.text('A1'));
    expect(libero.dx - first.dx, 184);
  });

  testWidgets('ton notConvoked affiche la pastille', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 300,
            child: ViroAvatarStack(
              items: [
                ViroAvatarStackItem(
                  label: 'NC',
                  tone: ViroAvatarTone.notConvoked,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('NC'), findsOneWidget);
  });

  testWidgets('semanticLabel enveloppe la pile', (tester) async {
    const label = 'Six de base : 1 non dispo, 2 non confirmés';
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 300,
            child: ViroAvatarStack(
              semanticLabel: label,
              items: [
                ViroAvatarStackItem(label: 'AB', tone: ViroAvatarTone.normal),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.bySemanticsLabel(label), findsOneWidget);
  });
}
