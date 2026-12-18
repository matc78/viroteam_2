import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/features/club/utils/locker_headliners.dart';
import 'package:viro_team_v2/features/club/utils/locker_view.dart';

void main() {
  LockerRow row(String id, {int? rank = 1}) =>
      LockerRow(id: id, name: id, value: 10, isMe: false, rank: rank);

  LockerTrophy trophy(LockerTrophyKey key, {String holder = 'h'}) =>
      LockerTrophy(key: key, rows: [row(holder)]);

  List<LockerTrophyKey> keys(List<LockerHeadliner> list) =>
      [for (final headliner in list) headliner.key];

  test('podium d\'abord, puis la liste, piquants après tous les autres', () {
    final view = LockerView(
      podium: trophy(LockerTrophyKey.presence),
      trophies: [
        trophy(LockerTrophyKey.absences),
        trophy(LockerTrophyKey.slowest),
        trophy(LockerTrophyKey.convocations),
        trophy(LockerTrophyKey.streak),
        trophy(LockerTrophyKey.quickest),
      ],
    );
    expect(keys(selectHeadliners(view)), [
      LockerTrophyKey.presence,
      LockerTrophyKey.convocations,
      LockerTrophyKey.streak,
      LockerTrophyKey.quickest,
      LockerTrophyKey.absences,
      LockerTrophyKey.slowest,
    ]);
  });

  test('piquants activés : ils complètent quand il manque des trophées', () {
    final view = LockerView(
      podium: trophy(LockerTrophyKey.presence),
      trophies: [
        trophy(LockerTrophyKey.absences),
        trophy(LockerTrophyKey.convocations),
      ],
    );
    expect(keys(selectHeadliners(view)), [
      LockerTrophyKey.presence,
      LockerTrophyKey.convocations,
      LockerTrophyKey.absences,
    ]);
  });

  test('saute « Rejoins la course », trophée vide et non classé', () {
    final view = LockerView(
      trophies: [
        const LockerTrophy(key: LockerTrophyKey.mostTime, rows: [], joinRace: true),
        const LockerTrophy(key: LockerTrophyKey.goldenFinger, rows: []),
        LockerTrophy(
          key: LockerTrophyKey.streak,
          rows: [row('unranked', rank: null)],
        ),
        LockerTrophy(
          key: LockerTrophyKey.quickest,
          rows: [row('unranked', rank: null), row('second', rank: 2)],
        ),
      ],
    );
    final headliners = selectHeadliners(view);
    expect(keys(headliners), [LockerTrophyKey.quickest]);
    expect(headliners.single.row.id, 'second');
  });

  test('ex aequo en tête : les lignes au rang du détenteur le rejoignent', () {
    final view = LockerView(
      trophies: [
        LockerTrophy(
          key: LockerTrophyKey.convocations,
          rows: [row('a'), row('b'), row('c'), row('d', rank: 4)],
        ),
        LockerTrophy(
          key: LockerTrophyKey.streak,
          rows: [row('solo'), row('next', rank: 2)],
        ),
      ],
    );
    final headliners = selectHeadliners(view);
    expect([for (final h in headliners.first.holders) h.id], ['a', 'b', 'c']);
    expect(headliners.first.isTie, isTrue);
    expect(headliners.last.isTie, isFalse);
    expect(headliners.last.holders.single.id, 'solo');
  });

  test('tous par défaut, max respecté', () {
    final view = LockerView(
      trophies: [
        for (final key in [
          LockerTrophyKey.presence,
          LockerTrophyKey.convocations,
          LockerTrophyKey.streak,
          LockerTrophyKey.quickest,
          LockerTrophyKey.goldenFinger,
        ])
          trophy(key),
      ],
    );
    expect(selectHeadliners(view).length, 5);
    expect(selectHeadliners(view, max: 2).length, 2);
  });

  test('périmètre Club : trophées tenus par une équipe marqués isTeam', () {
    final view = LockerView(
      podium: trophy(LockerTrophyKey.teamPresence, holder: 't1'),
      trophies: [
        trophy(LockerTrophyKey.teamWinStreak, holder: 't2'),
        trophy(LockerTrophyKey.tribe, holder: 't3'),
        trophy(LockerTrophyKey.pillar, holder: 'm1'),
      ],
    );
    final headliners = selectHeadliners(view);
    expect([for (final h in headliners) h.isTeam], [true, true, true, false]);
  });

  test('l\'équipe fantôme compte comme piquant', () {
    final view = LockerView(
      trophies: [
        trophy(LockerTrophyKey.teamAbsence, holder: 't9'),
        trophy(LockerTrophyKey.pillar, holder: 'm1'),
      ],
    );
    expect(keys(selectHeadliners(view)), [
      LockerTrophyKey.pillar,
      LockerTrophyKey.teamAbsence,
    ]);
  });
}
