import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/services/analytics_consent_service.dart';
import 'package:viro_team_v2/services/analytics_service.dart';
import 'package:viro_team_v2/services/account_service.dart';
import 'package:viro_team_v2/services/guide/club_guide_service.dart';
import 'package:viro_team_v2/services/announcement_service.dart';
import 'package:viro_team_v2/services/attendance/attendance_service.dart';
import 'package:viro_team_v2/services/app_update_service.dart';
import 'package:viro_team_v2/services/auth_service.dart';
import 'package:viro_team_v2/services/club_service.dart';
import 'package:viro_team_v2/services/club_activity_service.dart';
import 'package:viro_team_v2/services/equipment_service.dart';
import 'package:viro_team_v2/services/event_service.dart';
import 'package:viro_team_v2/services/fee_service.dart';
import 'package:viro_team_v2/services/planning_notice_service.dart';
import 'package:viro_team_v2/services/guardian_service.dart';
import 'package:viro_team_v2/services/haptics_preference_service.dart';
import 'package:viro_team_v2/services/invitation_service.dart';
import 'package:viro_team_v2/services/member_invite_service.dart';
import 'package:viro_team_v2/services/member_service.dart';
import 'package:viro_team_v2/services/portal_banner_prefs_service.dart';
import 'package:viro_team_v2/features/club/services/club_analytics.dart';
import 'package:viro_team_v2/features/fees/services/fee_payment_analytics.dart';
import 'package:viro_team_v2/services/payment/payment_service.dart';
import 'package:viro_team_v2/services/notification_permission_service.dart';
import 'package:viro_team_v2/services/notification_soft_ask_service.dart';
import 'package:viro_team_v2/services/push_notification_service.dart';
import 'package:viro_team_v2/services/retour_user_service.dart';
import 'package:viro_team_v2/services/sign_in_hint_service.dart';
import 'package:viro_team_v2/services/release_seen_preference_service.dart';
import 'package:viro_team_v2/services/sign_up_intent_preference_service.dart';
import 'package:viro_team_v2/services/standings_preference_service.dart';
import 'package:viro_team_v2/services/lineup/lineup_preference_service.dart';
import 'package:viro_team_v2/services/team_federation_service.dart';
import 'package:viro_team_v2/services/team_service.dart';
import 'package:viro_team_v2/services/theme_preference_service.dart';
import 'package:viro_team_v2/services/chat_service.dart';
import 'package:viro_team_v2/services/chat/chat_dm_targets_service.dart';
import 'package:viro_team_v2/services/chat_messages_local_cache.dart';
import 'package:viro_team_v2/services/user_avatar_storage.dart';
import 'package:viro_team_v2/services/conversation_avatar_storage.dart';
import 'package:viro_team_v2/services/user_service.dart';
import 'package:viro_team_v2/services/training/training_feedback_service.dart';
import 'package:viro_team_v2/services/training/training_plan_service.dart';
import 'package:viro_team_v2/services/lineup/match_lineup_service.dart';
import 'package:viro_team_v2/services/locker/locker_clicker_service.dart';
import 'package:viro_team_v2/services/locker/locker_stats_service.dart';
import 'package:viro_team_v2/services/usage/usage_opt_in_preference_service.dart';
import 'package:viro_team_v2/services/usage/usage_opt_in_service.dart';
import 'package:viro_team_v2/services/usage/usage_tracking_service.dart';

/// Surchargé dans `main` avec l'instance démarrée selon le consentement.
final analyticsServiceProvider = Provider<AnalyticsService>(
  (ref) => AnalyticsService(),
);

/// Surchargé dans `main` avec des préférences préchargées (consentement connu
/// avant l'init PostHog).
final analyticsConsentServiceProvider = Provider<AnalyticsConsentService>(
  (ref) => AnalyticsConsentService(),
);

final feePaymentAnalyticsProvider = Provider<FeePaymentAnalytics>(
  (ref) => FeePaymentAnalytics(analytics: ref.watch(analyticsServiceProvider)),
);

final clubAnalyticsProvider = Provider<ClubAnalytics>(
  (ref) => ClubAnalytics(analytics: ref.watch(analyticsServiceProvider)),
);

/// Service d'authentification. Toute déconnexion désinscrit d'abord le token
/// FCM de l'appareil (sinon le compte suivant recevrait les push du précédent).
final authServiceProvider = Provider<AuthService>(
  (ref) => AuthService(
    beforeSignOut: () =>
        ref.read(pushNotificationServiceProvider).unregisterCurrentToken(),
  ),
);

final accountServiceProvider = Provider<AccountService>(
  (ref) => AccountService(),
);

final userAvatarStorageProvider = Provider<UserAvatarStorage>(
  (ref) => UserAvatarStorage(),
);

final conversationAvatarStorageProvider = Provider<ConversationAvatarStorage>(
  (ref) => ConversationAvatarStorage(),
);

final userServiceProvider = Provider<UserService>((ref) => UserService());

final clubGuideServiceProvider = Provider<ClubGuideService>(
  (ref) => ClubGuideService(),
);

final pushNotificationServiceProvider = Provider<PushNotificationService>(
  (ref) =>
      PushNotificationService(analytics: ref.watch(analyticsServiceProvider)),
);

final notificationPermissionServiceProvider =
    Provider<NotificationPermissionService>(
      (ref) => NotificationPermissionService(),
    );

final notificationSoftAskServiceProvider = Provider<NotificationSoftAskService>(
  (ref) => NotificationSoftAskService(),
);

final clubServiceProvider = Provider<ClubService>((ref) => ClubService());

final equipmentServiceProvider = Provider<EquipmentService>(
  (ref) => EquipmentService(),
);

