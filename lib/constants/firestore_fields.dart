import 'package:viro_team_v2/copy/app_copy.dart';

/// Noms de champs Firestore v2 — source : [ProjectConfig.firestoreModelDoc].
abstract final class FirestoreFields {
  // users/{uid}
  static const String uid = 'uid';
  static const String email = 'email';
  static const String emailNorm = 'emailNorm';
  static const String firstName = 'firstName';
  static const String lastName = 'lastName';
  static const String displayName = 'displayName';
  static const String phone = 'phone';
  static const String avatarUrl = 'avatarUrl';
  static const String fcmToken = 'fcmToken';

  /// `users/{uid}.memberClubIds` : clubs où le compte a une fiche (seul index
  /// des clubs, écrit par les Functions).
  static const String memberClubIds = 'memberClubIds';
  static const String notificationPreferences = 'notificationPreferences';
  static const String flags = 'flags';

  /// Guides in-app : `guides.clubLaunch.{clubId}` = avancement du guide de
  /// lancement du club (`status`, `step`, `teamId`, `startedAt`, `updatedAt`,
  /// `completedAt`), écrit par l'app du titulaire.
  static const String guides = 'guides';
  static const String clubLaunch = 'clubLaunch';
  static const String step = 'step';
  static const String startedAt = 'startedAt';
  static const String completedAt = 'completedAt';
  static const String profileCompleted = 'profileCompleted';
  static const String disabled = 'disabled';

  /// Accès anticipé messagerie (`users/{uid}.flags.chatMessaging`).
  static const String chatMessaging = 'chatMessaging';
  static const String createdAt = 'createdAt';
  static const String updatedAt = 'updatedAt';
  static const String lastConnectionAt = 'lastConnectionAt';
  static const String parentLinks = 'parentLinks';

  /// Trace d’acceptation CGU / privacy à la création du compte.
  static const String legal = 'legal';
  static const String termsAcceptedAt = 'termsAcceptedAt';
  static const String termsVersion = 'termsVersion';

  /// ClubIds où l’adulte a un lien guardian `active` — helper rules (pas un 3ᵉ modèle).
  static const String parentClubIds = 'parentClubIds';

  // parentLinks[] — index session (relation, pas un rôle club).
  // Cible : { clubId, memberId, relation, status }.
  // Spec : ProjectConfig.parentsSpecDoc.
  //
  // Legacy : [childUid] utilisé par fetchClubParents — ce n'est PAS
  // l'identité du lien (utiliser memberId + clubId).
  static const String childUid = 'childUid';

  /// `guardians/{uid}.permissions` (map canView / canRsvp / canPay) et
  /// `members/{id}.permissions` (liste des droits club, seule autorité,
  /// écrite par les Functions).
  static const String permissions = 'permissions';
  static const String revokedAt = 'revokedAt';
  static const String relation = 'relation';
  static const String invitedBy = 'invitedBy';
  static const String canView = 'canView';
  static const String canRsvp = 'canRsvp';
  static const String canPay = 'canPay';

  // members/{memberId}/guardians/{parentUid} — source de vérité du lien
  static const String parentUid = 'parentUid';

  // invitations, liens parent, réponses de callables
  static const String clubId = 'clubId';

  /// Badge d'un profil de conversation (`participantProfiles`), jamais un
  /// droit : les droits vivent dans [permissions].
  static const String role = 'role';

  /// `members/{id}.coachTeamIds` : équipes entraînées (dérivé de
  /// `teams.coachIds` par les Functions).
  static const String coachTeamIds = 'coachTeamIds';

  // clubs/{clubId}
  static const String name = 'name';
  static const String city = 'city';
  static const String postalCode = 'postalCode';
  static const String address = 'address';
  static const String sport = 'sport';
  static const String contactEmail = 'contactEmail';
  static const String description = 'description';
  static const String logoUrl = 'logoUrl';
  static const String brandColorHex = 'brandColorHex';
  static const String objectives = 'objectives';
  static const String objectivesLabels = 'objectivesLabels';
  static const String memberCountRange = 'memberCountRange';
  static const String practiceLocations = 'practiceLocations';
  static const String adminIds = 'adminIds';
  static const String memberCount = 'memberCount';
  static const String seasonEndDate = 'seasonEndDate';

