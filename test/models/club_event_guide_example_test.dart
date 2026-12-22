// ignore_for_file: subtype_of_sealed_class

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/models/club_event.dart';

/// Instantané minimal : seuls `id` et `data()` servent au modèle.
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

Map<String, dynamic> _baseEvent() => {
  'type': 'training',
  'title': 'Entraînement',
  'date': Timestamp.fromDate(DateTime.utc(2026, 12, 22)),
};

void main() {
  test('fromFirestore lit le marqueur d\'exemple du guide et le créateur', () {
    final event = ClubEvent.fromFirestore(
      clubId: 'c1',
      doc: _FakeDoc('e1', {
        ..._baseEvent(),
        'guideExample': true,
        'creatorId': 'u1',
      }),
    );
    expect(event.isGuideExample, isTrue);
    expect(event.creatorId, 'u1');
  });

  test('fromFirestore sans marqueur : événement ordinaire', () {
    final event = ClubEvent.fromFirestore(
      clubId: 'c1',
      doc: _FakeDoc('e1', _baseEvent()),
    );
    expect(event.isGuideExample, isFalse);
    expect(event.creatorId, isNull);
  });
}