final eventServiceProvider = Provider<EventService>((ref) => EventService());

/// Notices planning (modifs FFVB à acquitter / rétablir).
final planningNoticeServiceProvider = Provider<PlanningNoticeService>(
  (ref) => PlanningNoticeService(),
);

final invitationServiceProvider = Provider<InvitationService>(
  (ref) => InvitationService(),
);

final retourUserServiceProvider = Provider<RetourUserService>(
  (ref) => RetourUserService(),
);

final appUpdateServiceProvider = Provider<AppUpdateService>(
  (ref) => AppUpdateService(),
);

final memberServiceProvider = Provider<MemberService>((ref) => MemberService());

final memberInviteServiceProvider = Provider<MemberInviteService>(
  (ref) => MemberInviteService(),
);

final teamServiceProvider = Provider<TeamService>((ref) => TeamService());

final lockerStatsServiceProvider = Provider<LockerStatsService>(
  (ref) => LockerStatsService(),
);

/// Clicker « Le doigt d'or » (records, partie de la semaine, callables).
final lockerClickerServiceProvider = Provider<LockerClickerService>(
  (ref) => LockerClickerService(),
);

/// Consentement aux stats d'usage (lecture + callable `setUsageStatsOptIn`).
final usageOptInServiceProvider = Provider<UsageOptInService>(
  (ref) => UsageOptInService(),
);

/// Mémoire locale du message « T’es dans la course » (montré une fois).
final usageOptInPreferenceServiceProvider =
    Provider<UsageOptInPreferenceService>(
      (ref) => UsageOptInPreferenceService(),
    );

/// Mesure de l'usage de l'app (opt-in) ; branchée au cycle de vie et au
/// compte par `usageTrackingSyncProvider`.
final usageTrackingServiceProvider = Provider<UsageTrackingService>((ref) {
  final lifecycle = WidgetsBinding.instance.lifecycleState;
  final service = UsageTrackingService(
    initiallyForeground:
        lifecycle == null ||
        lifecycle == AppLifecycleState.resumed ||
        lifecycle == AppLifecycleState.inactive,
  );
  ref.onDispose(service.dispose);
  return service;
});

final teamFederationServiceProvider = Provider<TeamFederationService>(
  (ref) => TeamFederationService(),
);

final chatServiceProvider = Provider<ChatService>((ref) => ChatService());

/// Cibles DM coach / admin (sheet « nouvelle conversation »).
final chatDmTargetsServiceProvider = Provider<ChatDmTargetsService>(
  (ref) => ChatDmTargetsService(
    memberService: ref.watch(memberServiceProvider),
    teamService: ref.watch(teamServiceProvider),
  ),
);

final chatMessagesLocalCacheProvider = Provider<ChatMessagesLocalCache>(
  (ref) => ChatMessagesLocalCache(),
);

final announcementServiceProvider = Provider<AnnouncementService>(
  (ref) => AnnouncementService(),
);

final feeServiceProvider = Provider<FeeService>((ref) => FeeService());

final trainingPlanServiceProvider = Provider<TrainingPlanService>(
  (ref) => TrainingPlanService(),
);

final matchLineupServiceProvider = Provider<MatchLineupApi>(
  (ref) => MatchLineupService(),
);

final trainingFeedbackServiceProvider = Provider<TrainingFeedbackService>(
  (ref) => TrainingFeedbackService(),
);

final attendanceServiceProvider = Provider<AttendanceService>(
  (ref) => AttendanceService(),
);

final clubActivityServiceProvider = Provider<ClubActivityService>(
  (ref) => ClubActivityService(),
);

final paymentServiceProvider = Provider<PaymentService>(
  (ref) =>
      StripePaymentService(analytics: ref.watch(feePaymentAnalyticsProvider)),
);

final guardianServiceProvider = Provider<GuardianService>(
  (ref) => GuardianService(),
);

final portalBannerPrefsServiceProvider = Provider<PortalBannerPrefsService>(
  (ref) => PortalBannerPrefsService(),
);

/// Surchargé dans `main` avec des préférences préchargées (thème connu dès
/// la première frame).
final themePreferenceServiceProvider = Provider<ThemePreferenceService>(
  (ref) => ThemePreferenceService(),
);

/// Souvenir de la dernière connexion (écran Bienvenue). Surchargé dans
/// `main` avec des préférences préchargées.
final signInHintServiceProvider = Provider<SignInHintService>(
  (ref) => SignInHintService(),
);

/// Surchargé dans `main` avec des préférences préchargées (intention
/// d'inscription connue dès la première redirection du routeur).
final signUpIntentPreferenceServiceProvider =
    Provider<SignUpIntentPreferenceService>(
      (ref) => SignUpIntentPreferenceService(),
    );

/// Surchargé dans `main` avec des préférences préchargées (réglage
/// « Vibrations » connu dès la première frame).
final hapticsPreferenceServiceProvider = Provider<HapticsPreferenceService>(
  (ref) => HapticsPreferenceService(),
);

/// Surchargé dans `main` avec des préférences préchargées (pastille
/// « Quoi de neuf » juste dès la première frame).
final releaseSeenPreferenceServiceProvider =
    Provider<ReleaseSeenPreferenceService>(
      (ref) => ReleaseSeenPreferenceService(),
    );

/// Réglages locaux de la compo de match (effacer sans confirmation).
final lineupPreferenceServiceProvider = Provider<LineupPreferenceService>(
  (ref) => LineupPreferenceService(),
);

/// Surchargé dans `main` avec des préférences préchargées (dernier
/// classement consulté connu dès l'ouverture de la coupe de la home).
final standingsPreferenceServiceProvider = Provider<StandingsPreferenceService>(
  (ref) => StandingsPreferenceService(),
);