  /// Dernier envoi groupé « inviter tous les non inscrits » (cooldown 1 h).
  static const String lastBulkMemberInviteAt = 'lastBulkMemberInviteAt';

  // retour_user
  static const String userId = 'userId';

  /// Référence à une fiche (invitations, guardians, `parentLinks`,
  /// callables) — jamais écrit sur la fiche elle-même (son id fait foi).
  static const String memberId = 'memberId';

  // members/{memberId}
  static const String accountUid = 'accountUid';
  static const String status = 'status';
  static const String teamIds = 'teamIds';
  static const String snapshot = 'snapshot';
  static const String joinedAt = 'joinedAt';
  static const String playerInfo = 'playerInfo';
  static const String license = 'license';
  static const String activeInvitationId = 'activeInvitationId';

  // invitations
  static const String code = 'code';
  static const String sentBy = 'sentBy';
  static const String sentAt = 'sentAt';
  static const String expiresAt = 'expiresAt';
  static const String acceptedAt = 'acceptedAt';

  // events/{eventId}
  static const String type = 'type';
  static const String title = 'title';
  static const String location = 'location';
  static const String eventId = 'eventId';
  static const String allTeams = 'allTeams';
  static const String date = 'date';
  static const String dateId = 'dateId';
  static const String startTime = 'startTime';
  static const String endTime = 'endTime';
  static const String meetingTime = 'meetingTime';
  static const String meetingLocation = 'meetingLocation';
  static const String matchVenue = 'matchVenue';
  static const String seriesId = 'seriesId';
  static const String teamMemberIds = 'teamMemberIds';

  /// Joueurs retirés des convoqués par le coach (jamais reconvoqués par la synchro).
  static const String excludedMemberIds = 'excludedMemberIds';
  static const String rsvp = 'rsvp';

  /// Dernière modification RSVP par membre (`memberId` → Timestamp).
  static const String rsvpUpdatedAt = 'rsvpUpdatedAt';

  /// Première réponse RSVP par membre (écrite une fois, jamais supprimée).
  static const String rsvpFirstAt = 'rsvpFirstAt';

  /// Première vue de l'événement sur la home par membre (`memberId` → Timestamp).
  static const String seenAt = 'seenAt';
  static const String attendance = 'attendance';
  static const String creatorId = 'creatorId';
  static const String canceled = 'canceled';

  /// Événement d'exemple du guide de lancement du club : jamais notifié,
  /// visible de son seul créateur, absent du journal d'activité.
  static const String guideExample = 'guideExample';

  /// Rappel 7 jours avant (event important : tournoi, AG…).
  static const String importantReminder = 'importantReminder';
  static const String reminderSentJ7 = 'reminderSentJ7';
  static const String reminderSentJ2 = 'reminderSentJ2';
  static const String reminderSentDay = 'reminderSentDay';
  static const String lastManualPushAt = 'lastManualPushAt';

  // teams/{teamId} (+ practiceLocations.category)
  static const String teamId = 'teamId';
  static const String teamName = 'teamName';
  static const String maxUses = 'maxUses';
  static const String useCount = 'useCount';
  static const String category = 'category';
  static const String categoryCustom = 'categoryCustom';
  static const String playerIds = 'playerIds';
  static const String coachIds = 'coachIds';
  static const String pendingPlayerIds = 'pendingPlayerIds';

  /// Sparrings d'une équipe (sous-ensemble de `playerIds`) : non convoqués
  /// par défaut aux matchs.
  static const String sparringIds = 'sparringIds';

