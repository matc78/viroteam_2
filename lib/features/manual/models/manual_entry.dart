import 'package:flutter/widgets.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_team_category_tones.dart';
import 'package:viro_team_v2/features/manual/models/manual_requirement.dart';
import 'package:viro_team_v2/models/manual_entry_copy.dart';

/// Rubriques du mode d'emploi, dans l'ordre de la grille.
enum ManualCategory {
  planning('planning', TeamCategoryTone.cyan),
  teams('teams', TeamCategoryTone.green),
  lineup('lineup', TeamCategoryTone.red),
  locker('locker', TeamCategoryTone.amber),
  messages('messages', TeamCategoryTone.pink),
  members('members', TeamCategoryTone.violet),
  club('club', TeamCategoryTone.blue);

  const ManualCategory(this.id, this.tone);

  /// Identifiant dans l'URL.
  final String id;

  /// Couleur de la rubrique.
  final TeamCategoryTone tone;

  /// Icône de la rubrique.
  IconData get icon => switch (this) {
    planning => ViroIcons.calendar,
    teams => ViroIcons.groups,
    lineup => ViroIcons.matchLineup,
    locker => ViroIcons.trophy,
    messages => ViroIcons.chat,
    members => ViroIcons.users,
    club => ViroIcons.club,
  };

  /// Rubrique d'identifiant [id], `null` si inconnue.
  static ManualCategory? fromId(String id) {
    for (final category in values) {
      if (category.id == id) return category;
    }
    return null;
  }
}

/// Condition pour qu'une fiche existe aux yeux de l'utilisateur.
enum ManualVisibility {
  always,

  /// Messagerie ouverte pour le compte.
  chat,

  /// Sport du club relié à une fédération.
  federation,

  /// Sport du club dont l'app sait dessiner la compo.
  lineup,
}

/// Zone à montrer sur une capture, en fractions (0 à 1) de l'image recadrée.
class ManualHighlight {
  const ManualHighlight(this.left, this.top, this.width, this.height);

  final double left;
  final double top;
  final double width;
  final double height;
}

/// Fiche du mode d'emploi : une fonctionnalité, ses étapes illustrées, le
/// droit qu'elle demande et l'écran où elle commence.
class ManualEntry {
  const ManualEntry({
    required this.id,
    required this.category,
    required this.copy,
    required this.destination,
    this.requirement = const ManualRequirement.member(),
    this.visibility = ManualVisibility.always,
    this.highlights = const {},
  });

  /// Identifiant stable : URL, analytics et nom des images.
  final String id;
  final ManualCategory category;
  final ManualEntryCopy copy;
  final ManualRequirement requirement;
  final ManualVisibility visibility;

  /// Route de « Y aller » dans le club donné.
  final String Function(String clubId) destination;

  /// `false` si l'écran de départ est le même pour tous les clubs.
  bool get isPerClub => destination('a') != destination('b');

  /// Zone à montrer, par index d'étape (dès 0).
  final Map<int, ManualHighlight> highlights;

  /// Capture de l'étape [stepIndex] (dès 0).
  String imageAsset(int stepIndex) =>
      'assets/images/manual/${id}_${stepIndex + 1}.webp';
}
