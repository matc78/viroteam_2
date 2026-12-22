import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/features/guide/providers/club_guide_anchors.dart';
import 'package:viro_team_v2/widgets/guide/viro_guide_target.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/widgets/common/viro_floating_icon_button.dart';
import 'package:viro_team_v2/widgets/common/viro_scaffold.dart';

/// Barre haute du planning du club : retour vers la fiche club + ouverture
/// de la synchro agenda.
class ClubPlanningAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  const ClubPlanningAppBar({super.key, required this.clubId});

  final String clubId;

  @override
  Size get preferredSize => Size.fromHeight(ViroSpacing.topBarHeight);

  @override
  Widget build(BuildContext context) {
    return ViroAppBar(
      fallbackRoute: AppRoutes.clubDetailPath(clubId),
      title: Text(AppCopy.planning.clubScreenTitle),
      actions: [
        // Icône distincte du « + » de création (FAB) : synchro agenda.
        IconButton(
          icon: ViroIcon(ViroIcons.calendarSync),
          tooltip: AppCopy.planning.syncCalendarTooltip,
          onPressed: () => context.push(AppRoutes.clubCalendarSyncPath(clubId)),
        ),
      ],
    );
  }
}

/// Boutons flottants du planning du club : retour au jour courant (hors du
/// jour sélectionné) et création d'événement (vue gestion).
class ClubPlanningFab extends StatelessWidget {
  const ClubPlanningFab({
    super.key,
    required this.clubId,
    required this.selectedDay,
    required this.canManage,
    required this.onSelectDay,
    this.clubColor,
  });

  final String clubId;
  final DateTime selectedDay;
  final bool canManage;
  final ValueChanged<DateTime> onSelectDay;
  final Color? clubColor;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!DateUtils.isSameDay(selectedDay, DateTime.now()))
          Padding(
            padding: const EdgeInsets.only(bottom: ViroSpacing.sm),
            child: ViroFloatingIconButton(
              icon: ViroIcons.today,
              tooltip: AppCopy.planning.goToTodayTooltip,
              foregroundColor: palette.readableAccent(
                clubColor ?? palette.accent,
              ),
              onPressed: () {
                final now = DateTime.now();
                onSelectDay(DateTime(now.year, now.month, now.day));
              },
            ),
          ),
        if (canManage)
          ViroGuideTarget(
            anchorId: ClubGuideAnchors.planningAdd,
            child: ViroFloatingActionButton(
              icon: ViroIcons.add,
              semanticLabel: AppCopy.planning.addEventTooltip,
              onPressed: () async {
                final iso = selectedDay.toIso8601String().split('T').first;
                // Retour d'une date (exemple du guide) : on affiche ce jour.
                final createdDay = await context.push<DateTime>(
                  AppRoutes.clubAddEventPath(clubId, date: iso),
                );
                if (createdDay != null) onSelectDay(createdDay);
              },
            ),
          ),
      ],
    );
  }
}