  // Vestiaire : teams/{teamId}.lockerSpicyTrophies et clubs/{clubId}/lockerStats
  // (écrits par les Functions)
  static const String lockerSpicyTrophies = 'lockerSpicyTrophies';
  static const String trophies = 'trophies';
  static const String players = 'players';
  static const String windowStart = 'windowStart';
  static const String windowEnd = 'windowEnd';
  static const String computedAt = 'computedAt';
  static const String value = 'value';
  static const String starts = 'starts';
  static const String bench = 'bench';
  static const String streak = 'streak';
  static const String bestStreak = 'bestStreak';
  static const String convoked = 'convoked';
  static const String yes = 'yes';
  static const String absences = 'absences';
  static const String presence = 'presence';
  static const String convocations = 'convocations';
  static const String teamPresence = 'teamPresence';
  static const String teamAbsence = 'teamAbsence';
  static const String teamWinStreak = 'teamWinStreak';
  static const String tribe = 'tribe';
  static const String pillar = 'pillar';
  static const String people = 'people';

  // Vestiaire : réactivité et usage (lockerStats/{teamId}.players.<id>,
  // .trophies et .usageOptedCount)
  static const String reactivity = 'reactivity';
  static const String avgLeadSec = 'avgLeadSec';
  static const String usage = 'usage';
  static const String quickest = 'quickest';
  static const String slowest = 'slowest';
  static const String mostTime = 'mostTime';
  static const String mostOpens = 'mostOpens';
  static const String usageOptedCount = 'usageOptedCount';

  /// `lockerStats/{teamId}.summary.winStreak` : série de victoires de la saison.
  static const String winStreak = 'winStreak';

  /// `users/{uid}.usageStatsOptIn` (écrit par la callable `setUsageStatsOptIn`)
  /// et charge utile `{ enabled }` de cette callable.
  static const String usageStatsOptIn = 'usageStatsOptIn';
  static const String usageOptInEnabled = 'enabled';

  /// `users/{uid}/usageDays/{yyyymmdd}` (et `players.<id>.usage`).
  static const String usageSeconds = 'seconds';
  static const String usageOpens = 'opens';

  // Clicker : lockerClicker/{memberId} et lockerStats/{teamId}/clicker/records
  // (écrits par les Functions), charges utiles des callables
  static const String clickerLastWeek = 'lastWeek';
  static const String clickerGameId = 'gameId';
  static const String clickerGameSubmitted = 'gameSubmitted';
  static const String clickerBest = 'best';
  static const String clickerBestAt = 'bestAt';
  static const String clickerSeasonKey = 'seasonKey';
  static const String clickerPlays = 'plays';
  static const String clickerEntries = 'entries';
  static const String clickerAt = 'at';
  static const String clickerTaps = 'taps';
  static const String clickerDurationMs = 'durationMs';
  static const String clickerAccepted = 'accepted';

  /// `lockerStats/_club.teams` : nom de chaque équipe, par id.
  static const String lockerTeams = 'teams';
  static const String photoUrl = 'photoUrl';
  static const String messagingLink = 'messagingLink';
  static const String parentsMessagingLink = 'parentsMessagingLink';

  // teams/{teamId}.federation (lien FFVB, écrit par les Functions)
  static const String federation = 'federation';
  static const String provider = 'provider';
  static const String url = 'url';
  static const String season = 'season';
  static const String pool = 'pool';
  static const String poolLabel = 'poolLabel';
  static const String teamKey = 'teamKey';
  static const String lastSyncAt = 'lastSyncAt';
  static const String lastSyncStatus = 'lastSyncStatus';
  static const String lastSyncError = 'lastSyncError';

  /// Payload / réponse de `unlinkTeamFederation`.
  static const String deleteImportedMatches = 'deleteImportedMatches';
  static const String deletedMatches = 'deletedMatches';

  // teams/{teamId}/federation/{standings|matches}
  static const String rows = 'rows';
  static const String matches = 'matches';
  static const String fetchedAt = 'fetchedAt';
  static const String key = 'key';
  static const String rank = 'rank';

