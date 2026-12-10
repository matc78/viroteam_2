import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/match_lineup.dart';
import 'package:viro_team_v2/services/lineup/lineup_logic.dart';

ClubEvent _testEvent() => ClubEvent(
  id: 'event1',
  clubId: 'club1',
  type: EventTypes.match,
  title: 'Match',
  date: DateTime(2026, 12, 9),
  teamMemberIds: const ['a', 'b', 'c', 'd', 'e'],
  excludedMemberIds: const ['e'],
  rsvp: const {'a': 'yes', 'b': 'maybe', 'd': 'no'},
);

void main() {
  final event = _testEvent();

  group('lineupPlayerStatus', () {
    test('statuts selon convocation et RSVP', () {
      expect(lineupPlayerStatus(event, 'a'), LineupPlayerStatus.present);
      expect(lineupPlayerStatus(event, 'b'), LineupPlayerStatus.maybe);
      expect(lineupPlayerStatus(event, 'c'), LineupPlayerStatus.unanswered);
      expect(lineupPlayerStatus(event, 'd'), LineupPlayerStatus.absent);
      expect(lineupPlayerStatus(event, 'e'), LineupPlayerStatus.notConvoked);
      expect(lineupPlayerStatus(event, 'z'), LineupPlayerStatus.notConvoked);
    });
  });

  group('lineupBenchIds', () {
    test('convoqués non placés, triés present → maybe → unanswered → absent', () {
      final placed = const LineupSlots(zones: {1: 'a'});
      expect(lineupBenchIds(event, placed), ['b', 'c', 'd']);
    });
  });

  group('placePlayer', () {
    test('banc → case vide', () {
      final result = placePlayer(
        LineupSlots.empty,
        'a',
        const ZoneSpot(1),
      );
      expect(result, const LineupSlots(zones: {1: 'a'}));
    });

    test('banc → case occupée : l\'occupant revient au banc', () {
      final slots = const LineupSlots(zones: {1: 'b'});
      final result = placePlayer(slots, 'a', const ZoneSpot(1));
      expect(result, const LineupSlots(zones: {1: 'a'}));
      expect(result.memberIds.contains('b'), isFalse);
    });

    test('case → case occupée : échange', () {
      final slots = const LineupSlots(zones: {1: 'a', 2: 'b'});
      final result = placePlayer(slots, 'a', const ZoneSpot(2));
      expect(result, const LineupSlots(zones: {1: 'b', 2: 'a'}));
    });

    test('case → banc', () {
      final slots = const LineupSlots(zones: {1: 'a'});
      final result = placePlayer(slots, 'a', const BenchSpot());
      expect(result, LineupSlots.empty);
    });

    test('joueur en zone 4 déposé en libéro n\'est plus en zone 4', () {
      final slots = const LineupSlots(zones: {4: 'a'});
      final result = placePlayer(slots, 'a', const LiberoSpot());
      expect(result.zones.containsKey(4), isFalse);
      expect(result.liberoId, 'a');
    });
  });

  group('loadSavedLineup', () {
    test('garde a et d, retire e et z (emptied == 2)', () {
      final saved = SavedLineup(
        id: 'saved1',
        name: 'Six de base',
        nameKey: 'six de base',
        slots: const LineupSlots(
          zones: {1: 'a', 2: 'd', 3: 'e', 4: 'z'},
        ),
      );
      final loaded = loadSavedLineup(saved, event);
      expect(loaded.slots, const LineupSlots(zones: {1: 'a', 2: 'd'}));
      expect(loaded.emptied, 2);
    });
  });

  group('lineupWarnings', () {
    test('unavailable et unconfirmed', () {
      final slots = const LineupSlots(
        zones: {1: 'a', 2: 'b', 3: 'c', 4: 'd', 5: 'e'},
      );
      final warnings = lineupWarnings(slots, event);
      expect(warnings.unavailable, 2);
      expect(warnings.unconfirmed, 2);
    });
  });

  group('lineupNameKey', () {
    test('normalise casse et espaces', () {
      expect(lineupNameKey('  Six  de Base '), 'six de base');
    });
  });

  group('isVolleyballSport', () {
    test('accepte Volleyball / volleyball / Volley-Ball', () {
      expect(isVolleyballSport('Volleyball'), isTrue);
      expect(isVolleyballSport('volleyball'), isTrue);
      expect(isVolleyballSport(' Volley-Ball '), isTrue);
      expect(isVolleyballSport('Football'), isFalse);
      expect(isVolleyballSport(''), isFalse);
    });
  });

  group('benchDisplayNameParts', () {
    test('prénom + nom renseignés', () {
      expect(
        benchDisplayNameParts(
          firstName: 'Matia',
          lastName: 'Cilly',
          fallbackFirstName: '?',
        ),
        (firstName: 'Matia', lastName: 'Cilly'),
      );
    });

    test('nom seul → pas de double via displayName', () {
      expect(
        benchDisplayNameParts(
          firstName: null,
          lastName: 'Dupont',
          displayName: 'Dupont',
          fallbackFirstName: '?',
        ),
        (firstName: '', lastName: 'Dupont'),
      );
    });

    test('displayName seul → découpe prénom / reste', () {
      expect(
        benchDisplayNameParts(
          firstName: null,
          lastName: null,
          displayName: 'Jean Dupont',
          fallbackFirstName: '?',
        ),
        (firstName: 'Jean', lastName: 'Dupont'),
      );
    });

    test('tout vide → fallback', () {
      expect(
        benchDisplayNameParts(fallbackFirstName: '?'),
        (firstName: '?', lastName: ''),
      );
    });
  });

  group('formatBenchDisplayName', () {
    // 1 caractère = 10 px pour les tests.
    double measure(String text) => text.length * 10.0;

    test('largeur suffisante → prénom + nom complets', () {
      expect(
        formatBenchDisplayName(
          firstName: 'Matia',
          lastName: 'Cilly',
          maxWidth: 200,
          measureWidth: measure,
        ),
        'Matia Cilly',
      );
    });

    test('largeur limitée → prénom + préfixe du nom + point', () {
      // « Matia Cilly » = 11 chars = 110 px ; « Matia Cil. » = 10 = 100.
      expect(
        formatBenchDisplayName(
          firstName: 'Matia',
          lastName: 'Cilly',
          maxWidth: 100,
          measureWidth: measure,
        ),
        'Matia Cil.',
      );
    });

    test('sans nom → prénom seul', () {
      expect(
        formatBenchDisplayName(
          firstName: 'Matia',
          lastName: '',
          maxWidth: 200,
          measureWidth: measure,
        ),
        'Matia',
      );
    });

    test('prénom trop long → ellipsis', () {
      expect(
        formatBenchDisplayName(
          firstName: 'Christopher',
          lastName: '',
          maxWidth: 50,
          measureWidth: measure,
        ),
        'Chri…',
      );
    });
  });
}
