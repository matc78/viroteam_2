import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/models/app_release.dart';

import 'manual_test_app.dart';

/// Textes affichés dans une autre police qu'Inter (hors icônes).
Set<String> _foreignTexts(WidgetTester tester) {
  final foreign = <String>{};
  for (final text in tester.widgetList<RichText>(find.byType(RichText))) {
    text.text.visitChildren((span) {
      final family = span.style?.fontFamily ?? text.text.style?.fontFamily;
      final isIcon = family?.contains('Phosphor') ?? false;
      if (family != 'Inter' && !isIcon) foreign.add(span.toPlainText());
      return true;
    });
  }
  return foreign;
}

void main() {
  for (final url in [
    '/manual',
    '/manual/releases',
    '/manual/category/club',
    '/manual/entry/fees_tracking',
  ]) {
    testWidgets('police Inter partout : $url', (tester) async {
      useSurface(tester, const Size(400, 1600));
      await pumpManual(
        tester,
        url,
        releases: const [
          AppRelease(version: '1.0.0', changes: ['Un', 'Deux']),
        ],
      );
      expect(_foreignTexts(tester), isEmpty);
    });
  }
}
