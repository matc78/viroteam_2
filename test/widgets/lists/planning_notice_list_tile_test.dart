import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/models/planning_notice.dart';
import 'package:viro_team_v2/widgets/lists/planning_notice_list_tile.dart';

void main() {
  testWidgets('PlanningNoticeListTile affiche Accord pour une modif appliquée',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ViroTheme.light,
        home: Scaffold(
          body: PlanningNoticeListTile(
            notice: const PlanningNotice(
              id: 'n1',
              kind: PlanningNoticeKinds.applied,
              eventId: 'ev1',
              teamId: 't1',
              summary: 'heure 15:00 → 16:00',
              recipientMemberIds: ['u1'],
              ackedBy: {},
            ),
            onAcknowledge: () {},
          ),
        ),
      ),
    );

    expect(find.text(AppCopy.planning.federationNoticeAppliedTitle), findsOneWidget);
    expect(find.text(AppCopy.planning.federationNoticeAck), findsOneWidget);
    expect(find.text('heure 15:00 → 16:00'), findsOneWidget);
  });
}
