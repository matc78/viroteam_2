import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/features/club/utils/locker_scopes.dart';
import 'package:viro_team_v2/features/club/utils/locker_view.dart';
import 'package:viro_team_v2/models/locker_stats.dart';

void main() {
  LockerScope scope({
    bool card = true,
    bool lineups = false,
    LockerScopeKind kind = LockerScopeKind.playedTeam,
  }) => LockerScope(
        id: 't1',
        kind: kind,
        teamId: 't1',
        teamName: 'U15',
        showsCard: card,
        showsLineupTrophies: lineups,
      );

  LockerRankEntry entry(String id, num value, int? rank) =>
      LockerRankEntry(memberId: id, value: value, rank: rank);

  LockerPlayerStats player(String name, {int convoked = 5, int yes = 4}) =>
      LockerPlayerStats(
        person: LockerPerson(name: name),
        convoked: convoked,
        yes: yes,
        streak: 2,
        bestStreak: 6,
      );

  TeamLockerStats team({
    List<LockerRankEntry>? absences,
    List<LockerRankEntry>? presence,
  }) => TeamLockerStats(
        teamId: 't1',
        players: {'me': player('Moi'), 'b': player('Bob')},
        presence: presence ?? [entry('me', 80, 1), entry('b', 60, 2)],
        convocations: [entry('me', 5, 1)],
        streak: [entry('me', 6, 1)],
        absences: absences,
      );

  final staff = TeamLockerStaffStats(
    teamId: 't1',
    starts: [entry('me', 4, 1)],
    bench: [entry('b', 2, 1)],
  );

  List<LockerTrophyKey> keys(LockerView view) =>
      [for (final t in view.trophies) t.key];

  test('document vide : la vue est vide', () {
    final view = buildLockerView(
      scope: scope(),
      team: const TeamLockerStats(teamId: 't1'),
      meId: 'me',
    );
    expect(view.isEmpty, isTrue);
    expect(buildLockerView(scope: scope(), meId: 'me').isEmpty, isTrue);
  });

  test('deux classés : podium à deux lignes', () {
    final view = buildLockerView(scope: scope(), team: team(), meId: 'me');
    expect(view.podium!.key, LockerTrophyKey.presence);
    expect(view.podium!.rows.map((r) => r.name), ['Moi', 'Bob']);
    expect(view.podium!.rows.map((r) => r.value), [80, 60]);
  });

  test('joueur : pas de starts ni bench même avec le staff', () {
    final view = buildLockerView(
      scope: scope(lineups: false),
      team: team(),
      staff: staff,
      meId: 'me',
    );
    expect(keys(view), isNot(contains(LockerTrophyKey.starts)));
    expect(keys(view), isNot(contains(LockerTrophyKey.bench)));
  });

  test('coach : starts et bench présents, dans l\'ordre', () {
    final view = buildLockerView(
      scope: scope(lineups: true, kind: LockerScopeKind.coachedTeam),
      team: team(absences: [entry('b', 3, 1)]),
      staff: staff,
      meId: 'me',
    );
    expect(keys(view), [
      LockerTrophyKey.absences,
      LockerTrophyKey.starts,
      LockerTrophyKey.bench,
      LockerTrophyKey.convocations,
      LockerTrophyKey.streak,
    ]);
  });

  test('piquant coupé : pas de trophée absences', () {
    final view = buildLockerView(scope: scope(), team: team(), meId: 'me');
    expect(keys(view), isNot(contains(LockerTrophyKey.absences)));
  });

  test('fantôme coupé depuis la nuit : absences masquées malgré le document',
      () {
    final view = buildLockerView(
      scope: scope(),
      team: team(absences: [entry('b', 3, 1)]),
      meId: 'me',
      showsAbsences: false,
    );
    expect(keys(view), isNot(contains(LockerTrophyKey.absences)));
  });

  test('joueur-coach : carte sans rang, hors classement', () {
    final view = buildLockerView(
      scope: scope(lineups: true, kind: LockerScopeKind.coachedTeam),
      team: TeamLockerStats(
        teamId: 't1',
        players: {'me': player('Moi'), 'b': player('Bob')},
        presence: [entry('b', 60, 1)],
      ),
      meId: 'me',
    );
    final card = view.card!;
    expect(card.presencePercent, 80);
    expect(card.rank, isNull);
    expect(card.rankedCount, 1);
    expect(view.podium!.rows.map((r) => r.isMe), [false]);
  });

  test('isMe sur ma ligne seulement, nom manquant avec repli', () {
    final view = buildLockerView(
      scope: scope(),
      team: team(presence: [entry('me', 80, 1), entry('ghost', 50, 2)]),
      meId: 'me',
    );
    final rows = view.podium!.rows;
    expect(rows.map((r) => r.isMe), [true, false]);
    expect(rows[1].name, isNotEmpty);
  });

  test('carte : valeurs et rang ; absente si showsCard false', () {
    final view = buildLockerView(scope: scope(), team: team(), meId: 'me');
    final card = view.card!;
    expect(card.presencePercent, 80);
    expect(card.convoked, 5);
    expect(card.bestStreak, 6);
    expect(card.rank, 1);
    expect(card.rankedCount, 2);
    expect(
      buildLockerView(scope: scope(card: false), team: team(), meId: 'me').card,
      isNull,
    );
    expect(
      buildLockerView(scope: scope(), team: team(), meId: 'autre').card,
      isNull,
    );
  });

  test('club : podium équipes et pilier avec les noms de people', () {
    final view = buildLockerView(
      scope: scope(kind: LockerScopeKind.club, card: false),
      club: ClubLockerStats(
        teamNames: const {'t1': 'U15'},
        people: const {
          'me': ClubLockerPerson(person: LockerPerson(name: 'Moi'), teamName: 'U15'),
        },
        teamPresence: [entry('t1', 90, 1)],
        pillar: [entry('me', 95, 1)],
      ),
      meId: 'me',
    );
    expect(view.podium!.rows.single.name, 'U15');
    expect(keys(view), [LockerTrophyKey.pillar]);
    expect(view.trophies.single.rows.single.isMe, isTrue);
  });

  group('défi', () {
    LockerTrophy trophy(List<LockerRow> rows) =>
        LockerTrophy(key: LockerTrophyKey.presence, rows: rows);
    LockerRow row(String id, int value, int? rank) => LockerRow(
          id: id,
          name: id.toUpperCase(),
          value: value,
          rank: rank,
          isMe: id == 'me',
        );

    test('premier', () {
      final line = lockerChallengeLine(
        presence: trophy([row('me', 90, 1), row('a', 80, 2)]),
        meId: 'me',
      );
      expect(line, contains('leader'));
    });

    test('dernier', () {
      final line = lockerChallengeLine(
        presence: trophy([row('a', 90, 1), row('me', 50, 2)]),
        meId: 'me',
      );
      expect(line, contains('Dernier'));
      expect(line, contains('A'));
    });

    test('ex aequo', () {
      final line = lockerChallengeLine(
        presence: trophy([row('a', 90, 1), row('me', 90, 1)]),
        meId: 'me',
      );
      expect(line, contains('Ex aequo'));
      expect(line, contains('A'));
    });

    test('écart de 4 points', () {
      final line = lockerChallengeLine(
        presence: trophy([row('a', 90, 1), row('me', 86, 2), row('c', 70, 3)]),
        meId: 'me',
      );
      expect(line, 'A n’a que 4 points d’avance : ça se rattrape.');
    });

    test('non classé : chaîne vide', () {
      expect(
        lockerChallengeLine(
          presence: trophy([row('a', 90, 1), row('me', 10, null)]),
          meId: 'me',
        ),
        '',
      );
    });
  });
}
