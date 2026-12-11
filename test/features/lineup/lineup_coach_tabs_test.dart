import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/lineup/providers/match_lineup_providers.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_coach_tabs.dart';
import 'package:viro_team_v2/models/club_member.dart';
import 'package:viro_team_v2/models/match_lineup.dart';
import 'package:viro_team_v2/widgets/common/viro_filter_chip.dart';

ClubMember _coach(String uid, String firstName, {bool linked = true}) =>
    ClubMember(
      memberId: uid,
      status: 'active',
      accountUid: linked ? uid : null,
      firstName: firstName,
      lastName: 'Coach',
    );

void main() {
  group('buildMatchLineupCoachTabs', () {
    final members = {
      'me': _coach('me', 'Matia'),
      'c2': _coach('c2', 'Zoé'),
      'c3': _coach('c3', 'Bruno'),
      'pre': _coach('pre', 'Sans', linked: false),
    };

    test('moi d’abord (« Toi »), collègues par prénom, sans compte exclus', () {
      final tabs = buildMatchLineupCoachTabs(
        myUid: 'me',
        coachIds: const ['c2', 'me', 'pre', 'c3'],
        membersById: members,
        proposals: const [],
      );

      expect(tabs.map((tab) => tab.label), [
        AppCopy.lineup.myTabLabel,
        'Bruno',
        'Zoé',
      ]);
      expect(tabs.first.isMe, isTrue);
    });

    test('rattache chaque proposition à son coach, ignore un ancien coach', () {
      const mine = MatchLineup(coachUid: 'me');
      const bruno = MatchLineup(coachUid: 'c3');
      const former = MatchLineup(coachUid: 'gone');
      final tabs = buildMatchLineupCoachTabs(
        myUid: 'me',
        coachIds: const ['me', 'c3', 'c2'],
        membersById: members,
        proposals: const [mine, bruno, former],
      );

      expect(tabs.map((tab) => tab.proposal), [mine, bruno, null]);
      expect(tabs.any((tab) => tab.coachUid == 'gone'), isFalse);
    });

    test('mon onglet existe même si je ne suis pas dans coachIds', () {
      final tabs = buildMatchLineupCoachTabs(
        myUid: 'me',
        coachIds: const ['c2'],
        membersById: members,
        proposals: const [],
      );

      expect(tabs.map((tab) => tab.coachUid), ['me', 'c2']);
    });
  });

  group('LineupCoachTabs', () {
    const tabs = [
      MatchLineupCoachTab(
        coachUid: 'me',
        label: 'Toi',
        isMe: true,
        proposal: MatchLineup(coachUid: 'me'),
      ),
      MatchLineupCoachTab(
        coachUid: 'c2',
        label: 'Zoé',
        isMe: false,
        proposal: null,
      ),
    ];

    Widget harness({
      required bool dirty,
      ValueChanged<MatchLineupCoachTab>? onSelect,
    }) => MaterialApp(
      theme: ViroTheme.light,
      home: Scaffold(
        body: LineupCoachTabs(
          tabs: tabs,
          selectedCoachUid: 'me',
          myDraftDirty: dirty,
          onSelect: onSelect ?? (_) {},
        ),
      ),
    );

    testWidgets('annonce l’état de chaque proposition', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(harness(dirty: false));
      final copy = AppCopy.lineup;

      expect(
        find.bySemanticsLabel(
          copy.coachTabSemantics(label: 'Toi', state: copy.tabSubmitted),
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          copy.coachTabSemantics(label: 'Zoé', state: copy.tabNotSubmitted),
        ),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('mon brouillon modifié prime sur « soumise »', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(harness(dirty: true));
      final copy = AppCopy.lineup;

      expect(
        find.bySemanticsLabel(
          copy.coachTabSemantics(label: 'Toi', state: copy.tabModified),
        ),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('tap sur un onglet appelle onSelect', (tester) async {
      MatchLineupCoachTab? picked;
      await tester.pumpWidget(
        harness(dirty: false, onSelect: (tab) => picked = tab),
      );

      await tester.tap(find.byType(ViroFilterChip).last);
      await tester.pump();
      expect(picked?.coachUid, 'c2');
    });
  });
}
