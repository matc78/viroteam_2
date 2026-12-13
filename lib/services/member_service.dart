import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:viro_team_v2/config/project_config.dart';
import 'package:viro_team_v2/constants/firestore_fields.dart';
import 'package:viro_team_v2/models/club.dart';
import 'package:viro_team_v2/models/club_invitation.dart';
import 'package:viro_team_v2/models/club_member.dart';
import 'package:viro_team_v2/services/club_activity_service.dart';
import 'package:viro_team_v2/services/member/member_account_operations.dart';
import 'package:viro_team_v2/services/member/member_add_result.dart';
import 'package:viro_team_v2/services/member/member_invitation_operations.dart';
import 'package:viro_team_v2/services/member/member_parent_models.dart';
import 'package:viro_team_v2/services/member/member_parents_loader.dart';
import 'package:viro_team_v2/services/member/member_paths.dart';
import 'package:viro_team_v2/services/member/member_roster_loader.dart';
import 'package:viro_team_v2/features/club/models/club_activity_event.dart';
import 'package:viro_team_v2/utils/email_validation.dart';
import 'package:viro_team_v2/utils/firestore_instance.dart';
import 'package:viro_team_v2/utils/invite_message.dart';
import 'package:viro_team_v2/utils/person_data_format.dart';
import 'package:viro_team_v2/models/club_permission.dart';

// Réexports : les modèles publics historiques du service restent importables
// depuis `services/member_service.dart` par tous les appelants existants.
export 'package:viro_team_v2/services/member/member_add_result.dart';
export 'package:viro_team_v2/services/member/member_parent_models.dart';

/// Facade des opérations membres : la liste des membres et les parents sont
/// chargés par [MemberRosterLoader] / [fetchClubParentsFromFirestore]
/// (`lib/services/member/`), les invitations et opérations de compte par
/// [MemberInvitationOperations] / [MemberAccountOperations].
class MemberService {
  MemberService({
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
    ClubActivityService? activityService,
  })  : _db = firestore ?? appFirestore,
        _activity =
            activityService ?? ClubActivityService(firestore: firestore) {
    final cloudFunctions =
        functions ?? FirebaseFunctions.instanceFor(region: 'europe-west1');
    _invitationOperations = MemberInvitationOperations(
      firestore: _db,
      normalizeEmail: requireNormalizedEmail,
    );
    _accountOperations = MemberAccountOperations(
      firestore: _db,
      functions: cloudFunctions,
    );
    _rosterLoader = MemberRosterLoader(firestore: _db);
  }

  final FirebaseFirestore _db;
  final ClubActivityService _activity;
  late final MemberInvitationOperations _invitationOperations;
  late final MemberAccountOperations _accountOperations;
  late final MemberRosterLoader _rosterLoader;

  /// Valide et normalise l'e-mail obligatoire d'une invitation membre
  /// (trim + minuscules). Lève [ArgumentError] si vide ou mal formé.
  static String requireNormalizedEmail(String? rawEmail) {
    final emailError = requiredEmailError(rawEmail ?? '');
    if (emailError != null) {
      throw ArgumentError(emailError);
    }
    return normalizeEmail(rawEmail!);
  }

  CollectionReference<Map<String, dynamic>> _invitations(String clubId) => _db
      .collection(ProjectConfig.clubsCollection)
      .doc(clubId)
      .collection(ProjectConfig.invitationsSubcollection);

  /// Liste des membres : admin → coach → joueur, puis prénom A→Z.
  ///
  /// [enrichPendingInvites] : charge le code d’invitation (écran membres /
  /// coach). À laisser `false` pour planning / joueur (rules invitations).
  Stream<List<ClubMember>> watchClubMembers(
    String clubId, {
    bool enrichPendingInvites = false,
  }) =>
      _rosterLoader.watchClubMembers(
        clubId,
        enrichPendingInvites: enrichPendingInvites,
      );

