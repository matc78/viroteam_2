import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/utils/team_showcase.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/club_team.dart';
import 'package:viro_team_v2/models/locker_stats.dart';
import 'package:viro_team_v2/models/team_federation.dart';

void main() {
  final now = DateTime(2026, 12, 18, 12);

  ClubTeam team({
    List<String> playerIds = const ['a', 'b', 'c'],
    List<String> sparringIds = const [],
    List<String> coachIds = const [],
    bool federated = true,
  }) =>
      ClubTeam(
        id: 't1',
        clubId: 'c1',
        name: 'Seniors M',
        playerIds: playerIds,
        sparringIds: sparringIds,
        coachIds: coachIds,
        federation: federated
            ? const TeamFederationLink(
                provider: 'ffhb',
                teamKey: 'k',
                teamName: 'VIRO',
              )
            : null,
      );

  LockerPlayerStats player(int yes, int convoked) => LockerPlayerStats(
        person: const LockerPerson(name: 'X'),
        convoked: convoked,
        yes: yes,
        streak: 0,
        bestStreak: 0,
      );

  PoolStandings standings(List<PoolStandingRow> rows) =>
      PoolStandings(rows: rows, myTeamKey: 'k');

  ClubEvent event(
    String id, {
    String type = EventTypes.match,
    required DateTime date,
    String? startTime = '15:00',
    bool canceled = false,
    String? opponentName = 'Chaville',
  }) =>
      ClubEvent(
        id: id,
        clubId: 'c1',
        type: type,
        title: 'Match',
        date: date,
        startTime: startTime,
        canceled: canceled,
        opponentName: opponentName,
        teamIds: const ['t1'],
      );

  group('teamPresencePercent', () {
    test('somme oui / convoqué hors coachs, arrondie', () {
      final stats = TeamLockerStats(
        teamId: 't1',
        players: {'a': player(9, 10), 'b': player(3, 5), 'c': player(0, 4)},
      );
      expect(teamPresencePercent(stats, {'c'}), 80);
    });

    test('aucune convocation : null', () {
      final stats = TeamLockerStats(teamId: 't1', players: {'a': player(0, 0)});
      expect(teamPresencePercent(stats, const {}), isNull);
    });

    test('document absent : null', () {
      expect(teamPresencePercent(null, const {}), isNull);
    });
  });

  group('nextTeamMatch', () {
    test('ignore entraînements, annulés et matchs déjà commencés', () {
      final events = [
        event('past', date: DateTime(2026, 12, 18), startTime: '10:00'),
        event('training', type: EventTypes.training, date: DateTime(2026, 12, 19)),
        event('canceled', date: DateTime(2026, 12, 19), canceled: true),
        event('later', date: DateTime(2026, 12, 27)),
        event('next', date: DateTime(2026, 12, 20)),
      ];
      expect(nextTeamMatch(events, now)?.id, 'next');
    });

    test('match du jour sans heure : encore à venir', () {
      final events = [event('today', date: DateTime(2026, 12, 18), startTime: null)];
      expect(nextTeamMatch(events, now)?.id, 'today');
    });

    test('aucun match : null', () {
      expect(nextTeamMatch(const [], now), isNull);
    });
  });

  group('buildTeamShowcase', () {
    test('joueurs sans les sparrings', () {
      final data = buildTeamShowcase(
        team: team(playerIds: ['a', 'b', 'c', 'd'], sparringIds: ['d']),
        now: now,
      );
      expect(data.playerCount, 3);
      expect(data.teamName, 'Seniors M');
    });

    test('série à 0 : masquée (null), série à 5 : gardée', () {
      expect(
        buildTeamShowcase(
          team: team(),
          stats: const TeamLockerStats(teamId: 't1', winStreak: 0),
          now: now,
        ).winStreak,
        isNull,
      );
      expect(
        buildTeamShowcase(
          team: team(),
          stats: const TeamLockerStats(teamId: 't1', winStreak: 5),
          now: now,
        ).winStreak,
        5,
      );
    });

    test('rang et progression depuis la semaine précédente', () {
      final data = buildTeamShowcase(
        team: team(),
        standings: standings([
          const PoolStandingRow(key: 'k', rank: 3, name: 'VIRO', previousRank: 4),
        ]),
        now: now,
      );
      expect(data.rank?.rank, 3);
      expect(data.rank?.movement, 1);
    });

    test('sans classement ou sans fédération : pas de rang', () {
      expect(buildTeamShowcase(team: team(), now: now).rank, isNull);
      expect(
        buildTeamShowcase(
          team: team(federated: false),
          standings: standings([
            const PoolStandingRow(key: 'k', rank: 3, name: 'VIRO'),
          ]),
          now: now,
        ).rank,
        isNull,
      );
    });

    test('prochain match avec rang et recul de l\'adversaire', () {
      final data = buildTeamShowcase(
        team: team(),
        standings: standings([
          const PoolStandingRow(key: 'k', rank: 3, name: 'VIRO'),
          const PoolStandingRow(
            key: 'o',
            rank: 6,
            name: 'CHAVILLE',
            previousRank: 4,
          ),
        ]),
        upcoming: [event('next', date: DateTime(2026, 12, 20))],
        now: now,
      );
      expect(data.nextMatch?.event.id, 'next');
      expect(data.nextMatch?.opponentName, 'Chaville');
      expect(data.nextMatch?.opponentRank?.rank, 6);
      expect(data.nextMatch?.opponentRank?.movement, -2);
    });

    test('adversaire homonyme : pas de rang adverse', () {
      final data = buildTeamShowcase(
        team: team(),
        standings: standings([
          const PoolStandingRow(key: 'o1', rank: 2, name: 'Chaville'),
          const PoolStandingRow(key: 'o2', rank: 5, name: 'CHAVILLE'),
        ]),
        upcoming: [event('next', date: DateTime(2026, 12, 20))],
        now: now,
      );
      expect(data.nextMatch?.opponentRank, isNull);
    });

    test('adversaire inconnu : texte « Adversaire à venir »', () {
      final data = buildTeamShowcase(
        team: team(),
        upcoming: [
          event('next', date: DateTime(2026, 12, 20), opponentName: '  '),
        ],
        now: now,
      );
      expect(data.nextMatch?.opponentName, AppCopy.clubLocker.opponentTbd);
    });

    test('stats absentes : présence et série null, effectif connu', () {
      final data = buildTeamShowcase(team: team(), now: now);
      expect(data.presencePercent, isNull);
      expect(data.winStreak, isNull);
      expect(data.playerCount, 3);
      expect(data.nextMatch, isNull);
    });

    test('pas de match à venir : prochain entraînement à la place', () {
      final data = buildTeamShowcase(
        team: team(),
        upcoming: [
          event('t2', type: EventTypes.training, date: DateTime(2026, 12, 23)),
          event('t1', type: EventTypes.training, date: DateTime(2026, 12, 21)),
        ],
        now: now,
      );
      expect(data.nextMatch, isNull);
      expect(data.nextTraining?.id, 't1');
    });

    test('un match à venir : pas d\'entraînement affiché', () {
      final data = buildTeamShowcase(
        team: team(),
        upcoming: [
          event('t1', type: EventTypes.training, date: DateTime(2026, 12, 19)),
          event('m1', date: DateTime(2026, 12, 27)),
        ],
        now: now,
      );
      expect(data.nextMatch?.event.id, 'm1');
      expect(data.nextTraining, isNull);
    });
  });
}
