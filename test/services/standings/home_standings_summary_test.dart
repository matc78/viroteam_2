import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/models/club_team.dart';
import 'package:viro_team_v2/models/team_federation.dart';
import 'package:viro_team_v2/services/standings/home_standings_summary.dart';
import 'package:viro_team_v2/services/standings/standings_switcher.dart';

StandingsEntry _entry(String teamId, {String pool = 'p'}) => StandingsEntry(
  clubId: 'c1',
  teams: [
    ClubTeam(
      id: teamId,
      clubId: 'c1',
      name: teamId,
      federation: TeamFederationLink(
        provider: 'ffvb',
        teamKey: 'key-$teamId',
        teamName: teamId,
        url: 'https://ffvb/$pool',
      ),
    ),
  ],
);

HomeStandingsSummary _summary(
  String teamId, {
  int rank = 3,
  int? previousRank,
  int? seenRank,
}) => summarizeStandings(
  entry: _entry(teamId),
  standings: PoolStandings(
    myTeamKey: 'key-$teamId',
    rows: [
      const PoolStandingRow(key: 'autre', rank: 1, name: 'Autre'),
      PoolStandingRow(
        key: 'key-$teamId',
        rank: rank,
        previousRank: previousRank,
        name: teamId,
      ),
    ],
  ),
  seenRank: seenRank,
);

void main() {
  test('changé : rang différent du dernier vu', () {
    expect(_summary('a', seenRank: 4).changed, isTrue);
    expect(_summary('a', seenRank: 3, previousRank: 4).changed, isFalse);
    expect(_summary('a', seenRank: 3, previousRank: 4).movement, 1);
  });

  test('jamais ouvert : changé seulement si le rang a bougé cette semaine', () {
    expect(_summary('a').changed, isFalse);
    expect(_summary('a', previousRank: 3).changed, isFalse);
    expect(_summary('a', previousRank: 2).changed, isTrue);
  });

  test('sans classement ou non classée : pas de rang ni de pastille', () {
    final pending = summarizeStandings(
      entry: _entry('a'),
      standings: null,
      seenRank: 3,
    );
    expect(pending.rank, isNull);
    expect(pending.changed, isFalse);
    expect(_summary('a', rank: 0, seenRank: 3).rank, isNull);
  });

  test('la clé du rang vu change avec la poule', () {
    expect(
      standingsSeenKey(_entry('a')),
      isNot(standingsSeenKey(_entry('a', pool: 'phase2'))),
    );
  });

  test('une équipe qui a bougé passe devant la dernière consultée', () {
    const preferred = (clubId: 'c1', teamId: 'b');
    final still = _summary('a', seenRank: 3);
    final moved = _summary('c', seenRank: 5);
    String? pick(List<HomeStandingsSummary> items) =>
        pickHomeStandings(items, preferred: preferred)?.teamId;

    expect(pick([still, _summary('b', seenRank: 3)]), 'b');
    expect(pick([still, _summary('b', seenRank: 3), moved]), 'c');
    expect(pick([moved, _summary('b', seenRank: 4)]), 'b');
    expect(pick([still]), 'a');
    expect(pick(const []), isNull);
  });
}
