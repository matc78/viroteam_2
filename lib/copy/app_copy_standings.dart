part of 'app_copy.dart';

/// Textes du lien fédération (FFVB, FFHandball), du classement et du parcours
/// d'équipe.
final class AppCopyStandings {
  const AppCopyStandings();

  // ——— Lien fédération (carte équipe, onglet Gérer) ———
  String linkAction(FederationProvider provider) =>
      'Lier le calendrier ${provider.label}';
  String get linkActionHint => 'Matchs et classement importés tout seuls';

  /// Pastille d'en-tête d'une équipe liée à la fédération.
  String federationBadge(FederationProvider provider) => provider.label;
  String sheetTitle(FederationProvider provider) =>
      'Calendrier et classement ${provider.label}';
  String sheetHelper(FederationProvider provider) => switch (provider) {
    FederationProvider.ffvb =>
      'Colle le lien de la page calendrier de ta poule sur le site FFVB '
          '(ffvbbeach.org). On importe les matchs dans le planning et on '
          'suit le classement tout seuls.',
    FederationProvider.ffhb =>
      'Colle le lien de la page de ta poule sur le site FFHandball '
          '(ffhandball.fr). On importe les matchs dans le planning et on '
          'suit le classement tout seuls.',
    FederationProvider.ffr =>
      'Colle le lien de la page de ta poule sur Mon Club House '
          '(monclubhouse.ffr.fr). On importe les matchs dans le planning et on '
          'suit le classement tout seuls.',
  };
  String get exampleCaption =>
      'C’est cette page-là : le calendrier de ta poule. Touche pour agrandir.';
  String exampleImageLabel(FederationProvider provider) =>
      'Exemple de page calendrier de poule ${provider.label}';
  String get urlLabel => 'Lien de la poule';
  String urlHint(FederationProvider provider) => switch (provider) {
    FederationProvider.ffvb => 'https://www.ffvbbeach.org/ffvbapp/resu/…',
    FederationProvider.ffhb => 'https://www.ffhandball.fr/competitions/…',
    FederationProvider.ffr => 'https://monclubhouse.ffr.fr/…',
  };
  String get checkLink => 'Vérifier le lien';
  String get pickTeam => 'C’est laquelle, ton équipe ?';
  String get importAction => 'Importer les matchs';
  String get convocationStepTitle => 'Qui est convoqué ?';
  String convocationStepHelper(FederationProvider provider) =>
      'Tout le monde est convoqué par défaut sur les matchs importés, et sur '
      'ceux que la ${provider.label} ajoutera en cours de saison. Décoche '
      'ceux qui ne jouent pas ce championnat.';
  String get convocationStepLater =>
      'Tu pourras ajuster match par match plus tard depuis le planning.';
  String invalidLink(FederationProvider provider) => switch (provider) {
    FederationProvider.ffvb =>
      'Ce lien ne ressemble pas à une page de poule FFVB '
          '(vbspo_calendrier.php).',
    FederationProvider.ffhb =>
      'Ce lien ne ressemble pas à une page de poule FFHandball '
          '(ffhandball.fr/competitions/…/poule-…).',
    FederationProvider.ffr =>
      'Ce lien ne ressemble pas à une page de poule FFR '
          '(monclubhouse.ffr.fr/…).',
  };

  /// Callable absente / erreur technique : pas de blâme du site fédéral.
  String get linkCheckUnavailable =>
      'Impossible de vérifier le lien pour l’instant, réessaie dans un moment.';
  String siteUnavailable(FederationProvider provider) =>
      'Le site ${provider.label} ne répond pas, réessaie dans un moment.';
  String imported(int count) => count <= 1
      ? 'Calendrier lié, $count match importé'
      : 'Calendrier lié, $count matchs importés';
  String linkedSummary(FederationProvider provider, String pool) =>
      '${provider.label} · $pool';
  String syncedAt(DateTime at, DateTime now) {
    final day = DateTime(at.year, at.month, at.day);
    final today = DateTime(now.year, now.month, now.day);
    final days = today.difference(day).inDays;
    if (days <= 0) {
      final hh = at.hour.toString().padLeft(2, '0');
      final mm = at.minute.toString().padLeft(2, '0');
      return 'synchro aujourd’hui à $hh:$mm';
    }
    if (days == 1) return 'synchro hier';
    return 'synchro il y a $days j';
  }

