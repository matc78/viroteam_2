import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/guide/providers/club_guide_controller.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/utils/viro_snackbar.dart';

/// Portée d'une action de cycle de vie : l'événement seul ou toute la série.
enum PlanningEventLifecycleScope { single, series }

/// Demande la portée de l'action : confirmation simple pour un événement
/// isolé, choix « cette occurrence / toute la série » pour une série.
Future<PlanningEventLifecycleScope?> showPlanningEventLifecycleScopeDialog({
  required BuildContext context,
  required bool isRecurringSeries,
  required String singleTitle,
  required String singleBody,
  required String seriesTitle,
  required String seriesBody,
  required String confirmLabel,
}) async {
  if (!isRecurringSeries) {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(singleTitle),
        content: Text(singleBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppCopy.common.no),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return confirm == true ? PlanningEventLifecycleScope.single : null;
  }

  return showDialog<PlanningEventLifecycleScope>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(seriesTitle),
      content: Text(seriesBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(AppCopy.common.back),
        ),
        TextButton(
          onPressed: () =>
              Navigator.pop(ctx, PlanningEventLifecycleScope.single),
          child: Text(AppCopy.planning.thisEventOnly),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.pop(ctx, PlanningEventLifecycleScope.series),
          child: Text(AppCopy.planning.wholeSeries),
        ),
      ],
    ),
  );
}

/// Annule l'événement (ou toute la série), referme la feuille puis notifie
/// [onCanceled] à l'écran parent.
Future<void> cancelPlanningEvent({
  required BuildContext context,
  required WidgetRef ref,
  required String clubId,
  required ClubEvent event,
  required VoidCallback onCanceled,
}) async {
  // Exemple du guide : pas de confirmation (l'overlay couvrirait le dialogue).
  final scope = event.isGuideExample
      ? PlanningEventLifecycleScope.single
      : await showPlanningEventLifecycleScopeDialog(
          context: context,
          isRecurringSeries: event.isRecurringSeries,
          singleTitle: AppCopy.planning.cancelEventTitle,
          singleBody: AppCopy.planning.cancelEventBody,
          seriesTitle: AppCopy.planning.cancelSeriesTitle,
          seriesBody: AppCopy.planning.cancelSeriesBody,
          confirmLabel: AppCopy.common.cancel,
        );
  if (scope == null || !context.mounted) return;

  final service = ref.read(eventServiceProvider);
  try {
    if (scope == PlanningEventLifecycleScope.series) {
      final count = await service.cancelEventSeries(
        clubId: clubId,
        seriesId: event.seriesId!,
        title: event.title,
      );
      if (!context.mounted) return;
      Navigator.pop(context);
      onCanceled();
      ViroSnackBar.show(context, AppCopy.planning.eventsCancelled(count));
      return;
    }

    await service.cancelEvent(
      clubId: clubId,
      eventId: event.id,
      title: event.title,
      guideExample: event.isGuideExample,
    );
    if (!context.mounted) return;
    Navigator.pop(context);
    onCanceled();
    ViroSnackBar.show(context, AppCopy.planning.eventCancelled);
    if (event.isGuideExample) {
      unawaited(
        ref
            .read(clubGuideControllerProvider.notifier)
            .reportAction(ClubGuideAction.exampleEventCanceled),
      );
    }
  } catch (_) {
    if (!context.mounted) return;
    ViroSnackBar.show(context, AppCopy.planning.eventCancelFailed);
  }
}

/// Supprime l'événement (ou toute la série), referme la feuille puis notifie
/// [onCanceled] à l'écran parent.
Future<void> deletePlanningEvent({
  required BuildContext context,
  required WidgetRef ref,
  required String clubId,
  required ClubEvent event,
  required VoidCallback onCanceled,
}) async {
  // Exemple du guide : pas de confirmation (l'overlay couvrirait le dialogue).
  final scope = event.isGuideExample
      ? PlanningEventLifecycleScope.single
      : await showPlanningEventLifecycleScopeDialog(
          context: context,
          isRecurringSeries: event.isRecurringSeries,
          singleTitle: AppCopy.planning.deleteEventTitle,
          singleBody: AppCopy.planning.deleteEventBody,
          seriesTitle: AppCopy.planning.deleteSeriesTitle,
          seriesBody: AppCopy.planning.deleteSeriesBody,
          confirmLabel: AppCopy.planning.deleteEventConfirm,
        );
  if (scope == null || !context.mounted) return;

  final service = ref.read(eventServiceProvider);
  try {
    if (scope == PlanningEventLifecycleScope.series) {
      final count = await service.deleteEventSeries(
        clubId: clubId,
        seriesId: event.seriesId!,
        title: event.title,
      );
      if (!context.mounted) return;
      Navigator.pop(context);
      onCanceled();
      ViroSnackBar.show(context, AppCopy.planning.eventsDeleted(count));
      return;
    }

    await service.deleteEvent(
      clubId: clubId,
      eventId: event.id,
      title: event.title,
      guideExample: event.isGuideExample,
    );
    if (!context.mounted) return;
    Navigator.pop(context);
    onCanceled();
    ViroSnackBar.show(context, AppCopy.planning.eventDeleted);
    if (event.isGuideExample) {
      unawaited(
        ref
            .read(clubGuideControllerProvider.notifier)
            .reportAction(ClubGuideAction.exampleEventDeleted),
      );
    }
  } catch (_) {
    if (!context.mounted) return;
    ViroSnackBar.show(context, AppCopy.planning.eventDeleteFailed);
  }
}
