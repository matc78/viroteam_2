import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/features/planning/widgets/planning_day_picker.dart';
import 'package:viro_team_v2/widgets/common/section_shimmer.dart';

/// Placeholder du bandeau de jours (même hauteur que [PlanningDayPicker]).
class PlanningDayPickerShimmer extends StatelessWidget {
  const PlanningDayPickerShimmer({super.key});

  static const double _height = 100;

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: _height,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topCenter,
          maxHeight: double.infinity,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: ViroSpacing.screenHorizontal,
            ),
            child: SectionShimmer(itemCount: 1),
          ),
        ),
      ),
    );
  }
}
