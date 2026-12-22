import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/services/event/guide_example_visibility.dart';

ClubEvent _event({bool example = false, String? creatorId}) => ClubEvent(
  id: 'e1',
  clubId: 'c1',
  type: EventTypes.training,
  title: 'Entraînement',
  date: DateTime(2026, 12, 22),
  creatorId: creatorId,
  isGuideExample: example,
);

void main() {
  test('l\'exemple du guide reste visible de son créateur', () {
    final event = _event(example: true, creatorId: 'u1');
    expect(isHiddenGuideExample(event, viewerUid: 'u1'), isFalse);
  });

  test('l\'exemple du guide est masqué aux autres comptes', () {
    final event = _event(example: true, creatorId: 'u1');
    expect(isHiddenGuideExample(event, viewerUid: 'u2'), isTrue);
    expect(isHiddenGuideExample(event, viewerUid: null), isTrue);
  });

  test('un événement ordinaire n\'est jamais masqué', () {
    final event = _event(creatorId: 'u1');
    expect(isHiddenGuideExample(event, viewerUid: 'u2'), isFalse);
    expect(isHiddenGuideExample(event, viewerUid: null), isFalse);
  });

  test('isHiddenForCurrentViewer lit l\'uid courant injecté', () {
    final event = _event(example: true, creatorId: 'u1');
    GuideExampleVisibility.currentUid = () => 'u2';
    addTearDown(GuideExampleVisibility.reset);
    expect(GuideExampleVisibility.isHiddenForCurrentViewer(event), isTrue);
    GuideExampleVisibility.currentUid = () => 'u1';
    expect(GuideExampleVisibility.isHiddenForCurrentViewer(event), isFalse);
  });
}
