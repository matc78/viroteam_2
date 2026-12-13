import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/home/widgets/planning_day_section_header.dart';
import 'package:viro_team_v2/features/planning/utils/planning_calendar_range.dart';
import 'package:viro_team_v2/features/planning/widgets/planning_month_grid.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/widgets/common/section_shimmer.dart';
import 'package:viro_team_v2/widgets/common/viro_empty_error_state.dart';
import 'package:viro_team_v2/widgets/common/viro_refresh_indicator.dart';

/// Vue mois du planning du club : grille (pastilles dès que la période est
/// chargée), légende, puis les événements du jour sélectionné.
class ClubPlanningMonthView extends StatelessWidget {
  const ClubPlanningMonthView({
    super.key,
    required this.eventsAsync,
    required this.selectedDay,
    required this.buildEventTile,
    required this.accentColor,
    required this.canManage,
    required this.onSelectDay,
    required this.onRetry,
  });

  final AsyncValue<List<ClubEvent>> eventsAsync;
  final DateTime selectedDay;
  final Widget Function(ClubEvent event) buildEventTile;
  final Color? accentColor;
  final bool canManage;
  final ValueChanged<DateTime> onSelectDay;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final eventsByDay =
        groupPlanningEventsByDay(eventsAsync.value ?? const []);
    final dayEvents = eventsByDay[planningDateOnly(selectedDay)] ?? const [];

    final Widget dayContent;
    if (!eventsAsync.hasValue && eventsAsync.hasError) {
      dayContent = SizedBox(
        height: 220,
        child: ViroErrorState(onRetry: onRetry),
      );
    } else if (!eventsAsync.hasValue) {
      dayContent = const SectionShimmer(itemCount: 1);
    } else if (dayEvents.isEmpty) {
      dayContent = Text(
        canManage ? AppCopy.planning.emptyDayAdmin : AppCopy.planning.emptyDay,
        style: Theme.of(context)
            .textTheme
            .bodyMedium
            ?.copyWith(color: context.viroPalette.textSecondary),
      );
    } else {
      dayContent = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final event in dayEvents)
            Padding(
              padding: const EdgeInsets.only(bottom: ViroSpacing.sm),
              child: buildEventTile(event),
            ),
        ],
      );
    }

    return ListView(
      physics: ViroRefreshIndicator.scrollPhysics,
      padding: const EdgeInsets.only(
        top: ViroSpacing.sm,
        bottom: ViroSpacing.xl,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: ViroSpacing.sm,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: context.viroPalette.surfaceCard,
              borderRadius: BorderRadius.circular(ViroSpacing.cardRadius),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: ViroSpacing.sm),
              child: PlanningMonthGrid(
                month: selectedDay,
                selectedDay: selectedDay,
                eventsByDay: eventsByDay,
                onDaySelected: onSelectDay,
                accentColor: accentColor,
              ),
            ),
          ),
        ),
        const SizedBox(height: ViroSpacing.lg),
        const PlanningEventTypeLegend(),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: ViroSpacing.screenHorizontal,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PlanningDaySectionHeader(
                day: selectedDay,
                accentColor: accentColor,
              ),
              dayContent,
            ],
          ),
        ),
      ],
    );
  }
}

