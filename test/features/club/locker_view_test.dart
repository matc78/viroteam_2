import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/utils/locker_scopes.dart';
import 'package:viro_team_v2/features/club/utils/locker_trophy_display.dart';
import 'package:viro_team_v2/features/club/utils/locker_view.dart';
import 'package:viro_team_v2/models/locker_clicker.dart';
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

  LockerPlayerStats player(
    String name, {
    int convoked = 5,
    int yes = 4,
    LockerReactivity? reactivity,
  }) =>
      LockerPlayerStats(
        person: LockerPerson(name: name),
        convoked: convoked,
        yes: yes,
        streak: 2,
        bestStreak: 6,
        reactivity: reactivity,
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

  test('ordre des trophées', () {
    final view = buildLockerView(
      scope: scope(lineups: true, kind: LockerScopeKind.coachedTeam),
      team: TeamLockerStats(
        teamId: 't1',
        players: {'me': player('Moi'), 'b': player('Bob')},
        presence: [entry('me', 80, 1)],
        convocations: [entry('me', 5, 1)],
        streak: [entry('me', 6, 1)],
        absences: [entry('b', 3, 1)],
        quickest: [entry('me', 600, 1)],
        slowest: [entry('b', 9000, 1)],
        mostTime: [entry('me', 3600, 1), entry('b', 60, 2)],
        mostOpens: [entry('b', 12, 1), entry('me', 4, 2)],
        usageOptedCount: 2,
      ),
      staff: staff,
      meId: 'me',
      clickerRecords: const [],
    );
    expect(keys(view), [
      LockerTrophyKey.absences,
      LockerTrophyKey.slowest,
      LockerTrophyKey.starts,
      LockerTrophyKey.bench,
      LockerTrophyKey.quickest,
      LockerTrophyKey.convocations,
      LockerTrophyKey.streak,
      LockerTrophyKey.mostTime,
      LockerTrophyKey.mostOpens,
      LockerTrophyKey.goldenFinger,
    ]);
  });

  test('piquant coupé : éclair à 3 lignes, pas de retardataire', () {
    final view = buildLockerView(
      scope: scope(),
      team: TeamLockerStats(
        teamId: 't1',
        players: {
          'me': player(
            'Moi',
            reactivity: const LockerReactivity(
              medianDelaySec: 60,
              avgLeadSec: 3600,
              unanswered: 2,
            ),
          ),
        },
        quickest: [
          entry('me', 60, 1),
          entry('b', 120, 2),
          entry('c', 180, 3),
          entry('d', 240, 4),
          entry('e', 300, null),
        ],
        slowest: [entry('d', 240, 1)],
      ),
      meId: 'me',
      spicy: false,
    );
    expect(keys(view), isNot(contains(LockerTrophyKey.slowest)));
    final quickest = view.trophies.singleWhere(
      (t) => t.key == LockerTrophyKey.quickest,
    );
    expect(quickest.rows.map((r) => r.id), ['me', 'b', 'c']);
    expect(quickest.rows.first.leadSec, 3600);
    expect(quickest.rows.first.unanswered, isNull);
  });

  test('piquant activé : éclair complet et retardataire avec sans réponse', () {
    final view = buildLockerView(
      scope: scope(),
      team: TeamLockerStats(
        teamId: 't1',
        players: {
          'b': player(
            'Bob',
            reactivity: const LockerReactivity(
              medianDelaySec: 9000,
              unanswered: 2,
            ),
          ),
        },
        quickest: [
          for (final id in ['a', 'b', 'c', 'd']) entry(id, 1, 1),
        ],
        slowest: [entry('b', 9000, 1)],
      ),
      meId: 'me',
    );
    final quickest = view.trophies.singleWhere(
      (t) => t.key == LockerTrophyKey.quickest,
    );
    expect(quickest.rows, hasLength(4));
    final slowest = view.trophies.singleWhere(
      (t) => t.key == LockerTrophyKey.slowest,
    );
    expect(slowest.rows.single.unanswered, 2);
  });

  group('usage', () {
    TeamLockerStats usageTeam(int opted) => TeamLockerStats(
      teamId: 't1',
      players: {'me': player('Moi')},
      mostTime: [entry('me', 3600, 1)],
      mostOpens: [entry('me', 4, 1)],
      usageOptedCount: opted,
    );

    test('moins de 2 ayant opté : trophées d\'usage en joinRace', () {
      final view = buildLockerView(
        scope: scope(),
        team: usageTeam(1),
        meId: 'me',
        canJoinUsageRace: true,
      );
      final usage = view.trophies
          .where((t) => lockerUsageTrophyKeys.contains(t.key))
          .toList();
      expect(usage.map((t) => t.key), [
        LockerTrophyKey.mostTime,
        LockerTrophyKey.mostOpens,
      ]);
      expect(usage.every((t) => t.joinRace && t.rows.isEmpty), isTrue);
    });

    test('moins de 15 ans : pas de joinRace, classement en lecture', () {
      final hidden = buildLockerView(
        scope: scope(),
        team: usageTeam(1),
        meId: 'me',
      );
      expect(keys(hidden), isNot(contains(LockerTrophyKey.mostTime)));
      expect(keys(hidden), isNot(contains(LockerTrophyKey.mostOpens)));

      final readOnly = buildLockerView(
        scope: scope(),
        team: usageTeam(2),
        meId: 'me',
      );
      final mostTime = readOnly.trophies.singleWhere(
        (t) => t.key == LockerTrophyKey.mostTime,
      );
      expect(mostTime.joinRace, isFalse);
      expect(mostTime.rows.single.value, 3600);
    });
  });

  group('doigt d\'or', () {
    test('doigt d\'or présent même sans record', () {
      final view = buildLockerView(
        scope: scope(),
        team: team(),
        meId: 'me',
        clickerRecords: const [],
      );
      final golden = view.trophies.singleWhere(
        (t) => t.key == LockerTrophyKey.goldenFinger,
      );
      expect(golden.rows, isEmpty);
      expect(golden.joinRace, isFalse);
    });

    test('records : lignes classées, ma ligne surlignée', () {
      final view = buildLockerView(
        scope: scope(),
        team: team(),
        meId: 'me',
        clickerRecords: const [
          LockerClickerRecordEntry(
            memberId: 'b',
            best: 92,
            person: LockerPerson(name: 'Bob'),
            rank: 1,
          ),
          LockerClickerRecordEntry(
            memberId: 'me',
            best: 80,
            person: LockerPerson(name: ''),
            rank: 2,
          ),
        ],
      );
      final golden = view.trophies.singleWhere(
        (t) => t.key == LockerTrophyKey.goldenFinger,
      );
      expect(golden.rows.map((r) => r.value), [92, 80]);
      expect(golden.rows.map((r) => r.isMe), [false, true]);
      expect(golden.rows[1].name, isNotEmpty);
    });

    test('records inconnus (chargement) : pas de doigt d\'or', () {
      final view = buildLockerView(scope: scope(), team: team(), meId: 'me');
      expect(keys(view), isNot(contains(LockerTrophyKey.goldenFinger)));
    });
  });

  group('textes', () {
    final copy = AppCopy.clubLocker;

    test('leadValue : 2 j 4 h / 5 h 20 / 12 min', () {
      expect(
        copy.leadValue(const Duration(days: 2, hours: 4, minutes: 10)),
        '2 j 4 h',
      );
      expect(copy.leadValue(const Duration(hours: 5, minutes: 20)), '5 h 20');
      expect(
        copy.leadValue(const Duration(minutes: 12, seconds: 40)),
        '12 min',
      );
      expect(copy.leadValue(const Duration(hours: 5, minutes: 5)), '5 h 05');
      expect(copy.leadValue(const Duration(days: 3)), '3 j');
    });

    test('moins d’une minute : « < 1 min »', () {
      expect(copy.leadValue(const Duration(seconds: 40)), '< 1 min');
      expect(copy.leadValue(Duration.zero), '< 1 min');
      expect(copy.timeValue(30), '< 1 min');
      expect(copy.timeValue(0), '< 1 min');
    });

    test('éclair : délai de réponse, « < 1 min », jamais « sans réponse »', () {
      const row = LockerRow(
        id: 'me',
        name: 'Moi',
        value: 30,
        isMe: true,
        rank: 1,
        unanswered: 3,
      );
      expect(
        LockerTrophyDisplay.rowValue(LockerTrophyKey.quickest, row),
        '< 1 min',
      );
    });

    test('barre : l’éclair a le plus rapide plein, le retardataire le plus lent',
        () {
      expect(
        LockerTrophyDisplay.barFractionFor(LockerTrophyKey.quickest, 100, [
          100,
          400,
        ]),
        1,
      );
      expect(
        LockerTrophyDisplay.barFractionFor(LockerTrophyKey.quickest, 400, [
          100,
          400,
        ]),
        0.25,
      );
      expect(
        LockerTrophyDisplay.barFractionFor(LockerTrophyKey.slowest, 100, [
          100,
          400,
        ]),
        0.25,
      );
      expect(
        LockerTrophyDisplay.barFractionFor(LockerTrophyKey.slowest, 400, [
          100,
          400,
        ]),
        1,
      );
    });

    test('timeValue : 14 h 20', () {
      expect(copy.timeValue(14 * 3600 + 20 * 60 + 30), '14 h 20');
      expect(copy.timeValue(45 * 60), '45 min');
    });

    test('valeur de ligne : délai de réponse, sans réponse du retardataire',
        () {
      const row = LockerRow(
        id: 'me',
        name: 'Moi',
        value: 14 * 60,
        isMe: true,
        rank: 1,
        leadSec: 2 * 86400 + 4 * 3600,
        unanswered: 3,
      );
      expect(
        LockerTrophyDisplay.rowValue(LockerTrophyKey.quickest, row),
        '14 min',
      );
      expect(
        LockerTrophyDisplay.rowValue(LockerTrophyKey.slowest, row),
        '3 sans réponse',
      );
      expect(
        LockerTrophyDisplay.rowValue(
          LockerTrophyKey.slowest,
          const LockerRow(
            id: 'b',
            name: 'B',
            value: 2 * 86400,
            isMe: false,
            rank: 2,
          ),
        ),
        '2 j de délai',
      );
      expect(
        copy.cardLead(copy.leadValue(const Duration(days: 2, hours: 4))),
        'Tu réponds en moyenne 2 j 4 h avant l’événement',
      );
      expect(
        copy.cardDelay(copy.leadValue(const Duration(minutes: 14))),
        'Tu réponds en 14 min après la convoc',
      );
    });
  });

  test('piquant coupé : pas de trophée absences', () {
    final view = buildLockerView(scope: scope(), team: team(), meId: 'me');
    expect(keys(view), isNot(contains(LockerTrophyKey.absences)));
  });

  test('piquant coupé : coach sans roi du banc, titulaires gardés', () {
    final view = buildLockerView(
      scope: scope(lineups: true, kind: LockerScopeKind.coachedTeam),
      team: team(),
      staff: staff,
      meId: 'me',
      spicy: false,
    );
    expect(keys(view), contains(LockerTrophyKey.starts));
    expect(keys(view), isNot(contains(LockerTrophyKey.bench)));
  });

  test('fantôme coupé depuis la nuit : absences masquées malgré le document',
      () {
    final view = buildLockerView(
      scope: scope(),
      team: team(absences: [entry('b', 3, 1)]),
      meId: 'me',
      spicy: false,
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

  test('carte : avance moyenne de mes réponses', () {
    final view = buildLockerView(
      scope: scope(),
      team: TeamLockerStats(
        teamId: 't1',
        players: {
          'me': player(
            'Moi',
            reactivity: const LockerReactivity(avgLeadSec: 7200),
          ),
        },
      ),
      meId: 'me',
    );
    expect(view.card!.avgLeadSec, 7200);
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
