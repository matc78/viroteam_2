import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/features/club/providers/club_home_matches_providers.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/club_team.dart';
import 'package:viro_team_v2/models/team_federation.dart';

final _now = DateTime(2026, 12, 15, 10);

const _team = ClubTeam(
  id: 't1',
  clubId: 'c',
  name: 'U13',
  federation: TeamFederationLink(
    provider: 'ffvb',
    teamKey: 'nous',
    teamName: 'Nous',
  ),
);

ClubEvent _match(
  String id,
  DateTime date, {
  String? startTime,
  String venue = MatchVenues.home,
  bool canceled = false,
  String type = EventTypes.match,
  String? opponent,
}) =>
    ClubEvent(
      id: id,
      clubId: 'c',
      type: type,
      title: id,
      date: date,
      startTime: startTime,
      matchVenue: venue,
      canceled: canceled,
      opponentName: opponent,
      teamIds: const ['t1'],
    );

List<ClubHomeMatch> _build(
  List<ClubEvent> events, {
  Map<String, PoolStandings?> standings = const {},
}) =>
    buildClubHomeMatches(
      events: events,
      teams: const {'t1': _team},
      standingsByTeam: standings,
      now: _now,
    );

void main() {
  test('extérieur, annulé, autre type, passé et J+8 exclus', () {
    final result = _build([
      _match('ok', DateTime(2026, 12, 16), startTime: '20:00'),
      _match('away', DateTime(2026, 12, 16), venue: MatchVenues.away),
      _match('annule', DateTime(2026, 12, 16), canceled: true),
      _match('training', DateTime(2026, 12, 16), type: EventTypes.training),
      _match('passe', DateTime(2026, 12, 15), startTime: '09:00'),
      _match('j8', DateTime(2026, 12, 23), startTime: '10:00'),
    ]);
    expect(result.map((m) => m.event.id), ['ok']);
  });

  test('sans classement : rangs null', () {
    final result = _build([_match('a', DateTime(2026, 12, 16), opponent: 'X')]);
    expect(result.single.clubRank, isNull);
    expect(result.single.clubPreviousRank, isNull);
    expect(result.single.opponentRank, isNull);
  });

  test('avec classement : rangs du club et de l\'adversaire', () {
    final standings = PoolStandings(
      myTeamKey: 'nous',
      rows: const [
        PoolStandingRow(key: 'nous', rank: 2, previousRank: 4, name: 'Nous'),
        PoolStandingRow(key: 'lyon', rank: 5, name: 'Lyon B'),
      ],
    );
    final result = _build(
      [_match('a', DateTime(2026, 12, 16), opponent: 'LYON B')],
      standings: {'t1': standings},
    );
    expect(result.single.clubRank, 2);
    expect(result.single.clubPreviousRank, 4);
    expect(result.single.opponentRank, 5);
  });

  test('tri par heure de début', () {
    final result = _build([
      _match('tard', DateTime(2026, 12, 16), startTime: '20:30'),
      _match('tot', DateTime(2026, 12, 16), startTime: '09:00'),
      _match('veille', DateTime(2026, 12, 15), startTime: '18:00'),
    ]);
    expect(result.map((m) => m.event.id), ['veille', 'tot', 'tard']);
  });

  test('sans heure : visible tout le jour du match, après les matchs à l\'heure',
      () {
    final result = _build([
      _match('ce_soir_sans_heure', DateTime(2026, 12, 15)),
      _match('ce_soir', DateTime(2026, 12, 15), startTime: '20:00'),
      _match('hier_sans_heure', DateTime(2026, 12, 14)),
      _match('demain', DateTime(2026, 12, 16), startTime: '09:00'),
    ]);
    expect(
      result.map((m) => m.event.id),
      ['ce_soir', 'ce_soir_sans_heure', 'demain'],
    );
  });
}
