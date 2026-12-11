import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/models/match_lineup.dart';

// ignore_for_file: subtype_of_sealed_class

/// Instantané minimal : seuls `id` et `data()` servent aux modèles
/// (pas de fake Firestore dans les dépendances de dev).
class _FakeDoc implements DocumentSnapshot<Map<String, dynamic>> {
  _FakeDoc(this.id, this._data);

  @override
  final String id;
  final Map<String, dynamic>? _data;

  @override
  Map<String, dynamic>? data() => _data;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('fromFirestore ignore case hors 1..15 et valeur non-string', () {
    final doc = _FakeDoc('t', {
      'slots': {'1': 'a', '0': 'x', '16': 'y', 'abc': 'z', '2': 5, '3': ''},
      'liberoId': 'l',
      'sourceLineupId': 's',
      'sourceLineupName': 'Six de base',
    });
    final lineup = MatchLineup.fromFirestore(doc);
    expect(lineup.slots.zones, {1: 'a'});
    expect(lineup.slots.liberoId, 'l');
    expect(lineup.sourceLineupId, 's');
    expect(lineup.sourceLineupName, 'Six de base');
  });

  test('aller-retour lineupSlotsToFirestore -> lecture', () {
    const slots = LineupSlots(zones: {1: 'a', 4: 'b'}, liberoId: 'l');
    final data = lineupSlotsToFirestore(slots);
    expect(data, {
      'slots': {'1': 'a', '4': 'b'},
      'liberoId': 'l',
      'formation': null,
    });
    final saved = SavedLineup.fromFirestore(
      _FakeDoc('x', {...data, 'name': 'Six', 'nameKey': 'six'}),
    );
    expect(saved.id, 'x');
    expect(saved.name, 'Six');
    expect(saved.nameKey, 'six');
    expect(saved.slots, slots);
  });

  test('liberoId et formation null écrits explicitement', () {
    expect(lineupSlotsToFirestore(LineupSlots.empty), {
      'slots': <String, String>{},
      'liberoId': null,
      'formation': null,
    });
  });

  test('filledCount ne compte que les zones, memberIds inclut le libéro', () {
    const slots = LineupSlots(zones: {1: 'a', 4: 'b'}, liberoId: 'l');
    expect(slots.filledCount, 2);
    expect(slots.memberIds, {'a', 'b', 'l'});
  });

  test('copyWith et updatedAt', () {
    final copy = LineupSlots.empty.copyWith(zones: {2: 'a'}, liberoId: 'l');
    expect(copy.zones, {2: 'a'});
    expect(copy.copyWith(clearLibero: true).liberoId, isNull);
    final doc = _FakeDoc('y', {
      'name': 'N',
      'updatedAt': Timestamp.fromDate(DateTime(2026)),
    });
    expect(SavedLineup.fromFirestore(doc).updatedAt, DateTime(2026));
  });
}
