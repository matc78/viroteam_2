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
}
