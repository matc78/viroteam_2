import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/features/guide/providers/club_guide_controller.dart';

/// `true` si le guide vise l'équipe (`clubId`, `teamId`) : étapes code
/// d'équipe et fédé, dont les boutons sont dans la carte de l'équipe.
final clubGuideTeamFocusProvider =
    Provider.family<bool, ({String clubId, String teamId})>((ref, key) {
      return ref.watch(
        clubGuideControllerProvider.select(
          (s) =>
              s != null &&
              s.clubId == key.clubId &&
              s.teamId == key.teamId &&
              (s.step == ClubGuideStep.teamCode ||
                  s.step == ClubGuideStep.federation),
        ),
      );
    });

/// Déplie [controller] après la frame si le guide vise la carte ([focused]).
void expandForClubGuide(
  ExpansibleController controller, {
  required bool focused,
  required bool Function() mounted,
}) {
  if (!focused || controller.isExpanded) return;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted() && !controller.isExpanded) controller.expand();
  });
}
