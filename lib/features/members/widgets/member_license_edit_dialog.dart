import 'package:flutter/material.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/utils/person_data_format.dart';

/// Ouvre le dialogue d'édition du numéro de licence de la fiche membre.
///
/// Retourne la valeur saisie si validée (validation [licenseError] à la
/// frappe et à l'enregistrement), `null` si annulé.
Future<String?> showMemberLicenseEditDialog(
  BuildContext context, {
  required String initialLicense,
}) async {
  final controller = TextEditingController(text: initialLicense);
  String? localError;
  final saved = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(AppCopy.members.editLicense),
          content: TextField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              hintText: AppCopy.members.licenseNumberHint,
              errorText: localError,
            ),
            onChanged: (value) {
              final error = licenseError(value);
              setDialogState(() => localError = error);
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(AppCopy.common.cancel),
            ),
            FilledButton(
              onPressed: () {
                final error = licenseError(controller.text);
                if (error != null) {
                  setDialogState(() => localError = error);
                  return;
                }
                Navigator.of(dialogContext).pop(true);
              },
              child: Text(AppCopy.common.save),
            ),
          ],
        ),
      );
    },
  );
  final value = saved == true ? controller.text : null;
  controller.dispose();
  return value;
}
