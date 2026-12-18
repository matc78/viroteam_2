import 'package:viro_team_v2/services/analytics_service.dart';

/// Événements PostHog de la fiche club (CTA, menu, vestiaire, matchs à
/// domicile), sans PII : ids stables seulement, jamais de nom.
class ClubAnalytics {
  ClubAnalytics({required AnalyticsService analytics}) : _analytics = analytics;

  final AnalyticsService _analytics;

  static const String actionTappedEvent = 'club_action_tapped';
  static const String menuOpenedEvent = 'club_menu_opened';
  static const String lockerScopeChangedEvent = 'locker_scope_changed';
  static const String lockerTrophyOpenedEvent = 'locker_trophy_opened';
  static const String homeMatchTappedEvent = 'home_match_tapped';
  static const String lockerUsageOptInEvent = 'locker_usage_optin';
  static const String lockerClickerPlayedEvent = 'locker_clicker_played';

  /// Opt-in à la course décidé par le consentement à la mesure d'audience.
  static const String optInSourceAnalyticsConsent = 'analytics_consent';

  static const String zoneShortcut = 'shortcut';
  static const String zoneManagement = 'management';
  static const String zoneFamily = 'family';
  static const String zoneMenu = 'menu';

  static const String actionPlanning = 'planning';
  static const String actionTeams = 'teams';
  static const String actionLocker = 'locker';
  static const String actionAnnouncements = 'announcements';
  static const String actionMyFee = 'my_fee';
  static const String actionMyParents = 'my_parents';
  static const String actionMembers = 'members';
  static const String actionActivity = 'activity';
  static const String actionAttendance = 'attendance';
  static const String actionFees = 'fees';
  static const String actionAppearance = 'appearance';
  static const String actionLocations = 'locations';
  static const String actionEquipment = 'equipment';
  static const String actionSettings = 'settings';

  /// Signale un tap sur un CTA de la fiche club.
  ///
  /// [action] et [zone] sont des ids stables ; [role] = rôle session
  /// (`player` / `coach` / `admin` / `member` / `parent` / `none`).
  void trackActionTapped({
    required String action,
    required String role,
    required String zone,
  }) {
    _analytics.capture(actionTappedEvent, {
      'action': action,
      'role': role,
      'zone': zone,
    });
  }

  /// Signale l'ouverture du menu de la fiche club ([role] comme
  /// [trackActionTapped]).
  void trackMenuOpened({required String role}) {
    _analytics.capture(menuOpenedEvent, {'role': role});
  }

  /// Signale le choix d'une puce du vestiaire : [scopeKind] = genre de
  /// périmètre (`played_team` / `coached_team` / `club`), jamais l'équipe.
  void trackLockerScopeChanged({
    required String scopeKind,
    required String role,
  }) {
    _analytics.capture(lockerScopeChangedEvent, {
      'scope_kind': scopeKind,
      'role': role,
    });
  }

  /// Signale l'ouverture du classement d'un trophée : [trophyKey] = clé
  /// stable du trophée (`presence`, `team_win_streak`…), jamais un nom.
  void trackLockerTrophyOpened({
    required String trophyKey,
    required String scopeKind,
    required String role,
  }) {
    _analytics.capture(lockerTrophyOpenedEvent, {
      'trophy_key': trophyKey,
      'scope_kind': scopeKind,
      'role': role,
    });
  }

  /// Signale un tap sur une carte « À domicile » du carrousel.
  void trackHomeMatchTapped({required String role}) {
    _analytics.capture(homeMatchTappedEvent, {'role': role});
  }

  /// Signale le choix d'opt-in aux stats d'usage : [accepted] vrai pour
  /// entrer dans la course, faux pour en sortir ; [source] =
  /// [optInSourceAnalyticsConsent]. Jamais d'identité.
  void trackLockerUsageOptIn({required bool accepted, required String source}) {
    _analytics.capture(lockerUsageOptInEvent, {
      'accepted': accepted,
      'source': source,
    });
  }

  /// Signale une partie du doigt d'or retenue par le serveur : [score] = nombre
  /// de taps, [personalBest] = nouveau record personnel. Jamais d'identité.
  void trackLockerClickerPlayed({
    required int score,
    required bool personalBest,
  }) {
    _analytics.capture(lockerClickerPlayedEvent, {
      'score': score,
      'personal_best': personalBest,
    });
  }

  /// Id snake_case d'une valeur d'enum camelCase (`teamWinStreak` →
  /// `team_win_streak`), pour les propriétés stables.
  static String snakeId(Enum value) => value.name.replaceAllMapped(
    RegExp('[A-Z]'),
    (match) => '_${match[0]!.toLowerCase()}',
  );
}
