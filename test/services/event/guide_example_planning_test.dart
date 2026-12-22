import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/services/event/guide_example_visibility.dart';

ClubEvent _event({bool canceled = false, bool example = false}) => ClubEvent(
  id: 'e1',
  clubId: 'c1',
  type: 'training',
  title: 'Entraînement',
  date: DateTime(2026, 12, 23),
  canceled: canceled,
  isGuideExample: example,
  creatorId: 'u1',
);

void main() {
  setUp(() => GuideExampleVisibility.currentUid = () => 'u1');
  tearDown(GuideExampleVisibility.reset);

  test('planning : un événement annulé disparaît', () {
    expect(GuideExampleVisibility.isShownInPlanning(_event()), isTrue);
    expect(
      GuideExampleVisibility.isShownInPlanning(_event(canceled: true)),
      isFalse,
    );
  });

  test('planning : l\'exemple annulé reste visible chez son créateur', () {
    expect(
      GuideExampleVisibility.isShownInPlanning(
        _event(canceled: true, example: true),
      ),
      isTrue,
    );
    GuideExampleVisibility.currentUid = () => 'u2';
    expect(
      GuideExampleVisibility.isShownInPlanning(
        _event(canceled: true, example: true),
      ),
      isFalse,
    );
  });
}
