import 'package:flutter/material.dart';

import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';

/// Action compacte de la grille du détail événement (icône + libellé court).
class PlanningEventDetailAction {
  const PlanningEventDetailAction({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.primary = false,
    this.busy = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool primary;
  final bool busy;
}

/// Bouton d'une case de la grille d'actions du détail événement.
class PlanningEventDetailActionButton extends StatelessWidget {
  const PlanningEventDetailActionButton({super.key, required this.action});

  final PlanningEventDetailAction action;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final icon = action.busy
        ? SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: action.primary ? palette.onAccent : null,
            ),
          )
        : ViroIcon(action.icon, size: 16);
    final style = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(
        Size(0, ViroSpacing.minTouchTarget),
      ),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: ViroSpacing.sm),
      ),
      visualDensity: VisualDensity.compact,
      textStyle: WidgetStatePropertyAll(
        Theme.of(
          context,
        ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
    );

    if (action.primary) {
      return FilledButton.icon(
        onPressed: action.onPressed,
        icon: icon,
        label: Text(action.label, maxLines: 1, overflow: TextOverflow.ellipsis),
        style: style,
      );
    }
    return OutlinedButton.icon(
      onPressed: action.onPressed,
      icon: icon,
      label: Text(action.label, maxLines: 1, overflow: TextOverflow.ellipsis),
      style: style,
    );
  }
}

/// Colonne verticale d'actions, espacées de [ViroSpacing.xs].
class PlanningEventDetailActionColumn extends StatelessWidget {
  const PlanningEventDetailActionColumn({super.key, required this.actions});

  final List<PlanningEventDetailAction> actions;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var index = 0; index < actions.length; index++) ...[
          if (index > 0) const SizedBox(height: ViroSpacing.xs),
          PlanningEventDetailActionButton(action: actions[index]),
        ],
      ],
    );
  }
}
