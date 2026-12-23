import 'package:flutter/rendering.dart';
import 'package:viro_team_v2/config/viro_guide.dart';

/// Étendue construite hors écran d'une liste qui porte une cible du guide :
/// une liste paresseuse ne construit pas ce qui est loin sous le pli, et le
/// guide croirait la cible absente. `null` (défaut Flutter) si pas [active].
ScrollCacheExtent? clubGuideCacheExtent(bool active) =>
    active ? const ScrollCacheExtent.pixels(ViroGuide.listCacheExtent) : null;
