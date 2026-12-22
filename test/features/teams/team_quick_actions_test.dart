import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/chat/providers/chat_messaging_live_provider.dart';
import 'package:viro_team_v2/features/club/providers/guardian_scope_providers.dart';
import 'package:viro_team_v2/features/teams/widgets/team_quick_actions.dart';
import 'package:viro_team_v2/models/club_team.dart';
import 'package:viro_team_v2/widgets/guide/viro_guide_target.dart';

void main() {
  testWidgets('ancre du guide : la seule pastille « Inviter », pas les chats', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          chatMessagingLiveProvider.overrideWithValue(true),
          isGuardianOnlyInClubProvider.overrideWith((ref, id) => false),
        ],
        child: MaterialApp(
          theme: ViroTheme.light,
          home: Scaffold(
            body: TeamQuickActions(
              team: const ClubTeam(id: 't1', clubId: 'c1', name: 'M7'),
              accent: Colors.blue,
              onInvite: () {},
              inviteGuideAnchorId: 'guide.invite',
            ),
          ),
        ),
      ),
    );

    final target = find.byWidgetPredicate(
      (widget) =>
          widget is ViroGuideTarget && widget.anchorId == 'guide.invite',
    );
    expect(target, findsOneWidget);
    expect(
      find.descendant(
        of: target,
        matching: find.text(AppCopy.teams.inviteShort),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: target,
        matching: find.text(AppCopy.teams.teamChatShort),
      ),
      findsNothing,
    );
  });
}
