import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:viro_team_v2/config/viro_team_category_tones.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/providers/club_home_matches_providers.dart';
import 'package:viro_team_v2/features/club/widgets/club_home_match_card.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/club_team.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  const team = ClubTeam(id: 't1', clubId: 'c', name: 'U15 M');

  ClubHomeMatch match({int? clubRank, int? opponentRank, String? opponent}) =>
      ClubHomeMatch(
        event: ClubEvent(
          id: 'm1',
          clubId: 'c',
          type: EventTypes.match,
          title: 'Match',
          date: DateTime(2026, 12, 19),
          startTime: '18:00',
          matchVenue: MatchVenues.home,
          opponentName: opponent,
          location: 'Gymnase Paul-Bert',
          teamIds: const ['t1'],
        ),
        team: team,
        clubRank: clubRank,
        opponentRank: opponentRank,
      );

  Future<void> pump(WidgetTester tester, ClubHomeMatch homeMatch) {
    return tester.pumpWidget(
      MaterialApp(
        theme: ViroTheme.light,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              height: 240,
              child: ClubHomeMatchCard(
                match: homeMatch,
                clubName: 'AS Viro',
                clubColor: TeamCategoryTone.blue.color,
                toneColor: TeamCategoryTone.cyan.color,
                onTap: () {},
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('heure, vs, adversaire et rangs', (tester) async {
    await pump(tester, match(clubRank: 1, opponentRank: 4, opponent: 'Bron'));

    expect(find.text('18h00'), findsOneWidget);
    expect(find.text(AppCopy.clubLocker.versus), findsOneWidget);
    expect(find.text('Bron'), findsOneWidget);
    expect(find.text('AS Viro'), findsOneWidget);
    expect(find.text('Gymnase Paul-Bert'), findsOneWidget);
    expect(find.byKey(ClubHomeMatchCard.clubRankKey), findsOneWidget);
    expect(find.byKey(ClubHomeMatchCard.opponentRankKey), findsOneWidget);
    expect(find.text('1er'), findsOneWidget);
    expect(find.text('4e'), findsOneWidget);
  });

  testWidgets('rangs absents quand inconnus, adversaire à venir', (
    tester,
  ) async {
    await pump(tester, match());

    expect(find.text(AppCopy.clubLocker.opponentTbd), findsOneWidget);
    expect(find.byKey(ClubHomeMatchCard.clubRankKey), findsNothing);
    expect(find.byKey(ClubHomeMatchCard.opponentRankKey), findsNothing);
  });
}
