
/** Collections Firestore alignées sur ProjectConfig Flutter. */
export const Collections = {
  users: "users",
  clubs: "clubs",
  retourUser: "retour_user",
  members: "members",
  events: "events",
  feeSeasons: "fee_seasons",
  memberFees: "member_fees",
  paymentEvents: "payment_events",
  activityEvents: "activity_events",
  planningNotices: "planning_notices",
  teams: "teams",
  invitations: "invitations",
  guardians: "guardians",
  announcements: "announcements",
  equipment: "equipment",
  conversations: "conversations",
  chatMessages: "messages",
  chatState: "chatState",
  /** `teams/{teamId}/lineups` : bibliothèque de compos d'une équipe. */
  lineups: "lineups",
  /** `events/{eventId}/matchLineups` : compos d'un match, un doc par équipe. */
  matchLineups: "matchLineups",
  /** `matchLineups/{teamId}/coachProposals` : une proposition par coach. */
  coachProposals: "coachProposals",
} as const;

/** Noms de champs Firestore alignés sur FirestoreFields Flutter. */
export const Fields = {
  id: "id",
  uid: "uid",
  email: "email",
  emailNorm: "emailNorm",
  firstName: "firstName",
  lastName: "lastName",
  displayName: "displayName",
  phone: "phone",
  avatarUrl: "avatarUrl",
  notificationPreferences: "notificationPreferences",
  logoUrl: "logoUrl",
  coachPermissions: "coachPermissions",
  canCreateEvents: "canCreateEvents",
  canManageTeamRoster: "canManageTeamRoster",
  canInvitePlayers: "canInvitePlayers",
  canEditMemberLicenses: "canEditMemberLicenses",
  canEditMemberRsvp: "canEditMemberRsvp",
  canPublishTeamAnnouncements: "canPublishTeamAnnouncements",
  /** `members/{id}.coachTeamIds` : équipes entraînées (Functions). */
  coachTeamIds: "coachTeamIds",
  /** `users/{uid}.memberClubIds` : clubs où le compte a une fiche (Functions). */
  memberClubIds: "memberClubIds",
  parentLinks: "parentLinks",
  parentClubIds: "parentClubIds",
  parentTeamIds: "parentTeamIds",
  relation: "relation",
  parentUid: "parentUid",
  invitedBy: "invitedBy",
  revokedAt: "revokedAt",
  permissions: "permissions",
  canView: "canView",
  canRsvp: "canRsvp",
  canPay: "canPay",
  acceptedBy: "acceptedBy",
  acceptedAt: "acceptedAt",
  flags: "flags",
  profileCompleted: "profileCompleted",
  disabled: "disabled",
  /** Accès anticipé messagerie (`users/{uid}.flags.chatMessaging`). */
  chatMessaging: "chatMessaging",
  legal: "legal",
  termsAcceptedAt: "termsAcceptedAt",
  termsVersion: "termsVersion",
  createdAt: "createdAt",
  updatedAt: "updatedAt",
  clubId: "clubId",
  name: "name",
  adminIds: "adminIds",
  memberCount: "memberCount",
  helloAssoOrganizationSlug: "helloAssoOrganizationSlug",
  onlinePaymentEnabled: "onlinePaymentEnabled",
  stripeConnectedAccountId: "stripeConnectedAccountId",
  stripeConnectStatus: "stripeConnectStatus",
  seasonEndDate: "seasonEndDate",
  seasonLabel: "seasonLabel",
  isActive: "isActive",
  currency: "currency",
  paymentDeadlineAt: "paymentDeadlineAt",
  paymentInstructions: "paymentInstructions",
  paymentMethods: "paymentMethods",
  iban: "iban",
  tiers: "tiers",
  tierId: "tierId",
  amountCents: "amountCents",
  label: "label",
  createdBy: "createdBy",
  /** Champ `status` dans `member_fees` (a_payer, partiel, paye, exonere). */
  feeStatus: "status",
  paidAt: "paidAt",
  paidVia: "paidVia",
  paymentProvider: "paymentProvider",
  externalPaymentId: "externalPaymentId",
  amountPaidCents: "amountPaidCents",
  amountPaidCentsBefore: "amountPaidCentsBefore",
  amountPaidCentsAfter: "amountPaidCentsAfter",
  deltaCents: "deltaCents",
  statusAfter: "statusAfter",
  actorUid: "actorUid",
  actorDisplayName: "actorDisplayName",
  count: "count",
  summary: "summary",
  entityIds: "entityIds",
  sessionId: "sessionId",
  aidId: "aidId",
  aidLabel: "aidLabel",
  aidAmountCents: "aidAmountCents",
  note: "note",
  aids: "aids",
  offlineMethod: "offlineMethod",
  markedBy: "markedBy",
  memberDisplayName: "memberDisplayName",
  validatedBy: "validatedBy",
  validatedAt: "validatedAt",
  promoCode: "promoCode",
  notesAdmin: "notesAdmin",
  title: "title",
  type: "type",
  location: "location",
  eventId: "eventId",
  date: "date",
  dateId: "dateId",
  startTime: "startTime",
  endTime: "endTime",
  meetingTime: "meetingTime",
  meetingLocation: "meetingLocation",
  matchVenue: "matchVenue",
  teamIds: "teamIds",
  allTeams: "allTeams",
  teamId: "teamId",
  teamMemberIds: "teamMemberIds",
  /** Joueurs retirés des convoqués d’un event (jamais réintégrés par la synchro roster). */
  excludedMemberIds: "excludedMemberIds",
  playerIds: "playerIds",
  coachIds: "coachIds",
  pendingPlayerIds: "pendingPlayerIds",
  /** Sparrings d’une équipe (⊆ playerIds) : non convoqués par défaut aux matchs. */
  sparringIds: "sparringIds",
  category: "category",
  announcementId: "announcementId",
  rsvp: "rsvp",
  rsvpUpdatedAt: "rsvpUpdatedAt",
  rsvpFirstAt: "rsvpFirstAt",
  seenAt: "seenAt",
  creatorId: "creatorId",
  seriesId: "seriesId",
  importantReminder: "importantReminder",
  canceled: "canceled",
  /** Événement d’exemple du guide de lancement (app) : jamais affiché. */
  guideExample: "guideExample",
  /** Provenance d’un événement importé (`ffvb`, …). */
  source: "source",
  externalMatchId: "externalMatchId",
  opponentName: "opponentName",
  kind: "kind",
  recipientMemberIds: "recipientMemberIds",
  /** Destinataires d’une notice qui ne l’ont pas encore traitée (requêté). */
  pendingMemberIds: "pendingMemberIds",
  ackedBy: "ackedBy",
  memberId: "memberId",
  accountUid: "accountUid",
  /** Uid de l’auteur d’un retour (`retour_user`) ; jamais sur une fiche membre. */
  userId: "userId",
  code: "code",
  /** Champ `status` dans `invitations` (pending, accepted, declined, expired). */
  status: "status",
  clubName: "clubName",
  clubSport: "clubSport",
  sport: "sport",
  city: "city",
  postalCode: "postalCode",
  address: "address",
  description: "description",
  brandColorHex: "brandColorHex",
  practiceLocations: "practiceLocations",
  /** Libellé libre d’un lieu de pratique de catégorie « Autre ». */
  categoryCustom: "categoryCustom",
  objectives: "objectives",
  objectivesLabels: "objectivesLabels",
  memberCountRange: "memberCountRange",
  snapshot: "snapshot",
  activeInvitationId: "activeInvitationId",
  playerInfo: "playerInfo",
  license: "license",
  coachInfo: "coachInfo",
  headCoach: "headCoach",
  expiresAt: "expiresAt",
  sentBy: "sentBy",
  sentAt: "sentAt",
  joinedAt: "joinedAt",
  message: "message",
  senderId: "senderId",
  senderFirstName: "senderFirstName",
  senderLastName: "senderLastName",
  targetType: "targetType",
  targetIds: "targetIds",
  endsAt: "endsAt",
  closedAt: "closedAt",
  closedBy: "closedBy",
  quantity: "quantity",
  condition: "condition",
  assignedTeamId: "assignedTeamId",
  notes: "notes",
  updatedBy: "updatedBy",
  // Chat
  systemKey: "systemKey",
  titleOverride: "titleOverride",
  participantUids: "participantUids",
  /** Map uid → profil (nom, rôle, avatar), écrite par les Functions uniquement. */
  participantProfiles: "participantProfiles",
  writePolicy: "writePolicy",
  lastMessageAt: "lastMessageAt",
  lastMessagePreview: "lastMessagePreview",
  lastSenderUid: "lastSenderUid",
  lastSenderFirstName: "lastSenderFirstName",
  lastSenderRole: "lastSenderRole",
  categoryKey: "categoryKey",
  storagePath: "storagePath",
  downloadUrl: "downloadUrl",
  thumbUrl: "thumbUrl",
  width: "width",
  height: "height",
  deletedAt: "deletedAt",
  deletedByUid: "deletedByUid",
  editedAt: "editedAt",
  reactions: "reactions",
  senderUid: "senderUid",
  text: "text",
  pollQuestion: "pollQuestion",
  pollOptions: "pollOptions",
  pollVotes: "pollVotes",
  /** `uid → {at, edited}` : heure du dernier vote de chaque membre. */
  pollVoteTimes: "pollVoteTimes",
  pollAllowMultiple: "pollAllowMultiple",
  replyToMessageId: "replyToMessageId",
  replyToText: "replyToText",
  replyToSenderUid: "replyToSenderUid",
  muted: "muted",
  favorite: "favorite",
  lastReadAt: "lastReadAt",
  unreadCount: "unreadCount",
  // Compo de match
  slots: "slots",
  liberoId: "liberoId",
  formation: "formation",
  nameKey: "nameKey",
  sourceLineupId: "sourceLineupId",
  sourceLineupName: "sourceLineupName",
} as const;

