import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';

/// Feuille pour nommer / enregistrer la compo courante.
class LineupSaveSheet extends StatefulWidget {
  const LineupSaveSheet({
    super.key,
    this.initialName,
    required this.onSave,
  });

  /// Préremplissage (ex. [sourceLineupName]).
  final String? initialName;

  /// Enregistre sous le nom saisi (déjà trimé, 1–40 caractères).
  final Future<void> Function(String name) onSave;

  /// Ouvre la feuille ; retourne `true` si enregistré.
  static Future<bool?> show({
    required BuildContext context,
    String? initialName,
    required Future<void> Function(String name) onSave,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: LineupSaveSheet(
          initialName: initialName,
          onSave: onSave,
        ),
      ),
    );
  }

  @override
  State<LineupSaveSheet> createState() => _LineupSaveSheetState();
}

class _LineupSaveSheetState extends State<LineupSaveSheet> {
  late final TextEditingController _controller;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _controller.text.trim();
    if (name.isEmpty) {
      setState(() => _error = AppCopy.lineup.saveNameEmpty);
      return;
    }
    if (name.length > 40) {
      setState(() => _error = AppCopy.lineup.saveNameTooLong);
      return;
    }
    setState(() {
      _error = null;
      _saving = true;
    });
    try {
      await widget.onSave(name);
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = AppCopy.lineup.saveFailed;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final copy = AppCopy.lineup;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          ViroSpacing.lg,
          ViroSpacing.md,
          ViroSpacing.lg,
          ViroSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              copy.saveSheetTitle,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: palette.brandText,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: ViroSpacing.md),
            TextField(
              controller: _controller,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              maxLength: 40,
              decoration: InputDecoration(
                labelText: copy.saveNameLabel,
                errorText: _error,
              ),
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              onSubmitted: (_) => _saving ? null : _submit(),
            ),
            const SizedBox(height: ViroSpacing.md),
            ElevatedButton(
              onPressed: _saving ? null : _submit,
              child: Text(copy.saveConfirm),
            ),
          ],
        ),
      ),
    );
  }
}
