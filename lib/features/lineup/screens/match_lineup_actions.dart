import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/lineup/providers/match_lineup_providers.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_formation_sheet.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_save_sheet.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/match_lineup.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/services/lineup/lineup_formations.dart';
import 'package:viro_team_v2/services/lineup/match_lineup_service.dart';
import 'package:viro_team_v2/utils/viro_snackbar.dart';

/// Réponse à la confirmation d'effacement.
enum LineupClearChoice { once, dontAskAgain }

/// Ouvre le choix de formation et l'applique à ma compo ; annonce les
/// joueurs renvoyés au banc.
Future<void> pickLineupFormation(
  BuildContext context,
  MatchLineupController controller,
  LineupFormation current,
) async {
  final picked = await LineupFormationSheet.show(
    context: context,
    formations: lineupFormationsFor(current.sport),
    selectedId: current.id,
  );
  if (picked == null || picked.id == current.id || !context.mounted) return;
  final benched = controller.setFormation(picked);
  if (benched > 0) {
    ViroSnackBar.show(
      context,
      AppCopy.lineup.formationBenchedMessage(benched),
    );
  }
}

/// Ouvre la feuille d'enregistrement et sauvegarde ma compo sous le nom
/// saisi.
Future<void> saveLineupWithName(
  BuildContext context,
  MatchLineupController controller,
  MatchLineupState lineupState,
) async {
  await LineupSaveSheet.show(
    context: context,
    initialName: lineupState.sourceLineupName,
    onSave: (name) async {
      final saveResult = await controller.saveAs(name);
      if (!context.mounted) return;
      ViroSnackBar.show(
        context,
        saveResult == SaveLineupResult.created
            ? AppCopy.lineup.saveCreated
            : AppCopy.lineup.saveUpdated,
      );
    },
  );
}

/// Soumet ma compo et signale le résultat.
Future<void> submitLineup(
  BuildContext context,
  MatchLineupController controller,
) async {
  try {
    await controller.submit();
    if (context.mounted) {
      ViroSnackBar.show(context, AppCopy.lineup.submitSuccess);
    }
  } catch (_) {
    if (context.mounted) {
      ViroSnackBar.show(context, AppCopy.lineup.submitFailed);
    }
  }
}

/// Vide mon terrain, après confirmation sauf si le coach a choisi
/// « ne plus demander » (réglage local de l'appareil).
Future<void> clearLineup(
  BuildContext context,
  WidgetRef ref,
  MatchLineupController controller,
) async {
  final copy = AppCopy.lineup;
  final preferences = ref.read(lineupPreferenceServiceProvider);
  if (!await preferences.skipClearConfirm()) {
    if (!context.mounted) return;
    final choice = await showDialog<LineupClearChoice>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(copy.clearConfirmTitle),
        content: Text(copy.clearConfirmBody),
        actionsOverflowAlignment: OverflowBarAlignment.end,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(AppCopy.common.cancel),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, LineupClearChoice.dontAskAgain),
            child: Text(copy.clearDontAskAction),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, LineupClearChoice.once),
            child: Text(copy.clearConfirmAction),
          ),
        ],
      ),
    );
    if (choice == null) return;
    if (choice == LineupClearChoice.dontAskAgain) {
      await preferences.setSkipClearConfirm(true);
    }
  }
  controller.clear();
}

/// Reprend la proposition d’un collègue ; confirme d’abord si ma compo a
/// des changements non soumis.
Future<void> adoptColleagueLineup(
  BuildContext context,
  MatchLineupController controller,
  MatchLineupState lineupState,
  MatchLineup proposal,
  ClubEvent event,
) async {
  final copy = AppCopy.lineup;
  if (lineupState.dirty) {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(copy.adoptConfirmTitle),
        content: Text(copy.adoptConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(AppCopy.common.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(copy.adoptConfirmAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
  }
  final emptied = controller.adopt(proposal, event);
  ViroSnackBar.show(context, copy.emptiedMessage(emptied));
}
