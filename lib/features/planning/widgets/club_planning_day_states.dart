import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/widgets/common/section_shimmer.dart';
import 'package:viro_team_v2/widgets/common/viro_empty_error_state.dart';
import 'package:viro_team_v2/widgets/common/viro_refresh_indicator.dart';

/// Liste de chargement du planning (shimmer).
class ClubPlanningLoadingList extends StatelessWidget {
  const ClubPlanningLoadingList({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: ViroRefreshIndicator.scrollPhysics,
      padding: const EdgeInsets.all(ViroSpacing.screenHorizontal),
      children: const [SectionShimmer(itemCount: 3)],
    );
  }
}

/// Liste d'erreur du planning, avec bouton de relance du stream affiché.
class ClubPlanningErrorList extends StatelessWidget {
  const ClubPlanningErrorList({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: ViroRefreshIndicator.scrollPhysics,
      children: [
        SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.35,
          child: ViroErrorState(
            message: AppCopy.planning.loadPlanningError,
            onRetry: onRetry,
          ),
        ),
      ],
    );
  }
}

/// Vue jour vide ; si [nextEventDay] est connu, bouton pour y sauter.
class ClubPlanningEmptyDayList extends StatelessWidget {
  const ClubPlanningEmptyDayList({
    super.key,
    required this.message,
    required this.onSelectDay,
    this.nextEventDay,
  });

  final String message;
  final DateTime? nextEventDay;
  final ValueChanged<DateTime> onSelectDay;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: ViroRefreshIndicator.scrollPhysics,
      children: [
        SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.4,
          child: ViroEmptyState(
            icon: ViroIcons.calendar,
            message: message,
            actionLabel:
                nextEventDay != null ? AppCopy.planning.goToNextEvent : null,
            onAction:
                nextEventDay != null ? () => onSelectDay(nextEventDay!) : null,
          ),
        ),
      ],
    );
  }
}
