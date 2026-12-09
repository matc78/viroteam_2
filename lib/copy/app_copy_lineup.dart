part of 'app_copy.dart';

/// Textes de la compo de match (volley).
final class AppCopyLineup {
  const AppCopyLineup();

  /// Badge rouge « n non dispo » (pluriel si n ≠ 1).
  String unavailableBadge(int count) => switch (count) {
        1 => '1 non dispo',
        _ => '$count non dispos',
      };

  /// Badge orange « n non confirmés » (pluriel si n ≠ 1).
  String unconfirmedBadge(int count) => switch (count) {
        1 => '1 non confirmé',
        _ => '$count non confirmés',
      };

  /// Pastille d’un membre inconnu (sorti / fiche absente).
  String get unknownMemberInitial => '?';

  /// Libellé accessible du bouton corbeille.
  String get deleteTooltip => 'Supprimer la compo';

  /// Confirmation inline avant suppression définitive.
  String deleteConfirm(String name) =>
      'Supprimer « $name » ? C’est définitif.';

  /// Annule la confirmation de suppression.
  String get cancelDelete => 'Annuler';

  /// Confirme la suppression.
  String get confirmDelete => 'Supprimer';

  /// Libellé accessible de la pile d’initiales (nom + alertes).
  String avatarsSemantics({
    required String name,
    required int unavailable,
    required int unconfirmed,
  }) {
    final parts = <String>[
      if (unavailable > 0) unavailableBadge(unavailable),
      if (unconfirmed > 0) unconfirmedBadge(unconfirmed),
    ];
    if (parts.isEmpty) return name;
    return '$name : ${parts.join(', ')}';
  }
}