  /// Rang avant les matchs de la semaine (flèches du classement).
  static const String previousRank = 'previousRank';

  /// Points avant les matchs de la semaine (« +n » du classement).
  static const String previousPoints = 'previousPoints';

  /// Date où la référence de la semaine (rang, points) a été figée.
  static const String rankFrozenAt = 'rankFrozenAt';

  static const String points = 'points';
  static const String played = 'played';
  static const String drawn = 'drawn';
  static const String scoreFor = 'scoreFor';
  static const String scoreAgainst = 'scoreAgainst';
  static const String bonusOffensive = 'bonusOffensive';
  static const String bonusDefensive = 'bonusDefensive';
  static const String recentResults = 'recentResults';
  static const String won = 'won';
  static const String lost = 'lost';
  static const String forfeits = 'forfeits';
  static const String wins30 = 'wins30';
  static const String wins31 = 'wins31';
  static const String wins32 = 'wins32';
  static const String losses23 = 'losses23';
  static const String losses13 = 'losses13';
  static const String losses03 = 'losses03';
  static const String setsFor = 'setsFor';
  static const String setsAgainst = 'setsAgainst';
  static const String pointsFor = 'pointsFor';
  static const String pointsAgainst = 'pointsAgainst';
  static const String round = 'round';
  static const String time = 'time';
  static const String homeKey = 'homeKey';
  static const String homeName = 'homeName';
  static const String awayKey = 'awayKey';
  static const String awayName = 'awayName';
  static const String venue = 'venue';
  static const String home = 'home';
  static const String away = 'away';
  static const String sets = 'sets';
  static const String forfeit = 'forfeit';

  // events/{eventId} synchronisés depuis la fédération
  static const String source = 'source';
  static const String externalMatchId = 'externalMatchId';
  static const String opponentName = 'opponentName';
  static const String score = 'score';
  static const String scoreUs = 'us';
  static const String scoreThem = 'them';
  /// Patch FFVB en attente tant que l’event reste annulé.
  static const String federationPendingChange = 'federationPendingChange';
  static const String pendingPatch = 'pendingPatch';
  static const String recipientMemberIds = 'recipientMemberIds';
  /// Destinataires d'une notice qui ne l'ont pas encore traitée (requêtée).
  static const String pendingMemberIds = 'pendingMemberIds';
  static const String ackedBy = 'ackedBy';
  static const String kind = 'kind';

  // Outils d'entraînement (events/{eventId}/trainingPlans | trainingFeedback…)
  /// `events.trainingFeedbackSentBy` : coachs ayant envoyé leur retour
  /// (écrit par la callable `sendTrainingFeedback`).
  static const String trainingFeedbackSentBy = 'trainingFeedbackSentBy';
  static const String coachUid = 'coachUid';
  static const String coachName = 'coachName';
  static const String levelRating = 'levelRating';
  static const String engagementRating = 'engagementRating';
  static const String collectiveMessage = 'collectiveMessage';
  static const String playerMessages = 'playerMessages';
  static const String playerMessageCount = 'playerMessageCount';
  static const String drillOrder = 'drillOrder';
  static const String durationMin = 'durationMin';
  static const String instructions = 'instructions';
  static const String board = 'board';
  static const String boards = 'boards';
  static const String strokes = 'strokes';
  static const String tokens = 'tokens';
  // users/{uid}/trainingFeedbackState/{clubId}_{eventId}
  /// Coach qui a renoncé au retour de la séance (« flemme »).
  static const String skipped = 'skipped';

  /// Fiche lue → coachs dont le retour a été lu.
  static const String seen = 'seen';

  // announcements
  static const String announcementId = 'announcementId';
  static const String senderId = 'senderId';
  static const String senderFirstName = 'senderFirstName';
  static const String senderLastName = 'senderLastName';
  static const String targetType = 'targetType';
  static const String targetIds = 'targetIds';
  static const String durationDays = 'durationDays';
  static const String endsAt = 'endsAt';
  static const String closedAt = 'closedAt';
  static const String closedBy = 'closedBy';
  static const String dismissedAnnouncementIds = 'dismissedAnnouncementIds';

