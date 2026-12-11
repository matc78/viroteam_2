import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/constants/firestore_fields.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/models/match_lineup.dart';
import 'package:viro_team_v2/services/lineup/lineup_formations.dart';
import 'package:viro_team_v2/services/lineup/lineup_logic.dart';

void main() {
  group('lineupSportFor', () {
    test('reconnaît les sports collectifs, accents et tirets compris', () {
      expect(lineupSportFor('Volley-Ball'), LineupSport.volleyball);
      expect(lineupSportFor('football'), LineupSport.football);
      expect(lineupSportFor(' Rugby '), LineupSport.rugby);
      expect(lineupSportFor('Hand-ball'), LineupSport.handball);
      expect(lineupSportFor('basketball'), LineupSport.basketball);
    });

    test('null pour un sport individuel ou inconnu', () {
      expect(lineupSportFor('tennis'), isNull);
      expect(lineupSportFor('autre'), isNull);
      expect(lineupSportFor(null), isNull);
    });
  });

  group('formations', () {
    final formationSports = LineupSport.values.where(
      (sport) => sport != LineupSport.volleyball,
    );

    test('chaque sport à formation en propose au moins une', () {
      for (final sport in formationSports) {
        expect(lineupFormationsFor(sport), isNotEmpty, reason: sport.name);
      }
      expect(lineupFormationsFor(LineupSport.volleyball), isEmpty);
    });

    test('cases 1..N contiguës, positions dans le terrain, ids uniques', () {
      final ids = <String>{};
      for (final sport in formationSports) {
        for (final formation in lineupFormationsFor(sport)) {
          expect(ids.add(formation.id), isTrue, reason: formation.id);
          expect(formation.sport, sport);
          expect(
            formation.positions.map((p) => p.slot).toList(),
            List.generate(formation.slotCount, (i) => i + 1),
            reason: formation.id,
          );
          expect(formation.slotCount, lessThanOrEqualTo(lineupMaxSlotKey));
          for (final position in formation.positions) {
            expect(position.x, inInclusiveRange(0, 1));
            expect(position.y, inInclusiveRange(0, 1));
            expect(AppCopy.lineup.positionShortLabel(position), isNotEmpty);
          }
          expect(
            AppCopy.lineup.formationLabel(formation.id),
            isNot(formation.id),
            reason: 'libellé manquant pour ${formation.id}',
          );
        }
      }
    });

    test('la formation par défaut a l’effectif habituel du sport', () {
      for (final sport in formationSports) {
        expect(
          lineupFormationsFor(sport).first.slotCount,
          lineupStandardStarters(sport),
          reason: sport.name,
        );
      }
    });

    test('banc en tiroir au-delà de 8 titulaires seulement', () {
      expect(
        resolveLineupFormation(
          LineupSport.football,
          'foot11_433',
        )!.usesBenchDrawer,
        isTrue,
      );
      expect(
        resolveLineupFormation(LineupSport.rugby, 'rugby15')!.usesBenchDrawer,
        isTrue,
      );
      expect(
        resolveLineupFormation(
          LineupSport.football,
          'foot8_331',
        )!.usesBenchDrawer,
        isFalse,
      );
      expect(
        resolveLineupFormation(LineupSport.handball, null)!.usesBenchDrawer,
        isFalse,
      );
      expect(
        resolveLineupFormation(LineupSport.basketball, null)!.usesBenchDrawer,
        isFalse,
      );
    });

    test('formation inconnue ou absente → formation par défaut', () {
      expect(
        resolveLineupFormation(LineupSport.football, null)!.id,
        'foot11_433',
      );
      expect(
        resolveLineupFormation(LineupSport.rugby, 'inconnue')!.id,
        'rugby15',
      );
      expect(resolveLineupFormation(LineupSport.volleyball, null), isNull);
    });
  });

  group('LineupSlots et formation', () {
    test('lit jusqu’à 15 cases et la formation', () {
      final slots = LineupSlots.fromData({
        FirestoreFields.slots: {'1': 'a', '15': 'b', '16': 'c', '0': 'd'},
        FirestoreFields.formation: 'rugby15',
      });
      expect(slots.zones, {1: 'a', 15: 'b'});
      expect(slots.formationId, 'rugby15');
    });

    test('écrit la formation (null au volley)', () {
      expect(
        lineupSlotsToFirestore(
          const LineupSlots(zones: {1: 'a'}, formationId: 'hand7'),
        )[FirestoreFields.formation],
        'hand7',
      );
      expect(
        lineupSlotsToFirestore(LineupSlots.empty)[FirestoreFields.formation],
        isNull,
      );
    });

    test('un placement garde la formation', () {
      const start = LineupSlots(zones: {1: 'a'}, formationId: 'foot11_442');
      final next = placePlayer(start, 'b', const ZoneSpot(1));
      expect(next.formationId, 'foot11_442');
      expect(next.zones, {1: 'b'});
      expect(
        placePlayer(next, 'b', const BenchSpot()).formationId,
        'foot11_442',
      );
    });

    test('applyLineupFormation renvoie au banc les cases en trop', () {
      final applied = applyLineupFormation(
        const LineupSlots(zones: {1: 'a', 6: 'b', 9: 'c'}),
        formationId: 'foot8_331',
        slotCount: 8,
      );
      expect(applied.benched, 1);
      expect(
        applied.slots,
        const LineupSlots(zones: {1: 'a', 6: 'b'}, formationId: 'foot8_331'),
      );
    });
  });
}