/** Types de conversation chat MVP. */
export const ChatConversationTypes = {
  team: "team",
  parents: "parents",
  staff: "staff",
  club: "club",
  category: "category",
  dm: "dm",
  coachGroup: "coach_group",
} as const;

/** Qui peut écrire dans une conversation. */
export const ChatWritePolicies = {
  open: "open",
  adminsOnly: "admins_only",
  coachesAndAdmins: "coaches_and_admins",
} as const;

/** Types de message chat MVP. */
export const ChatMessageTypes = {
  text: "text",
  image: "image",
  poll: "poll",
} as const;

/** États d’un item d’inventaire. */
export const EquipmentConditions = {
  ok: "ok",
  use: "use",
  hs: "hs",
} as const;

export type EquipmentCondition =
  (typeof EquipmentConditions)[keyof typeof EquipmentConditions];

/** Statuts cotisation member_fees. */
export const MemberFeeStatuses = {
  aPayer: "a_payer",
  partiel: "partiel",
  paye: "paye",
  exonere: "exonere",
} as const;

/** Statuts justificatif d'aide cotisation. */
export const FeeAidStatuses = {
  pendingProof: "pending_proof",
  validated: "validated",
  rejected: "rejected",
} as const;

/** Canal de règlement cotisation. */
export const FeePaidVia = {
  offline: "offline",
  manual: "manual",
  helloasso: "helloasso",
  inApp: "in_app",
  stripe: "stripe",
} as const;