  // clubs/{clubId}/equipment/{itemId} — inventaire simple (pas de prêts MVP)
  static const String quantity = 'quantity';
  static const String condition = 'condition';
  static const String assignedTeamId = 'assignedTeamId';
  static const String notes = 'notes';
  static const String updatedBy = 'updatedBy';

  // equipment.condition
  static const String equipmentConditionOk = 'ok';
  static const String equipmentConditionUse = 'use';
  static const String equipmentConditionHs = 'hs';

  // clubs/{clubId}.coachPermissions — capacités des coachs d'équipe ; les
  // clés de la map sont les `CoachFlag.id` (models/club_permission.dart).
  static const String coachPermissions = 'coachPermissions';

  // fee_seasons / member_fees
  static const String seasonLabel = 'seasonLabel';
  static const String isActive = 'isActive';
  static const String currency = 'currency';
  static const String paymentDeadlineAt = 'paymentDeadlineAt';
  static const String paymentInstructions = 'paymentInstructions';
  static const String paymentMethods = 'paymentMethods';
  static const String iban = 'iban';
  static const String tiers = 'tiers';
  static const String tierId = 'tierId';
  static const String amountCents = 'amountCents';
  static const String memberDisplayName = 'memberDisplayName';
  static const String feeStatus = 'status';
  static const String notesAdmin = 'notesAdmin';
  static const String paidAt = 'paidAt';
  static const String markedBy = 'markedBy';
  static const String markedAt = 'markedAt';
  static const String createdBy = 'createdBy';
  static const String nameKey = 'nameKey';
  static const String slots = 'slots';
  static const String liberoId = 'liberoId';

  /// Formation d'une compo hors volley (ex. `foot11_433`).
  static const String formation = 'formation';
  static const String sourceLineupId = 'sourceLineupId';
  static const String sourceLineupName = 'sourceLineupName';
  static const String paidVia = 'paidVia';
  static const String paymentProvider = 'paymentProvider';
  static const String externalPaymentId = 'externalPaymentId';
  static const String externalOrderId = 'externalOrderId';
  static const String checkoutIntentId = 'checkoutIntentId';
  static const String amountPaidCents = 'amountPaidCents';
  static const String amountPaidCentsBefore = 'amountPaidCentsBefore';
  static const String amountPaidCentsAfter = 'amountPaidCentsAfter';
  static const String deltaCents = 'deltaCents';
  static const String statusAfter = 'statusAfter';
  static const String actorUid = 'actorUid';
  static const String actorDisplayName = 'actorDisplayName';
  static const String count = 'count';
  static const String summary = 'summary';
  static const String entityIds = 'entityIds';
  static const String sessionId = 'sessionId';
  static const String aidId = 'aidId';
  static const String aidLabel = 'aidLabel';
  static const String aidAmountCents = 'aidAmountCents';
  static const String note = 'note';
  static const String aids = 'aids';
  static const String installmentCount = 'installmentCount';
  static const String offlineMethod = 'offlineMethod';
  static const String receiptUrl = 'receiptUrl';
  static const String helloAssoOrganizationSlug = 'helloAssoOrganizationSlug';
  static const String onlinePaymentEnabled = 'onlinePaymentEnabled';
  static const String stripeConnectedAccountId = 'stripeConnectedAccountId';
  static const String stripeConnectStatus = 'stripeConnectStatus';
  static const String promoCode = 'promoCode';
  static const String validatedBy = 'validatedBy';
  static const String validatedAt = 'validatedAt';
  static const String id = 'id';
  static const String label = 'label';

  // invitations (dénormalisé), messages
  static const String clubName = 'clubName';
  static const String clubSport = 'clubSport';
  static const String message = 'message';

  // clubs/{clubId}/conversations/{convId}
  static const String systemKey = 'systemKey';
  static const String titleOverride = 'titleOverride';
  static const String participantUids = 'participantUids';

