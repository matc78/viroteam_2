import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/models/team_federation.dart';
import 'package:viro_team_v2/services/federation/federation_provider.dart';
import 'package:viro_team_v2/services/standings/pool_team_season.dart';

const _marly = 'marly-le-roi-volley-ball';

PoolMatch _match({
  required String code,
  required int round,
  required DateTime? date,
  required String homeKey,
  required String awayKey,
  String? venue,
  PoolMatchScore? score,
}) => PoolMatch(
  code: code,
  round: round,
  date: date,
  time: '15:00',
  homeKey: homeKey,
  homeName: homeKey.toUpperCase(),
  awayKey: awayKey,
  awayName: awayKey.toUpperCase(),
  venue: venue,
  score: score,
);

void main() {
  group('displayPoolTeamName', () {
    test('rend les noms FFVB lisibles', () {
      expect(displayPoolTeamName('USM DE VIROFLAY'), 'USM de Viroflay');
      expect(
        displayPoolTeamName('MARLY-LE-ROI VOLLEY-BALL'),
        'Marly-le-Roi Volley-Ball',
      );
      expect(
        displayPoolTeamName("VOLLEY-BALL BOIS D'ARCY 2"),
        "Volley-Ball Bois d'Arcy 2",
      );
      expect(
        displayPoolTeamName('ENTENTE SPORTIVE DU PERRAY'),
        'Entente Sportive du Perray',
      );
    });
  });

  group('poolHasNoUpcomingMatch', () {
    final today = DateTime(2026, 12, 4, 18, 30);
    PoolMatch played(DateTime? date, {String home = _marly}) => _match(
      code: 'P${date?.day}',
      round: 1,
      date: date,
      homeKey: home,
      awayKey: 'x',
      score: const PoolMatchScore(home: 3, away: 0),
    );

    test('tous les matchs de l’équipe sont passés : vrai', () {
      expect(
        poolHasNoUpcomingMatch(
          [played(DateTime(2026, 10, 3)), played(DateTime(2026, 12, 3))],
          _marly,
          today,
        ),
        isTrue,
      );
    });

    test('un match aujourd’hui ou à venir : faux', () {
      expect(
        poolHasNoUpcomingMatch(
          [played(DateTime(2026, 10, 3)), played(DateTime(2026, 12, 4))],
          _marly,
          today,
        ),
        isFalse,
      );
      expect(
        poolHasNoUpcomingMatch([played(DateTime(2027, 1, 9))], _marly, today),
        isFalse,
      );
    });

    test('un match non programmé : faux', () {
      expect(
        poolHasNoUpcomingMatch(
          [played(DateTime(2026, 10, 3)), played(null)],
          _marly,
          today,
        ),
        isFalse,
      );
    });

    test('aucun match de l’équipe : faux', () {
      expect(poolHasNoUpcomingMatch(const [], _marly, today), isFalse);
      expect(
        poolHasNoUpcomingMatch(
          [played(DateTime(2026, 10, 3), home: 'autre')],
          _marly,
          today,
        ),
        isFalse,
      );
    });

    test('les matchs des autres équipes n’entrent pas en compte', () {
      expect(
        poolHasNoUpcomingMatch(
          [
            played(DateTime(2026, 10, 3)),
            played(DateTime(2027, 1, 9), home: 'autre'),
          ],
          _marly,
          today,
        ),
        isTrue,
      );
    });
  });

  group('buildPoolTeamSeason', () {
    // Parcours réel de Marly (poule 1MB, journées 1 à 5).
    final matches = [
      _match(
        code: '1MBA001',
        round: 1,
        date: DateTime(2026, 10, 4),
        homeKey: 'chevreuse',
        awayKey: _marly,
        venue: 'GYMNASE DES TROIS RIVIERES',
        score: const PoolMatchScore(home: 0, away: 3, sets: ['18-25']),
      ),
      _match(
        code: '1MBA009',
        round: 3,
        date: DateTime(2026, 11, 8),
        homeKey: _marly,
        awayKey: 'montigny',
        venue: 'GYMNASE DU CHAMP DES OISEAUX',
        score: const PoolMatchScore(home: 3, away: 0),
      ),
      _match(
        code: '1MBA005',
        round: 2,
        date: DateTime(2026, 10, 11),
        homeKey: 'viroflay',
        awayKey: _marly,
        venue: 'GAILLON',
        score: const PoolMatchScore(home: 3, away: 2),
      ),
      _match(
        code: '1MBA013',
        round: 4,
        date: DateTime(2026, 11, 22),
        homeKey: 'velizy',
        awayKey: _marly,
        score: const PoolMatchScore(home: 3, away: 0),
      ),
      _match(
        code: '1MBA017',
        round: 5,
        date: DateTime(2026, 11, 29),
        homeKey: _marly,
        awayKey: 'bois-d-arcy',
        venue: 'GYMNASE DU CHAMP DES OISEAUX',
      ),
      _match(
        code: '1MBX999',
        round: 9,
        date: null,
        homeKey: _marly,
        awayKey: 'perray',
        venue: 'GYMNASE ANNEXE',
      ),
      _match(
        code: '1MBA002',
        round: 1,
        date: DateTime(2026, 10, 3),
        homeKey: 'perray',
        awayKey: 'montigny',
      ),
    ];
    const standings = PoolStandings(
      myTeamKey: 'viroflay',
      rows: [PoolStandingRow(key: _marly, rank: 6, name: 'MARLY', points: 7)],
    );

    test('ordonne le parcours et calcule forme, bilans et salles', () {
      final season = buildPoolTeamSeason(
        standings: standings,
        matches: matches,
        teamKey: _marly,
      )!;
      expect(season.row?.rank, 6);
      expect(season.isMyTeam, isFalse);
      expect(season.played.map((m) => m.code), [
        '1MBA013',
        '1MBA009',
        '1MBA005',
        '1MBA001',
      ]);
      // Forme : 5 derniers chronologiques (ancien → récent).
      expect(season.form, [
        MatchOutcome.win,
        MatchOutcome.loss,
        MatchOutcome.win,
        MatchOutcome.loss,
      ]);
      expect(season.homeWon, 1);
      expect(season.homeLost, 0);
      expect(season.awayWon, 1);
      expect(season.awayLost, 2);
      expect(season.homeVenues, [
        'GYMNASE DU CHAMP DES OISEAUX',
        'GYMNASE ANNEXE',
      ]);
      expect(season.upcoming.map((m) => m.code), ['1MBA017', '1MBX999']);
      final mostRecent = season.played.first;
      expect(mostRecent.code, '1MBA013');
      expect(mostRecent.isHome, isFalse);
      expect(mostRecent.us, 0);
      final firstAway = season.played.last;
      expect(firstAway.code, '1MBA001');
      expect(firstAway.isHome, isFalse);
      expect(firstAway.us, 3);
      expect(firstAway.sets, ['25-18']);
    });

    test('garde les 5 derniers résultats seulement', () {
      final many = List.generate(
        7,
        (i) => _match(
          code: 'M$i',
          round: i + 1,
          date: DateTime(2026, 10, i + 1),
          homeKey: _marly,
          awayKey: 'x$i',
          score: PoolMatchScore(home: i.isEven ? 3 : 0, away: i.isEven ? 0 : 3),
        ),
      );
      final season = buildPoolTeamSeason(
        standings: null,
        matches: many,
        teamKey: _marly,
      )!;
      expect(season.form, [
        MatchOutcome.win,
        MatchOutcome.loss,
        MatchOutcome.win,
        MatchOutcome.loss,
        MatchOutcome.win,
      ]);
    });

    test('un nul compte dans homeDrawn et donne MatchOutcome.draw', () {
      final handMatches = [
        _match(
          code: 'H1',
          round: 1,
          date: DateTime(2026, 10, 3),
          homeKey: _marly,
          awayKey: 'a',
          score: const PoolMatchScore(home: 28, away: 28),
        ),
        _match(
          code: 'H2',
          round: 2,
          date: DateTime(2026, 10, 10),
          homeKey: 'b',
          awayKey: _marly,
          score: const PoolMatchScore(home: 20, away: 25),
        ),
        _match(
          code: 'H3',
          round: 3,
          date: DateTime(2026, 10, 17),
          homeKey: 'c',
          awayKey: _marly,
          score: const PoolMatchScore(home: 30, away: 30),
        ),
      ];
      final season = buildPoolTeamSeason(
        standings: null,
        matches: handMatches,
        teamKey: _marly,
        provider: FederationProvider.ffhb,
      )!;
      expect(season.homeDrawn, 1);
      expect(season.awayDrawn, 1);
      expect(season.homeWon, 0);
      expect(season.homeLost, 0);
      expect(season.awayWon, 1);
      expect(season.form, [
        MatchOutcome.draw,
        MatchOutcome.win,
        MatchOutcome.draw,
      ]);
      expect(season.played.last.isDraw, isTrue);
      expect(season.played.last.outcome, MatchOutcome.draw);
    });

    test('recentResults du classement prime sur les matchs', () {
      const recent = [
        MatchOutcome.loss,
        MatchOutcome.win,
        MatchOutcome.draw,
        MatchOutcome.loss,
        MatchOutcome.win,
      ];
      final season = buildPoolTeamSeason(
        standings: const PoolStandings(
          myTeamKey: _marly,
          rows: [
            PoolStandingRow(
              key: _marly,
              rank: 2,
              name: 'MARLY',
              recentResults: recent,
            ),
          ],
        ),
        matches: matches,
        teamKey: _marly,
        provider: FederationProvider.ffhb,
      )!;
      expect(season.form, recent);
    });

    test('un forfait n’est jamais un nul, même à scores égaux', () {
      final season = buildPoolTeamSeason(
        standings: null,
        matches: [
          _match(
            code: 'F1',
            round: 1,
            date: DateTime(2026, 10, 3),
            homeKey: _marly,
            awayKey: 'a',
            score: const PoolMatchScore(
              home: 10,
              away: 10,
              forfeitByAway: true,
            ),
          ),
          _match(
            code: 'F2',
            round: 2,
            date: DateTime(2026, 10, 10),
            homeKey: 'b',
            awayKey: _marly,
            score: const PoolMatchScore(
              home: 10,
              away: 10,
              forfeitByAway: true,
            ),
          ),
        ],
        teamKey: _marly,
        provider: FederationProvider.ffhb,
      )!;
      for (final match in season.played) {
        expect(match.forfeit, isTrue);
        expect(match.isDraw, isFalse);
        expect(match.outcome, isIn([MatchOutcome.win, MatchOutcome.loss]));
      }
      expect(season.homeDrawn + season.awayDrawn, 0);
    });

    test('équipe inconnue → null', () {
      expect(
        buildPoolTeamSeason(
          standings: standings,
          matches: matches,
          teamKey: 'zz',
        ),
        isNull,
      );
    });
  });

  group('hasPartialCalendar', () {
    final matches = [
      _match(
        code: 'H1',
        round: 1,
        date: DateTime(2026, 10, 3),
        homeKey: 'viroflay',
        awayKey: _marly,
        score: const PoolMatchScore(home: 30, away: 25),
      ),
    ];
    const standings = PoolStandings(myTeamKey: 'viroflay', rows: []);

    PoolTeamSeason? season(String teamKey, FederationProvider provider) =>
        buildPoolTeamSeason(
          standings: standings,
          matches: matches,
          teamKey: teamKey,
          provider: provider,
        );

    test('adversaire au hand : calendrier partiel', () {
      expect(
        season(_marly, FederationProvider.ffhb)!.hasPartialCalendar,
        isTrue,
      );
    });

    test('notre équipe au hand : calendrier complet', () {
      expect(
        season('viroflay', FederationProvider.ffhb)!.hasPartialCalendar,
        isFalse,
      );
    });

    test('adversaire au volley : calendrier complet de la poule', () {
      expect(
        season(_marly, FederationProvider.ffvb)!.hasPartialCalendar,
        isFalse,
      );
    });

    test('adversaire en ffr : calendrier complet de la poule', () {
      expect(
        season(_marly, FederationProvider.ffr)!.hasPartialCalendar,
        isFalse,
      );
    });
  });
}
