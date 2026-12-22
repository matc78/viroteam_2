import 'package:flutter/widgets.dart';

/// Registre des ancres de guide : `anchorId` → clé du widget visé. Simple
/// `ChangeNotifier` (pas un provider) : les cibles s'y inscrivent depuis leur
/// cycle de vie, notification différée après la frame.
class ViroGuideAnchors extends ChangeNotifier {
  ViroGuideAnchors._();

  /// Registre unique de l'app.
  static final ViroGuideAnchors instance = ViroGuideAnchors._();

  final Map<String, GlobalKey> _keys = {};
  bool _notifyScheduled = false;

  /// Clé de l'ancre [anchorId], `null` si absente de l'écran.
  GlobalKey? keyFor(String anchorId) => _keys[anchorId];

  /// Inscrit [key] pour [anchorId].
  void register(String anchorId, GlobalKey key) {
    _keys[anchorId] = key;
    _scheduleNotify();
  }

  /// Retire [anchorId] si sa clé est encore [key].
  void unregister(String anchorId, GlobalKey key) {
    if (_keys[anchorId] != key) return;
    _keys.remove(anchorId);
    _scheduleNotify();
  }

  void _scheduleNotify() {
    if (_notifyScheduled) return;
    _notifyScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _notifyScheduled = false;
      notifyListeners();
    });
  }
}

/// Enveloppe un vrai bouton pour que le guide puisse le découper et le
/// mettre en avant. Sans guide actif, n'a aucun effet visuel.
class ViroGuideTarget extends StatefulWidget {
  const ViroGuideTarget({
    super.key,
    required this.anchorId,
    required this.child,
    this.enabled = true,
  });

  /// Identifiant stable de l'ancre (constantes du guide qui l'utilise).
  final String anchorId;
  final Widget child;

  /// `false` : l'ancre n'est pas inscrite (ex. carte d'une autre équipe que
  /// celle du guide, pour ne pas viser le mauvais bouton).
  final bool enabled;

  @override
  State<ViroGuideTarget> createState() => _ViroGuideTargetState();
}

class _ViroGuideTargetState extends State<ViroGuideTarget> {
  final GlobalKey _key = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (widget.enabled) {
      ViroGuideAnchors.instance.register(widget.anchorId, _key);
    }
  }

  @override
  void didUpdateWidget(covariant ViroGuideTarget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.anchorId != widget.anchorId ||
        oldWidget.enabled != widget.enabled) {
      ViroGuideAnchors.instance.unregister(oldWidget.anchorId, _key);
      if (widget.enabled) {
        ViroGuideAnchors.instance.register(widget.anchorId, _key);
      }
    }
  }

  @override
  void dispose() {
    ViroGuideAnchors.instance.unregister(widget.anchorId, _key);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      KeyedSubtree(key: _key, child: widget.child);
}