/** Types d’événements ledger `payment_events`. */
export const FeePaymentEventTypes = {
  offlineCredit: "offline_credit",
  cardCredit: "card_credit",
  adjustAbsolute: "adjust_absolute",
  aidValidated: "aid_validated",
  aidRejected: "aid_rejected",
  markedPaid: "marked_paid",
  exempted: "exempted",
  unexempted: "unexempted",
} as const;

/** Moyens hors-ligne acceptés (aligné Flutter FeePaymentMethods.offline). */
export const OfflinePaymentMethods = [
  "virement",
  "cheque",
  "especes",
  "ancv",
  "cheques_vacances",
] as const;

export type OfflinePaymentMethod = (typeof OfflinePaymentMethods)[number];

/** Clé localStorage du club actif. */
export const ACTIVE_CLUB_STORAGE_KEY = "viro.activeClubId";

/** Clé localStorage de l’espace (bureau vs famille). */
export const ACTIVE_SPACE_STORAGE_KEY = "viro.activeSpace";

/** V1 : un guardian active/pending par fiche enfant. */
export const MAX_ACTIVE_GUARDIANS_PER_MEMBER = 1;

/** Statuts invitation (aligné InvitationStatus Flutter). */
export const InvitationStatus = {
  pending: "pending",
  accepted: "accepted",
  declined: "declined",
  expired: "expired",
} as const;

/** `invitations.type` — membre, parent, ou code d’équipe multi-usage. */
export const InvitationTypes = {
  member: "member",
  guardian: "guardian",
  team: "team",
} as const;

/** Limites code d’équipe multi-usage (aligné `TEAM_INVITE_*` Functions). */
export const TeamInviteLimits = {
  maxUses: 30,
  ttlDays: 7,
} as const;

/** `guardians.relation` / `parentLinks.relation`. V1 : uniquement parent. */
export const GuardianRelations = {
  parent: "parent",
  grandparent: "grandparent",
  tutor: "tutor",
} as const;

/** `guardians.status` / `parentLinks.status`. */
export const GuardianStatuses = {
  pending: "pending",
  active: "active",
  revoked: "revoked",
} as const;

/** Types du journal d’activité club (`activity_events`). */
export const ClubActivityTypes = {
  membersAdded: "members_added",
  membersRemoved: "members_removed",
  invitationsSent: "invitations_sent",
  eventsCreated: "events_created",
  eventCancelled: "event_cancelled",
  eventDeleted: "event_deleted",
  teamCreated: "team_created",
  announcementPublished: "announcement_published",
} as const;

/** Fournisseur d’import calendrier fédération (aligné Functions). */
export const FederationProviders = {
  ffvb: "ffvb",
} as const;

/** Ciblage des annonces club (aligné AnnouncementTargetTypes Flutter). */
export const AnnouncementTargetTypes = {
  allMembers: "Tous les membres",
  teams: "Équipes",
  categories: "Catégories",
  people: "Personnes",
} as const;
