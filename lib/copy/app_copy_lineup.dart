part of 'app_copy.dart';

/// Textes de la compo de match (tous sports collectifs).
final class AppCopyLineup {
  const AppCopyLineup();

  /// Titre de l'écran de composition.
  String get title => 'Compo';

  /// Libellé court du bouton sur la fiche match.
  String get actionShort => 'Compos';

  /// Bouton d'ouverture de la bibliothèque d'équipe.
  String get savedLineupsAction => 'Compos enregistrées';

  /// Tooltip du bouton icône Enregistrer.
  String get saveTooltip => 'Enregistrer la compo';

  /// Sous-titre quand une compo enregistrée a été chargée.
  String basedOn(String name) => 'Basée sur « $name »';

  /// Compteur de cases remplies (`3/6`, `6/6 (+ libéro)`, `9/11`).
  String filledBadge({
    required int filled,
    required bool hasLibero,
    int total = 6,
  }) {
    final base = '$filled/$total';
    return hasLibero ? '$base (+ libéro)' : base;
  }

  /// Bouton flottant qui ouvre le banc (terrain plein écran).
  String get benchToggleLabel => 'Banc';

  /// Libellé accessible du bouton du banc (`Banc, 7 joueurs`).
  String benchToggleSemantics(int count) => switch (count) {
    0 => '$benchToggleLabel, vide',
    1 => '$benchToggleLabel, 1 joueur',
    _ => '$benchToggleLabel, $count joueurs',
  };

  /// Libellé accessible du bouton qui referme le banc.
  String get benchCloseTooltip => 'Fermer le banc';

  /// Bandeau quand un remplaçant est sélectionné et le banc refermé.
  String placeHint(String playerName) =>
      'Touche un poste pour placer $playerName';

  /// Libellé accessible : annuler la sélection en cours.
  String get cancelSelectionTooltip => 'Annuler la sélection';

  /// Titre de la feuille de choix de formation.
  String get formationSheetTitle => 'Formation';

  /// Libellé accessible du bouton de formation (`Formation 4-3-3`).
  String formationSemantics(String label) => 'Formation $label';

  /// Libellé d'une formation.
  String formationLabel(String formationId) => switch (formationId) {
    'foot11_433' => '4-3-3',
    'foot11_433_def' => '4-3-3 défensif',
    'foot11_433_off' => '4-3-3 offensif',
    'foot11_442' => '4-4-2',
    'foot11_442_diamond' => '4-4-2 losange',
    'foot11_4411' => '4-4-1-1',
    'foot11_4141' => '4-1-4-1',
    'foot11_451' => '4-5-1',
    'foot11_4231' => '4-2-3-1',
    'foot11_4321' => '4-3-2-1',
    'foot11_4312' => '4-3-1-2',
    'foot11_4222' => '4-2-2-2',
    'foot11_424' => '4-2-4',
    'foot11_343' => '3-4-3',
    'foot11_3412' => '3-4-1-2',
    'foot11_3421' => '3-4-2-1',
    'foot11_352' => '3-5-2',
    'foot11_532' => '5-3-2',
    'foot11_541' => '5-4-1',
    'foot11_523' => '5-2-3',
    'foot8_331' => 'Foot à 8 · 3-3-1',
    'foot8_322' => 'Foot à 8 · 3-2-2',
    'foot8_232' => 'Foot à 8 · 2-3-2',
    'foot8_3121' => 'Foot à 8 · 3-1-2-1',
    'foot5_121' => 'Foot à 5 · 1-2-1',
    'foot5_22' => 'Foot à 5 · 2-2',
    'foot5_211' => 'Foot à 5 · 2-1-1',
    'foot5_112' => 'Foot à 5 · 1-1-2',
    'rugby15' => 'XV',
    'rugby7' => 'Rugby à 7',
    'hand7' => '1 pivot',
    'hand7_2piv' => '2 pivots',
    'basket5' => '3 extérieurs · 2 intérieurs',
    'basket5_41' => '4 extérieurs · 1 intérieur',
    _ => formationId,
  };

  /// Nombre de titulaires sous le libellé d'une formation (`8 titulaires`),
  /// affiché seulement s'il diffère du nombre habituel du sport.
  String formationStarters(int count) => '$count titulaires';

  /// Message après un changement de formation qui renvoie des joueurs au banc.
  String formationBenchedMessage(int count) => switch (count) {
    1 => '1 joueur renvoyé sur le banc.',
    _ => '$count joueurs renvoyés sur le banc.',
  };

