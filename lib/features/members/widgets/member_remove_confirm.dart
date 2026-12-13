import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_colors.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';

/// Zone « retirer le membre » de la fiche : bouton discret, puis
/// confirmation inline (texte + bouton rouge + annulation).
class MemberRemoveConfirm extends StatefulWidget {
  const MemberRemoveConfirm({
    super.key,
    required this.memberName,
    required this.busy,
    required this.onRemove,
  });

  /// Nom affiché dans la demande de confirmation.
  final String memberName;

  /// Opération en cours (désactive les boutons).
  final bool busy;

  /// Retire le membre (appelé après confirmation).
  final Future<void> Function() onRemove;

  @override
  State<MemberRemoveConfirm> createState() => _MemberRemoveConfirmState();
}

class _MemberRemoveConfirmState extends State<MemberRemoveConfirm> {
  bool _confirmRemove = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final textTheme = Theme.of(context).textTheme;
    final busy = widget.busy;

    if (!_confirmRemove) {
      return Center(
        child: TextButton(
          onPressed:
              busy ? null : () => setState(() => _confirmRemove = true),
          style: TextButton.styleFrom(
            foregroundColor: palette.errorText,
          ),
          child: Text(AppCopy.members.deleteMemberButton),
        ),
      );
    }

    return Column(
      children: [
        Text(
          AppCopy.members.deleteMemberNamed(widget.memberName),
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(
            color: palette.textSecondary,
          ),
        ),
        const SizedBox(height: ViroSpacing.md),
        FilledButton(
          onPressed: busy ? null : widget.onRemove,
          style: FilledButton.styleFrom(
            backgroundColor: ViroColors.error,
            foregroundColor: ViroColors.white,
            minimumSize: const Size.fromHeight(
              ViroSpacing.buttonHeightLarge,
            ),
          ),
          child: busy
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: ViroColors.white,
                  ),
                )
              : Text(AppCopy.members.deleteMemberConfirm),
        ),
        const SizedBox(height: ViroSpacing.sm),
        OutlinedButton(
          onPressed:
              busy ? null : () => setState(() => _confirmRemove = false),
          child: Text(AppCopy.common.cancel),
        ),
      ],
    );
  }
}