  /// Crée une fiche membre pré-remplie (sans droit) et son invitation
  /// `pending`. Les droits s'attribuent ensuite par un admin
  /// ([updateMemberPermissions]) ; la place dans une équipe, via l'équipe.
  ///
  /// [email] est obligatoire : l'invitation ne pourra être acceptée que par
  /// ce compte. Il est normalisé (trim + minuscules) et écrit sur
  /// l'invitation (`email`) et la fiche (`snapshot.email`).
  ///
  /// [logActivity] : false pour les imports bulk (log agrégé côté appelant).
  Future<AddMemberResult> addMemberWithInvitation({
    required String clubId,
    required String firstName,
    required String lastName,
    required String sentByUid,
    required Club club,
    required String email,
    bool logActivity = true,
  }) async {
    final trimmedFirst = formatFirstName(firstName);
    final trimmedLast = formatLastName(lastName);
    final normalizedEmail = requireNormalizedEmail(email);

    final memberRef = clubMembersCollection(_db, clubId).doc();
    final inviteRef = _invitations(clubId).doc();
    final clubRef = _db.collection(ProjectConfig.clubsCollection).doc(clubId);
    final code = generateInviteCode();
    final expiresAt = DateTime.now().add(const Duration(days: 7));
    final displayName = '$trimmedFirst $trimmedLast';
    final snapshot = <String, dynamic>{
      FirestoreFields.displayName: displayName,
      FirestoreFields.email: normalizedEmail,
    };

    await _db.runTransaction((tx) async {
      final clubSnap = await tx.get(clubRef);
      final memberCount =
          (clubSnap.data()?[FirestoreFields.memberCount] as num?)?.toInt() ?? 0;

      tx.set(memberRef, {
        FirestoreFields.status: 'active',
        FirestoreFields.firstName: trimmedFirst,
        FirestoreFields.lastName: trimmedLast,
        FirestoreFields.snapshot: snapshot,
        FirestoreFields.activeInvitationId: inviteRef.id,
        FirestoreFields.playerInfo: {FirestoreFields.license: ''},
        FirestoreFields.joinedAt: FieldValue.serverTimestamp(),
        FirestoreFields.updatedAt: FieldValue.serverTimestamp(),
      });

      tx.set(inviteRef, {
        FirestoreFields.code: code,
        FirestoreFields.type: InvitationTypes.member,
        FirestoreFields.status: InvitationStatus.pending,
        FirestoreFields.email: normalizedEmail,
        FirestoreFields.memberId: memberRef.id,
        FirestoreFields.sentBy: sentByUid,
        FirestoreFields.sentAt: FieldValue.serverTimestamp(),
        FirestoreFields.expiresAt: Timestamp.fromDate(expiresAt),
        FirestoreFields.clubName: club.name,
        FirestoreFields.clubSport: club.sport,
        FirestoreFields.firstName: trimmedFirst,
        FirestoreFields.lastName: trimmedLast,
      });

      tx.update(clubRef, {
        FirestoreFields.memberCount: memberCount + 1,
        FirestoreFields.updatedAt: FieldValue.serverTimestamp(),
      });

      if (logActivity) {
        _activity.appendToTransaction(
          tx: tx,
          clubId: clubId,
          type: ClubActivityTypes.membersAdded,
          actorUid: sentByUid,
          count: 1,
          summary: displayName,
          entityIds: [memberRef.id],
        );
      }
    });

    final member = ClubMember(
      memberId: memberRef.id,
      status: 'active',
      firstName: trimmedFirst,
      lastName: trimmedLast,
      displayName: displayName,
      email: normalizedEmail,
      joinedAt: DateTime.now(),
      activeInvitationId: inviteRef.id,
      pendingInviteCode: code,
      pendingInviteExpiresAt: expiresAt,
    );

    final invitation = ClubInvitation(
      id: inviteRef.id,
      clubId: clubId,
      code: code,
      status: InvitationStatus.pending,
      memberId: memberRef.id,
      email: normalizedEmail,
      sentBy: sentByUid,
      sentAt: DateTime.now(),
      expiresAt: expiresAt,
      clubName: club.name,
      clubSport: club.sport,
      firstName: trimmedFirst,
      lastName: trimmedLast,
    );

    return AddMemberResult(member: member, invitation: invitation);
  }