  /// Libellé court d'un poste sous le jeton (`BU`, `DC`, `10` au rugby).
  String positionShortLabel(LineupPosition position) {
    final number = position.number;
    if (number != null) return '$number';
    return switch (position.role) {
      LineupPositionRole.goalkeeper => 'G',
      LineupPositionRole.leftBack => 'DG',
      LineupPositionRole.centreBack => 'DC',
      LineupPositionRole.rightBack => 'DD',
      LineupPositionRole.leftWingBack => 'DLG',
      LineupPositionRole.rightWingBack => 'DLD',
      LineupPositionRole.defensiveMidfielder => 'MDC',
      LineupPositionRole.leftMidfielder => 'MG',
      LineupPositionRole.centralMidfielder => 'MC',
      LineupPositionRole.rightMidfielder => 'MD',
      LineupPositionRole.attackingMidfielder => 'MOC',
      LineupPositionRole.leftAttackingMidfielder => 'MOG',
      LineupPositionRole.rightAttackingMidfielder => 'MOD',
      LineupPositionRole.leftWinger => 'AG',
      LineupPositionRole.rightWinger => 'AD',
      LineupPositionRole.striker => 'BU',
      LineupPositionRole.handGoalkeeper => 'GB',
      LineupPositionRole.handLeftWing => 'AiG',
      LineupPositionRole.handLeftBack => 'ArG',
      LineupPositionRole.handCentreBack => 'DC',
      LineupPositionRole.handRightBack => 'ArD',
      LineupPositionRole.handRightWing => 'AiD',
      LineupPositionRole.handPivot => 'PIV',
      LineupPositionRole.basketPointGuard => 'MEN',
      LineupPositionRole.basketShootingGuard => 'ARR',
      LineupPositionRole.basketSmallForward => 'AIL',
      LineupPositionRole.basketPowerForward => 'AF',
      LineupPositionRole.basketCenter => 'PIV',
      _ => positionName(position.role),
    };
  }

  /// Nom complet d'un poste (lecteur d'écran).
  String positionName(LineupPositionRole role) => switch (role) {
    LineupPositionRole.goalkeeper => 'Gardien',
    LineupPositionRole.leftBack => 'Défenseur gauche',
    LineupPositionRole.centreBack => 'Défenseur central',
    LineupPositionRole.rightBack => 'Défenseur droit',
    LineupPositionRole.leftWingBack => 'Piston gauche',
    LineupPositionRole.rightWingBack => 'Piston droit',
    LineupPositionRole.defensiveMidfielder => 'Milieu défensif',
    LineupPositionRole.leftMidfielder => 'Milieu gauche',
    LineupPositionRole.centralMidfielder => 'Milieu central',
    LineupPositionRole.rightMidfielder => 'Milieu droit',
    LineupPositionRole.attackingMidfielder => 'Milieu offensif',
    LineupPositionRole.leftAttackingMidfielder => 'Milieu offensif gauche',
    LineupPositionRole.rightAttackingMidfielder => 'Milieu offensif droit',
    LineupPositionRole.leftWinger => 'Ailier gauche',
    LineupPositionRole.rightWinger => 'Ailier droit',
    LineupPositionRole.striker => 'Buteur',
    LineupPositionRole.rugbyLooseheadProp => 'Pilier gauche',
    LineupPositionRole.rugbyHooker => 'Talonneur',
    LineupPositionRole.rugbyTightheadProp => 'Pilier droit',
    LineupPositionRole.rugbyLock => 'Deuxième ligne',
    LineupPositionRole.rugbyBlindsideFlanker => 'Troisième ligne aile',
    LineupPositionRole.rugbyOpensideFlanker => 'Troisième ligne aile',
    LineupPositionRole.rugbyNumberEight => 'Troisième ligne centre',
    LineupPositionRole.rugbyScrumHalf => 'Demi de mêlée',
    LineupPositionRole.rugbyFlyHalf => 'Demi d’ouverture',
    LineupPositionRole.rugbyLeftWing => 'Ailier gauche',
    LineupPositionRole.rugbyInsideCentre => 'Premier centre',
    LineupPositionRole.rugbyOutsideCentre => 'Second centre',
    LineupPositionRole.rugbyRightWing => 'Ailier droit',
    LineupPositionRole.rugbyFullback => 'Arrière',
    LineupPositionRole.handGoalkeeper => 'Gardien',
    LineupPositionRole.handLeftWing => 'Ailier gauche',
    LineupPositionRole.handLeftBack => 'Arrière gauche',
    LineupPositionRole.handCentreBack => 'Demi-centre',
    LineupPositionRole.handRightBack => 'Arrière droit',
    LineupPositionRole.handRightWing => 'Ailier droit',
    LineupPositionRole.handPivot => 'Pivot',
    LineupPositionRole.basketPointGuard => 'Meneur',
    LineupPositionRole.basketShootingGuard => 'Arrière',
    LineupPositionRole.basketSmallForward => 'Ailier',
    LineupPositionRole.basketPowerForward => 'Ailier fort',
    LineupPositionRole.basketCenter => 'Pivot',
  };