  String get syncPending => 'première synchro en cours';
  String get syncFailed =>
      'Dernière synchro ratée : on garde les données d’avant.';
  String get refresh => 'Actualiser';
  String refreshing(FederationProvider provider) =>
      'Synchro ${provider.label} en cours…';
  String refreshed(int changes) =>
      changes == 0 ? 'Déjà à jour' : 'À jour : $changes match(s) mis à jour';
  String get refreshTooSoon =>
      'Déjà actualisé il y a peu, réessaie dans quelques minutes.';
  String get unlink => 'Délier';
  String unlinkTitle(FederationProvider provider) =>
      'Délier le calendrier ${provider.label} ?';
  String get unlinkBody =>
      'Le classement disparaît de l’app et les matchs ne sont plus mis à '
      'jour.';
  String get deleteImportedMatches => 'Supprimer aussi les matchs importés';
  String get deleteImportedMatchesHint =>
      'Si le lien était le mauvais. Les matchs ajoutés à la main restent.';
  String unlinked(FederationProvider provider) =>
      'Calendrier ${provider.label} délié';
  String unlinkedWithMatches(FederationProvider provider, int count) =>
      count <= 1
      ? 'Calendrier ${provider.label} délié, $count match supprimé'
      : 'Calendrier ${provider.label} délié, $count matchs supprimés';
  String get actionFailed => 'Action impossible, réessaie';

  /// Rappel de fin de phase : plus de match à jouer dans la poule liée.
  String get newPhaseBadge => 'Nouvelle phase ?';
  String get newPhaseHint =>
      'Plus de match dans cette poule. Colle le lien de ta nouvelle poule.';

  /// Libellé accessible du rappel (badge + explication, lus une seule fois).
  String get newPhaseSemantics => '$newPhaseBadge $newPhaseHint';

  // ——— Classement ———
  String get screenTitle => 'Classement';
  String get openStandings => 'Classement';

  /// Position au classement : « 1er », « 2e »…
  String ordinal(int rank) => rank == 1 ? '1er' : '${rank}e';

  /// Une équipe de la bande de classement de la home, pour le lecteur d'écran.
  String homeBandSemantics({
    required String team,
    required int? rank,
    required int movement,
    required bool changed,
  }) => [
    '$openStandings $team',
    if (rank != null) ordinal(rank),
    if (movement != 0) rankMovementLabel(movement),
    if (changed) 'nouveau',
  ].join(', ');

  /// Puce de club des barres de choix (enfants suivis entre parenthèses).
  String clubChipSemantics(String club, List<String> children) =>
      children.isEmpty
      ? 'Classements de $club'
      : 'Classements de $club (${children.join(', ')})';

  /// Puce d'équipe des barres de choix, avec sa position si classée.
  String teamChipSemantics(String team, List<String> children, int? rank) {
    final who = children.isEmpty ? team : '$team (${children.join(', ')})';
    return rank == null ? who : '$who, ${ordinal(rank)}';
  }

  String get emptyTitle => 'Pas encore de classement';
  String get emptyBody =>
      'Le classement s’affiche dès la première synchro avec la fédé.';
  String get loadError => 'Impossible de charger le classement.';
  String updatedAt(DateTime at, DateTime now, FederationProvider provider) =>
      'Mis à jour ${syncedAt(at, now).replaceFirst('synchro ', '')} · '
      'source ${provider.label}';
  String get columnRank => '#';
  String get columnTeam => 'Équipe';
  String get columnPoints => 'Pts';
  String get columnPlayed => 'J';
  String get columnWon => 'G';
  String get columnDrawn => 'N';
  String get columnLost => 'P';
  String standingSemantics({
    required int rank,
    required String name,
    required int points,
    required int played,
    int? drawn,
    int? movement,
    int? pointsGain,
  }) {
    final base = '$rank. $name, $points points, $played matchs joués';
    final withDraws = drawn == null ? base : '$base, $drawn nuls';
    final moved = movement == null ? null : rankMovementLabel(movement);
    final withMovement = moved == null ? withDraws : '$withDraws, $moved';
    return pointsGain == null
        ? withMovement
        : '$withMovement, ${pointsGainLabel(pointsGain)}';
  }

  /// Satellite des points pris cette semaine : « +3 », « −1 ».
  String pointsGain(int gain) => gain > 0 ? '+$gain' : '−${gain.abs()}';