  /// Met à jour prénom / nom / e-mail d’un membre pas encore inscrit.
  ///
  /// L'e-mail est obligatoire (normalisé) et synchronisé sur l’invitation
  /// active si présente : seul ce compte pourra accepter l'invitation.
  Future<void> updatePendingMemberProfile({
    required String clubId,
    required String memberId,
    required String firstName,
    required String lastName,
    required String email,
  }) => _invitationOperations.updatePendingMemberProfile(
    clubId: clubId,
    memberId: memberId,
    firstName: firstName,
    lastName: lastName,
    email: email,
  );

  /// Remplace les droits d'un membre via la callable `setMemberPermissions`
  /// (droit Administrateur exigé, garde « dernier admin » et index
  /// `club.adminIds` gérés côté serveur). Retourne la liste normalisée.
  Future<Set<ClubPermission>> updateMemberPermissions({
    required String clubId,
    required String memberId,
    required Set<ClubPermission> permissions,
  }) => _accountOperations.updateMemberPermissions(
    clubId: clubId,
    memberId: memberId,
    permissions: permissions,
  );

  /// Retire un membre du club via la callable `removeMember`
  /// (fiche, équipes, invitation et `memberClubIds` nettoyés côté
  /// serveur).
  Future<void> removeMember({
    required String clubId,
    required String memberId,
  }) => _accountOperations.removeMember(
    clubId: clubId,
    memberId: memberId,
  );

  /// Parents liés aux fiches du club via `members/{memberId}/guardians`
  /// et invitations `type: guardian` pending. Une entrée = un parent (uid/email).
  Future<List<ClubParentEntry>> fetchClubParents(String clubId) =>
      fetchClubParentsFromFirestore(_db, clubId);

  /// Garantit une invitation `pending` valide pour un membre non inscrit.
  ///
  /// Réutilise le code existant s’il est encore valable, sinon en crée un
  /// nouveau (et expire l’ancien pending). Synchronise aussi `snapshot.email`.
  Future<void> ensureMemberInvitation({
    required String clubId,
    required Club club,
    required ClubMember member,
    required String sentByUid,
    required String email,
  }) => _invitationOperations.ensureMemberInvitation(
    clubId: clubId,
    club: club,
    member: member,
    sentByUid: sentByUid,
    email: email,
  );

  /// Prépare les invitations de plusieurs membres non inscrits (parallèle).
  Future<void> ensureMemberInvitations({
    required String clubId,
    required Club club,
    required List<ClubMember> members,
    required String sentByUid,
  }) => _invitationOperations.ensureMemberInvitations(
    clubId: clubId,
    club: club,
    members: members,
    sentByUid: sentByUid,
  );

  /// Numéro de licence (`playerInfo.license`) d’une fiche membre.
  Future<String> getMemberLicense({
    required String clubId,
    required String memberId,
  }) => _accountOperations.getMemberLicense(
    clubId: clubId,
    memberId: memberId,
  );

  /// Met à jour le numéro de licence (`playerInfo.license`) d'un membre.
  ///
  /// [rawLicense] est optionnelle : vide pour effacer la licence.
  /// Crée `playerInfo` s’il est absent (ex. fiche coach).
  Future<void> updateMemberLicense({
    required String clubId,
    required String memberId,
    required String rawLicense,
  }) => _accountOperations.updateMemberLicense(
    clubId: clubId,
    memberId: memberId,
    rawLicense: rawLicense,
  );

  String inviteMessageFor({
    required Club club,
    required ClubInvitation invitation,
  }) => _invitationOperations.inviteMessageFor(
    club: club,
    invitation: invitation,
  );
}
