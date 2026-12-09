import 'package:flutter/material.dart';

/// Ferme le clavier quand on tape hors d'un champ ou qu'on fait défiler
/// verticalement au doigt, partout dans l'app (écrans, sheets, dialogs).
///
/// Posé une seule fois au-dessus du navigateur (`MaterialApp.builder`) : sur
/// iOS un champ multiligne n'a pas de touche « OK » (Entrée = retour à la
/// ligne), le clavier resterait sinon bloqué. Le défilement interne d'un champ
/// multiligne ne ferme pas le clavier.
class ViroKeyboardDismiss extends StatelessWidget {
  const ViroKeyboardDismiss({super.key, required this.child});

  final Widget child;

  static void _dismissKeyboard() =>
      FocusManager.instance.primaryFocus?.unfocus();

  static bool _isInsideTextField(ScrollNotification notification) =>
      notification.context?.findAncestorWidgetOfExactType<EditableText>() !=
      null;

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollUpdateNotification>(
      onNotification: (notification) {
        if (notification.dragDetails != null &&
            notification.metrics.axis == Axis.vertical &&
            !_isInsideTextField(notification)) {
          _dismissKeyboard();
        }
        return false;
      },
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: _dismissKeyboard,
        child: child,
      ),
    );
  }
}