  /// Libellé accessible d'un poste (`Buteur, vide` / `10, Demi d’ouverture :
  /// Nom`).
  String positionSpotSemantics({
    required LineupPosition position,
    String? playerName,
  }) {
    final name = positionName(position.role);
    final number = position.number;
    final label = number == null ? name : '$number, $name';
    return playerName == null ? '$label, vide' : '$label : $playerName';
  }

  /// Libellé de la case libéro.
  String get liberoLabel => 'Libéro';

  /// Titre du banc.
  String get benchTitle => 'Disponibles';

  /// Bouton du banc : remettre le titulaire sélectionné sur le banc.
  String get benchSelectedAction => 'Au banc';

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
  }) => '$fullName, $statusLabel';

  /// Banc vide (aucun convoqué).
  String get benchEmpty => 'Personne n’est convoqué pour ce match.';

  /// Aide sous l’état vide du banc.
  String get benchEmptyHint =>
      'Tu peux quand même soumettre une compo vide si besoin.';

  /// Banc vide parce que tous les convoqués sont placés.
  String get benchAllPlaced => 'Tout le monde est sur le terrain.';

  /// Bouton principal : première soumission de ma compo.
  String get submitAction => 'Soumettre ma compo';

  /// Bouton principal : compo déjà soumise, nouvelle version.
  String get resubmitAction => 'Mettre à jour ma compo';

  /// Confirmation après soumission.
  String get submitSuccess => 'Compo soumise, tes collègues la voient.';

  /// Échec de soumission.
  String get submitFailed => 'Impossible de soumettre la compo.';

  /// Libellé de mon onglet parmi ceux des coachs.
  String get myTabLabel => 'Toi';

  /// État d’un onglet de coach : proposition soumise.
  String get tabSubmitted => 'soumise';

  /// État d’un onglet de coach : rien de soumis.
  String get tabNotSubmitted => 'pas encore soumise';

  /// État de mon onglet : changements depuis ma dernière soumission.
  String get tabModified => 'modifiée depuis ta soumission';

  /// Libellé accessible d’un onglet de coach (`Julie, soumise`).
  String coachTabSemantics({required String label, required String state}) =>
      '$label, $state';

  /// Onglet d’un collègue sans proposition.
  String get notSubmittedTitle => 'Pas encore soumise';

  /// Aide sous « Pas encore soumise » (prénom du collègue).
  String notSubmittedHint(String coachName) =>
      '$coachName n’a pas encore soumis sa compo pour ce match.';

  /// Date de soumission sur l’onglet d’un collègue (« 12/10 à 13h45 »).
  String submittedOn(String dateTime) => 'Soumise le $dateTime';

  /// Bouton : reprendre la proposition d’un collègue dans mon onglet.
  String get adoptAction => 'Partir de cette compo';

  /// Titre de la confirmation avant d’écraser ma compo en cours.
  String get adoptConfirmTitle => 'Remplacer ta compo en cours ?';

  /// Corps de la confirmation.
  String get adoptConfirmBody =>
      'Tes changements pas encore soumis seront remplacés.';

  /// Bouton de confirmation du remplacement.
  String get adoptConfirmAction => 'Remplacer';

  /// Libellé accessible du bouton qui vide le terrain.
  String get clearTooltip => 'Effacer la compo';

  /// Titre de la confirmation avant de vider le terrain.
  String get clearConfirmTitle => 'Effacer ta compo ?';

  /// Corps de la confirmation.
  String get clearConfirmBody =>
      'Tous les joueurs retournent sur le banc. Ta compo déjà soumise reste '
      'visible des autres coachs tant que tu ne la mets pas à jour.';

  /// Bouton de confirmation.
  String get clearConfirmAction => 'Effacer';

  /// Bouton : effacer et ne plus afficher cette confirmation.
  String get clearDontAskAction => 'Effacer, ne plus demander';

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
  String deleteConfirm(String name) => 'Supprimer « $name » ? C’est définitif.';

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