  /// Points pris (> 0) ou retirés (< 0) cette semaine, pour le lecteur
  /// d'écran.
  String pointsGainLabel(int gain) {
    final count = gain.abs();
    final plural = count > 1;
    return gain > 0
        ? '$count ${plural ? 'points pris' : 'point pris'} cette semaine'
        : '$count ${plural ? 'points retirés' : 'point retiré'} cette semaine';
  }

  /// Évolution du rang sur la semaine pour le lecteur d'écran : places
  /// gagnées ([movement] > 0), perdues (< 0) ou rang stable (0).
  String rankMovementLabel(int movement) {
    if (movement == 0) return 'stable cette semaine';
    final places = movement.abs();
    final unit = places > 1 ? 'places' : 'place';
    return movement > 0
        ? 'gagne $places $unit cette semaine'
        : 'perd $places $unit cette semaine';
  }

  /// Libellé accessible de la pastille entourée : dernier match joué.
  String get lastMatchHint => 'dernier match';

  // ——— Parcours d'une équipe ———
  String get mySeasonTitle => 'Mon parcours';
  String get form => 'Forme';
  String get winShort => 'V';
  String get lossShort => 'D';
  String get drawShort => 'N';
  String record({required int won, required int lost}) => '${won}V  ${lost}D';
  String get statRecord => 'Bilan';
  String get statSets => 'Sets';
  String get statPoints => 'Points';

  /// Libellé de la colonne score : points de marque (rugby) ou buts.
  String statScore(FederationProvider provider) =>
      provider == FederationProvider.ffr ? 'Points marqués' : 'Buts';
  String get statBonus => 'Bonus';

  /// Ligne compacte des bonus offensifs / défensifs.
  String bonusLine(int offensive, int defensive) =>
      'BO $offensive · BD $defensive';

  /// Rappel : la fédé ne fournit pas encore les lieux (FFR).
  String venuesNotProvided(FederationProvider provider) =>
      'Les lieux des matchs ne sont pas importés : on n’a pas encore l’accord '
      'de la ${provider.label} pour les récupérer. Ajoute-les toi-même depuis '
      'le planning.';

  /// Indication courte sur un match sans lieu importé.
  String venueToFill(FederationProvider provider) =>
      'Lieu à renseigner : la ${provider.label} ne le fournit pas encore.';
  String breakdownCount(int count) => '×$count';
  String get venuesTitle => 'Salles';
  String get venuesEmpty => 'Salle pas encore connue';
  String get playedTitle => 'Parcours';
  String get againstUsTitle => 'Contre nous';
  String get upcomingTitle => 'À venir';
  String get noMatches => 'Aucun match pour l’instant.';
  String roundShort(int round) => 'J$round';
  String get homeLabel => 'Domicile';
  String get awayLabel => 'Extérieur';
  String get pointsUnit => 'pts';
  String playedCount(int played) =>
      '$played ${played > 1 ? 'matchs joués' : 'match joué'}';
  String sideRecord({required int won, required int lost, int? drawn}) =>
      drawn == null ? '${won}V · ${lost}D' : '${won}V · ${drawn}N · ${lost}D';

  /// Libellé accessible d'un match du parcours (score ou heure en fin).
  String matchSemantics({
    required int round,
    required String opponent,
    required bool isHome,
    String? outcome,
  }) {
    final side = isHome ? homeLabel : awayLabel;
    final tail = outcome == null || outcome.isEmpty ? '' : ', $outcome';
    return 'Journée $round, $side ${versus(opponent)}$tail';
  }

  String versus(String opponent) => 'vs $opponent';
  String get forfeit => 'forfait';

  // ——— Planning (matchs synchronisés) ———
  /// Rappel édition : date/heure (et salle si fournie) suivent la fédé.
  String federationEditHint(FederationProvider provider) {
    if (!provider.providesVenues) {
      return 'La date et l’heure suivent la ${provider.label} et seront '
          'remises à jour à la prochaine synchro. Le lieu, le RDV et les '
          'convocations restent à toi.';
    }
    return 'Match synchronisé avec la ${provider.label} : date, heure et salle '
        'suivent la fédé et seront remises à jour à la prochaine synchro. Le '
        'RDV et les convocations restent à toi.';
  }

  String matchHeadline(String typeLabel, String opponent) =>
      '$typeLabel ${versus(opponent)}';
  String scoreSuffix(int us, int them) => '$us-$them';
  String drawScoreSuffix(int us, int them) => 'Nul $us-$them';
}
