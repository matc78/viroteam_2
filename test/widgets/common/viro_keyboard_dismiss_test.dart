import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/widgets/common/viro_keyboard_dismiss.dart';

void main() {
  Widget buildApp(Widget home) {
    return MaterialApp(
      builder: (context, child) => ViroKeyboardDismiss(child: child!),
      home: home,
    );
  }

  Widget scrollableForm(FocusNode focusNode) {
    return ListView(
      children: [
        TextField(focusNode: focusNode, maxLines: 4),
        const SizedBox(height: 2000),
      ],
    );
  }

  Future<void> focusField(WidgetTester tester, FocusNode focusNode) async {
    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(focusNode.hasFocus, isTrue);
  }

  testWidgets('écran : un tap hors du champ ferme le clavier', (tester) async {
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    await tester.pumpWidget(
      buildApp(Scaffold(body: scrollableForm(focusNode))),
    );

    await focusField(tester, focusNode);
    await tester.tapAt(const Offset(200, 500));
    await tester.pump();
    expect(focusNode.hasFocus, isFalse);
  });

  testWidgets('écran : un défilement vertical au doigt ferme le clavier', (
    tester,
  ) async {
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    await tester.pumpWidget(
      buildApp(Scaffold(body: scrollableForm(focusNode))),
    );

    await focusField(tester, focusNode);
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pump();
    expect(focusNode.hasFocus, isFalse);
  });

  testWidgets('le défilement interne d’un champ multiligne garde le clavier', (
    tester,
  ) async {
    final focusNode = FocusNode();
    final controller = TextEditingController(
      text: List.filled(30, 'ligne').join('\n'),
    );
    addTearDown(focusNode.dispose);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      buildApp(
        Scaffold(
          body: TextField(
            focusNode: focusNode,
            controller: controller,
            maxLines: 3,
          ),
        ),
      ),
    );

    await focusField(tester, focusNode);
    await tester.drag(find.byType(TextField), const Offset(0, -40));
    await tester.pump();
    expect(focusNode.hasFocus, isTrue);
  });

  testWidgets('bottom sheet : un tap hors du champ ferme le clavier', (
    tester,
  ) async {
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    await tester.pumpWidget(
      buildApp(
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  builder: (_) => SizedBox(
                    height: 300,
                    child: Column(
                      children: [
                        TextField(focusNode: focusNode, maxLines: 4),
                        const Spacer(),
                      ],
                    ),
                  ),
                ),
                child: const Text('ouvrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();

    await focusField(tester, focusNode);
    final sheetBottom = tester.getBottomLeft(find.byType(BottomSheet));
    await tester.tapAt(sheetBottom + const Offset(100, -20));
    await tester.pump();
    expect(focusNode.hasFocus, isFalse);
    expect(find.byType(BottomSheet), findsOneWidget);
  });

  testWidgets('dialog : un tap hors du champ ferme le clavier', (
    tester,
  ) async {
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    await tester.pumpWidget(
      buildApp(
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('titre du dialog'),
                    content: TextField(focusNode: focusNode, maxLines: 4),
                  ),
                ),
                child: const Text('ouvrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();

    await focusField(tester, focusNode);
    await tester.tap(find.text('titre du dialog'));
    await tester.pump();
    expect(focusNode.hasFocus, isFalse);
    expect(find.byType(AlertDialog), findsOneWidget);
  });
}