  /// Map uid → profil (nom, rôle, avatar), écrite par les Functions uniquement.
  static const String participantProfiles = 'participantProfiles';
  static const String writePolicy = 'writePolicy';
  static const String lastMessageAt = 'lastMessageAt';
  static const String lastMessagePreview = 'lastMessagePreview';
  static const String lastSenderUid = 'lastSenderUid';
  static const String lastSenderFirstName = 'lastSenderFirstName';
  static const String lastSenderRole = 'lastSenderRole';
  static const String categoryKey = 'categoryKey';

  // messages
  static const String storagePath = 'storagePath';
  static const String downloadUrl = 'downloadUrl';
  static const String thumbUrl = 'thumbUrl';
  static const String width = 'width';
  static const String height = 'height';
  static const String deletedAt = 'deletedAt';
  static const String deletedByUid = 'deletedByUid';
  static const String editedAt = 'editedAt';
  static const String reactions = 'reactions';
  static const String senderUid = 'senderUid';
  static const String text = 'text';
  static const String pollQuestion = 'pollQuestion';
  static const String pollOptions = 'pollOptions';
  static const String pollVotes = 'pollVotes';

  /// `uid → {at, edited}` : heure du dernier vote de chaque membre.
  static const String pollVoteTimes = 'pollVoteTimes';
  static const String pollVoteAt = 'at';
  static const String pollVoteEdited = 'edited';
  static const String pollAllowMultiple = 'pollAllowMultiple';
  static const String replyToMessageId = 'replyToMessageId';
  static const String replyToText = 'replyToText';
  static const String replyToSenderUid = 'replyToSenderUid';

  // users/{uid}/chatState/{clubId}_{convId}
  static const String muted = 'muted';
  static const String favorite = 'favorite';
  static const String lastReadAt = 'lastReadAt';
  static const String unreadCount = 'unreadCount';

  // app_config/mobile — version minimale exigée (mise à jour obligatoire)
  static const String minVersionAndroid = 'minVersionAndroid';
  static const String minVersionIos = 'minVersionIos';
}

/// Types de conversation chat MVP.
abstract final class ChatConversationTypes {
  static const String team = 'team';
  static const String parents = 'parents';
  static const String staff = 'staff';
  static const String club = 'club';
  static const String category = 'category';
  static const String dm = 'dm';
  static const String coachGroup = 'coach_group';
}

/// Qui peut écrire dans une conversation.
abstract final class ChatWritePolicies {
  static const String open = 'open';
  static const String adminsOnly = 'admins_only';
  static const String coachesAndAdmins = 'coaches_and_admins';
}

/// Types de message chat MVP.
abstract final class ChatMessageTypes {
  static const String text = 'text';
  static const String image = 'image';
  static const String poll = 'poll';
}

/// Statuts invitation.
abstract final class InvitationStatus {
  static const String pending = 'pending';
  static const String accepted = 'accepted';
  static const String declined = 'declined';
  static const String expired = 'expired';
}

/// `invitations.type` — membre, parent, ou code d’équipe multi-usage.
abstract final class InvitationTypes {
  static const String member = 'member';
  static const String guardian = 'guardian';
  static const String team = 'team';
}

/// Limites code d’équipe multi-usage (aligné `TEAM_INVITE_*` Functions).
abstract final class TeamInviteLimits {
  static const int maxUses = 30;
  static const int ttlDays = 7;
}

/// `guardians.relation` / `parentLinks.relation`. V1 : uniquement [parent].
abstract final class GuardianRelations {
  static const String parent = 'parent';
  static const String grandparent = 'grandparent';
  static const String tutor = 'tutor';
}

/// `guardians.status` / `parentLinks.status`.
abstract final class GuardianStatuses {
  static const String pending = 'pending';
  static const String active = 'active';
  static const String revoked = 'revoked';
}

