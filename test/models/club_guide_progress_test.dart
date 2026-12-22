// ignore_for_file: subtype_of_sealed_class

import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/models/club_guide_progress.dart';
import 'package:viro_team_v2/services/guide/club_guide_flow.dart';

void main() {
  test('toMap / fromMap aller-retour pour chaque statut', () {
    for (final status in ClubGuideStatus.values) {
      final progress = ClubGuideProgress(
        status: status,
        step: ClubGuideStep.teamCode,
        teamId: 't1',
        startedAt: DateTime.utc(2026, 12, 21, 10),
        updatedAt: DateTime.utc(2026, 12, 21, 11),
      );
      final back = ClubGuideProgress.fromMap(progress.toMap());
      expect(back.status, status);
      expect(back.step, ClubGuideStep.teamCode);
      expect(back.teamId, 't1');
      expect(
        back.startedAt!.isAtSameMomentAs(DateTime.utc(2026, 12, 21, 10)),
        isTrue,
      );
    }
  });

  test('valeurs stockées en snake_case', () {
    const progress = ClubGuideProgress(
      status: ClubGuideStatus.inProgress,
      step: ClubGuideStep.cancelEvent,
    );
    expect(progress.toMap()['status'], 'in_progress');
    expect(progress.toMap()['step'], 'cancel_event');
  });

  test('statut inconnu → skipped, étape inconnue → home', () {
    final back = ClubGuideProgress.fromMap({'status': '??', 'step': '??'});
    expect(back.status, ClubGuideStatus.skipped);
    expect(back.step, ClubGuideStep.home);
  });

  test('sans guides → map vide ; avec guides → lu par club', () {
    expect(ClubGuideProgress.parseClubLaunch(null), isEmpty);
    final guides = ClubGuideProgress.parseClubLaunch({
      'clubLaunch': {
        'c1': {'status': 'completed', 'step': 'done'},
      },
    });
    expect(guides['c1']?.status, ClubGuideStatus.completed);
  });
}
