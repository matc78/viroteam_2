part of 'app_copy.dart';

/// Textes de la compo de match (volley).
final class AppCopyLineup {
  const AppCopyLineup();

  /// Titre de l'écran et libellé du bouton d'entrée (« Titulaires »).
  String get title => 'Titulaires';

  /// Libellé court du bouton sur la fiche match.
  String get actionShort => 'Titulaires';

  /// Bouton d'ouverture de la bibliothèque d'équipe.
  String get savedLineupsAction => 'Compos enregistrées';

  /// Tooltip du bouton icône Enregistrer.
  String get saveTooltip => 'Enregistrer la compo';

  /// Sous-titre quand une compo enregistrée a été chargée.
  String basedOn(String name) => 'Basée sur « $name »';

  /// Compteur de zones remplies (`3/6` ou `6/6 (+ libéro)`).
  String filledBadge({required int filled, required bool hasLibero}) {
    final base = '$filled/6';
    return hasLibero ? '$base (+ libéro)' : base;
  }

  /// Libellé de la case libéro.
  String get liberoLabel => 'Libéro';

  /// Titre du banc.
  String get benchTitle => 'Disponibles';

  /// Badge rouge sur un absent (banc et terrain).
  String get absentBadge => 'Absent';

  /// Statut RSVP « présent » (accessibilité / banc).
  String get statusPresent => 'Présent';

  /// Statut RSVP « peut-être ».
  String get statusMaybe => 'Peut-être';

  /// Statut RSVP « sans réponse ».
  String get statusUnanswered => 'Sans réponse';

  /// Statut hors convocation.
  String get statusNotConvoked => 'Non convoqué';

  /// Libellé accessible d’une case de zone (`Zone 4, vide` / `Zone 4 : Nom`).
  String zoneSpotSemantics({required int zone, String? playerName}) =>
      playerName == null ? 'Zone $zone, vide' : 'Zone $zone : $playerName';

  /// Libellé accessible de la case libéro.
  String liberoSpotSemantics({String? playerName}) =>
      playerName == null ? '$liberoLabel, vide' : '$liberoLabel : $playerName';

  /// Libellé accessible d’une tuile du banc (`Prénom Nom, statut`).
  String benchPlayerSemantics({
    required String fullName,
    required String statusLabel,
  }) =>
      '$fullName, $statusLabel';

  /// Banc vide (aucun convoqué).
  String get benchEmpty => 'Personne n’est convoqué pour ce match.';

  /// Aide sous l’état vide du banc.
  String get benchEmptyHint =>
      'Tu peux quand même valider une compo vide si besoin.';

  /// Banc vide parce que tous les convoqués sont placés.
  String get benchAllPlaced => 'Tout le monde est sur le terrain.';

  /// Bouton principal de validation.
  String get validateAction => 'Valider pour ce match';

  /// Confirmation après validation.
  String get validateSuccess => 'Compo validée pour ce match.';

  /// Échec de validation.
  String get validateFailed => 'Impossible de valider la compo.';

  /// Titre de la feuille d’enregistrement.
  String get saveSheetTitle => 'Enregistrer la compo';

  /// Libellé du champ nom.
  String get saveNameLabel => 'Nom de la compo';

  /// Erreur si le nom est vide après trim.
  String get saveNameEmpty => 'Donne un nom à ta compo.';

  /// Erreur si le nom dépasse 40 caractères.
  String get saveNameTooLong => '40 caractères max.';

  /// Bouton de confirmation d’enregistrement.
  String get saveConfirm => 'Enregistrer';

  /// Succès création.
  String get saveCreated => 'Compo enregistrée.';

  /// Succès mise à jour (même nameKey).
  String get saveUpdated => 'Compo mise à jour.';

  /// Échec d’enregistrement.
  String get saveFailed => 'Impossible d’enregistrer la compo.';

  /// Titre de la feuille des compos enregistrées.
  String get savedSheetTitle => 'Compos enregistrées';

  /// Liste vide de compos.
  String get savedEmpty => 'Aucune compo enregistrée pour cette équipe.';

  /// Aide sous l’état vide des compos.
  String get savedEmptyHint =>
      'Enregistre ta compo actuelle pour la retrouver plus tard.';

  /// Message après chargement avec cases vidées.
  String emptiedMessage(int count) => switch (count) {
        0 => 'Compo chargée.',
        1 => '1 case laissée vide (joueur non convoqué).',
        _ => '$count cases laissées vides (joueurs non convoqués).',
      };

  /// Échec de suppression.
  String get deleteFailed => 'Impossible de supprimer la compo.';

  /// Match illisible ou pas une seule équipe.
  String get loadError => 'Impossible de charger ce match.';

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