/// États inventaire équipement (`equipment.condition`).
abstract final class EquipmentConditions {
  static const String ok = FirestoreFields.equipmentConditionOk;
  static const String use = FirestoreFields.equipmentConditionUse;
  static const String hs = FirestoreFields.equipmentConditionHs;
}

/// Statuts cotisation membre (member_fees).
abstract final class MemberFeeStatuses {
  static const String aPayer = 'a_payer';
  static const String partiel = 'partiel';
  static const String paye = 'paye';
  static const String exonere = 'exonere';
}

/// Moyens de paiement cotisation (saison + validation hors-ligne).
abstract final class FeePaymentMethods {
  static const String virement = 'virement';
  static const String cheque = 'cheque';
  static const String especes = 'especes';
  static const String ancv = 'ancv';
  static const String chequesVacances = 'cheques_vacances';
  static const String carteBancaire = 'carte_bancaire';

  static const List<String> all = [
    carteBancaire,
    virement,
    cheque,
    especes,
    ancv,
    chequesVacances,
  ];

  /// Moyens utilisables pour une validation manuelle trésorier.
  static const List<String> offline = [
    cheque,
    especes,
    virement,
    ancv,
    chequesVacances,
  ];

  /// Options affichées dans la config admin saison.
  /// [includeOnlineCard] : CB HelloAsso (uniquement si paiement live activé).
  static List<String> seasonConfigOptions({required bool includeOnlineCard}) {
    if (includeOnlineCard) return List<String>.from(all);
    return all.where((method) => method != carteBancaire).toList();
  }

  /// Retire la CB HelloAsso d’une liste persistée (ex. saison créée sur le portail).
  static List<String> withoutOnlineCard(Iterable<String> methods) {
    return methods.where((method) => method != carteBancaire).toList();
  }

  static String label(String key) => AppCopy.fees.paymentMethod(key);
}

/// Objectifs d'usage club (assistant création).
abstract final class ClubObjectives {
  static const String planning = 'planning';
  static const String attendance = 'attendance';
  static const String fees = 'fees';
  static const String equipment = 'equipment';
  static const String communication = 'communication';
  static const String members = 'members';
  static const String teams = 'teams';
  static const String documents = 'documents';
  static const String parents = 'parents';
  static const String stats = 'stats';

  /// Conservé pour lecture de clubs créés avant le retrait des tournois.
  static const String tournamentsLegacy = 'tournaments';

  static const List<String> all = [
    planning,
    attendance,
    fees,
    equipment,
    communication,
    members,
    teams,
    documents,
    parents,
    stats,
  ];

  static String label(String key) => switch (key) {
    planning => 'Planning & événements',
    attendance => 'Présences',
    fees => 'Cotisations',
    equipment => 'Équipement',
    communication => 'Annonces',
    members => 'Gestion des membres',
    teams => 'Équipes & catégories',
    documents => 'Documents',
    parents => 'Espace parents',
    stats => 'Statistiques',
    tournamentsLegacy => 'Tournois',
    _ => key,
  };

  static String subtitle(String key) => switch (key) {
    planning => 'Entraînements, matchs et convocations',
    attendance => 'Suivi des présences et absences',
    fees => 'Gestion des paiements et relances',
    equipment => 'Inventaire et prêts de matériel',
    communication => 'Infos club, rappels et actualités',
    members => 'Fiches, droits et invitations',
    teams => 'U15, seniors, groupes d\'entraînement',
    documents => 'Statuts, assurances, autorisations',
    parents => 'Suivi des enfants, infos famille',
    stats => 'Tableaux de bord et suivi de saison',
    tournamentsLegacy => 'Organisation de tournois',
    _ => '',
  };
}

/// Sports proposés à la création de club.
abstract final class ClubSports {
  static const List<String> all = [
    'Football',
    'Basketball',
    'Volleyball',
    'Handball',
    'Rugby',
    'Tennis',
    'Natation',
    'Athlétisme',
    'Judo',
    'Escrime',
    'Aviron',
    'Autre',
  ];
}
