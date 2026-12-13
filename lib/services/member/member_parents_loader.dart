import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:viro_team_v2/config/project_config.dart';
import 'package:viro_team_v2/constants/firestore_fields.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/models/club_member.dart';
import 'package:viro_team_v2/services/member/member_parent_models.dart';
import 'package:viro_team_v2/services/member/member_paths.dart';

/// Charge les parents liés aux fiches du club via
/// `members/{memberId}/guardians` et invitations `type: guardian` pending.
/// Une entrée = un parent (uid/email).
Future<List<ClubParentEntry>> fetchClubParentsFromFirestore(
  FirebaseFirestore db,
  String clubId,
) async {
  final membersSnap = await clubMembersCollection(db, clubId).get();
  final membersById = <String, ClubMember>{
    for (final memberDoc in membersSnap.docs)
      memberDoc.id: ClubMember.fromFirestore(memberDoc),
  };

  // Une seule lecture des invitations pending du club (évite N requêtes).
  final pendingGuardianByMember =
      <String, QueryDocumentSnapshot<Map<String, dynamic>>>{};
  try {
    final pendingInvitesSnap = await db
        .collection(ProjectConfig.clubsCollection)
        .doc(clubId)
        .collection(ProjectConfig.invitationsSubcollection)
        .where(FirestoreFields.status, isEqualTo: InvitationStatus.pending)
        .get();
    for (final inviteDoc in pendingInvitesSnap.docs) {
      final type = inviteDoc.data()[FirestoreFields.type] as String? ?? '';
      if (type != InvitationTypes.guardian) continue;
      final memberId =
          (inviteDoc.data()[FirestoreFields.memberId] as String?)?.trim() ??
              '';
      if (memberId.isEmpty) continue;
      pendingGuardianByMember.putIfAbsent(memberId, () => inviteDoc);
    }
  } catch (_) {
    // Invites illisibles : on continue avec les seuls guardians.
  }

  // Guardians en parallèle (une requête par membre, sans boucle séquentielle).
  final guardianSnaps = await Future.wait(
    membersSnap.docs.map(
      (memberDoc) => memberDoc.reference
          .collection(ProjectConfig.guardiansSubcollection)
          .get(),
    ),
  );

  final occupyingByMemberIndex =
      <int, QueryDocumentSnapshot<Map<String, dynamic>>>{};
  final parentUids = <String>{};
  for (var index = 0; index < membersSnap.docs.length; index++) {
    final guardiansSnap = guardianSnaps[index];
    QueryDocumentSnapshot<Map<String, dynamic>>? occupying;
    for (final guardianDoc in guardiansSnap.docs) {
      final status =
          guardianDoc.data()[FirestoreFields.status] as String? ?? '';
      if (status == GuardianStatuses.active ||
          status == GuardianStatuses.pending) {
        occupying = guardianDoc;
        break;
      }
    }
    if (occupying != null) {
      occupyingByMemberIndex[index] = occupying;
      parentUids.add(occupying.id);
    }
  }

  // Users parents en parallèle (uids uniques).
  final usersById = <String, Map<String, dynamic>>{};
  if (parentUids.isNotEmpty) {
    // Parent en attente : pas de club commun → profil refusé par les règles.
    final userSnaps = await Future.wait(
      parentUids.map((uid) async {
        try {
          return await db
              .collection(ProjectConfig.usersCollection)
              .doc(uid)
              .get();
        } on FirebaseException catch (error) {
          if (error.code == 'permission-denied') return null;
          rethrow;
        }
      }),
    );
    for (final userSnap in userSnaps) {
      if (userSnap != null && userSnap.exists && userSnap.data() != null) {
        usersById[userSnap.id] = userSnap.data()!;
      }
    }
  }

  final byKey = <String, _ParentAccumulator>{};

  void ensure(
    String key, {
    String? parentUid,
    String? email,
    String? firstName,
    String? lastName,
    String? displayName,
    String? avatarUrl,
  }) {
    final existing = byKey[key];
    if (existing == null) {
      byKey[key] = _ParentAccumulator(
        parentUid: parentUid,
        email: email,
        firstName: firstName,
        lastName: lastName,
        displayName: displayName ?? email ?? AppCopy.common.roleParent,
        avatarUrl: avatarUrl,
      );
      return;
    }
    existing.parentUid ??= parentUid;
    existing.email ??= email;
    existing.firstName ??= firstName;
    existing.lastName ??= lastName;
    existing.avatarUrl ??= avatarUrl;
    if ((existing.displayName.isEmpty ||
            existing.displayName == AppCopy.common.roleParent) &&
        displayName != null &&
        displayName.isNotEmpty) {
      existing.displayName = displayName;
    }
  }

  for (var index = 0; index < membersSnap.docs.length; index++) {
    final memberDoc = membersSnap.docs[index];
    final member = membersById[memberDoc.id]!;
    final childName = member.fullName.trim().isNotEmpty
        ? member.fullName.trim()
        : AppCopy.common.childFallback;
    final pendingInvite = pendingGuardianByMember[member.memberId];
    final inviteData = pendingInvite?.data();
    final occupying = occupyingByMemberIndex[index];

    if (occupying != null) {
      final statusRaw = occupying.data()[FirestoreFields.status] as String? ??
          GuardianStatuses.pending;
      final status = statusRaw == GuardianStatuses.active
          ? GuardianStatuses.active
          : GuardianStatuses.pending;

      String displayName = '';
      String? email;
      String? avatarUrl;
      String? firstName;
      String? lastName;
      final user = usersById[occupying.id];
      if (user != null) {
        firstName = (user[FirestoreFields.firstName] as String?)?.trim();
        lastName = (user[FirestoreFields.lastName] as String?)?.trim();
        displayName =
            (user[FirestoreFields.displayName] as String?)?.trim() ?? '';
        if (displayName.isEmpty) {
          displayName = '${firstName ?? ''} ${lastName ?? ''}'.trim();
        }
        email = user[FirestoreFields.email] as String?;
        avatarUrl = user[FirestoreFields.avatarUrl] as String?;
      }
      if (displayName.isEmpty) displayName = AppCopy.common.roleParent;

      final expiresAt =
          (inviteData?[FirestoreFields.expiresAt] as Timestamp?)?.toDate();
      email ??= (inviteData?[FirestoreFields.email] as String?)?.trim();

      final key = 'uid:${occupying.id}';
      ensure(
        key,
        parentUid: occupying.id,
        email: email,
        firstName: firstName,
        lastName: lastName,
        displayName: displayName,
        avatarUrl: avatarUrl,
      );
      byKey[key]!.children.add(
            ClubParentChildRef(
              memberId: member.memberId,
              displayName: childName,
              status: status,
              parentUid: occupying.id,
              invitationId: pendingInvite?.id,
              invitationCode:
                  (inviteData?[FirestoreFields.code] as String?)?.trim(),
              expiresAt: expiresAt,
            ),
          );
      continue;
    }

    if (pendingInvite == null || inviteData == null) continue;

    final email =
        (inviteData[FirestoreFields.email] as String?)?.trim().toLowerCase();
    if (email == null || email.isEmpty) continue;
    final expiresAt =
        (inviteData[FirestoreFields.expiresAt] as Timestamp?)?.toDate();
    final key = 'email:$email';
    ensure(key, email: email, displayName: email);
    byKey[key]!.children.add(
          ClubParentChildRef(
            memberId: member.memberId,
            displayName: childName,
            status: GuardianStatuses.pending,
            invitationId: pendingInvite.id,
            invitationCode:
                (inviteData[FirestoreFields.code] as String?)?.trim(),
            expiresAt: expiresAt,
          ),
        );
  }

  final entries = <ClubParentEntry>[];
  for (final entry in byKey.entries) {
    final acc = entry.value;
    final hasActive = acc.children.any(
      (c) => c.status == GuardianStatuses.active,
    );
    final status =
        hasActive ? GuardianStatuses.active : GuardianStatuses.pending;
    // Fiche du parent dans le club (members/{uid}), s'il est aussi membre.
    final roster = acc.parentUid != null ? membersById[acc.parentUid!] : null;
    entries.add(
      ClubParentEntry(
        rowKey: entry.key,
        parentUid: acc.parentUid,
        displayName: acc.displayName,
        firstName: acc.firstName,
        lastName: acc.lastName,
        avatarUrl: acc.avatarUrl,
        email: acc.email,
        status: status,
        children: acc.children,
        rosterMemberId: roster?.memberId,
      ),
    );
  }

  entries.sort(
    (a, b) =>
        a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()),
  );
  return entries;
}

class _ParentAccumulator {
  _ParentAccumulator({
    this.parentUid,
    this.email,
    this.firstName,
    this.lastName,
    required this.displayName,
    this.avatarUrl,
  });

  String? parentUid;
  String? email;
  String? firstName;
  String? lastName;
  String displayName;
  String? avatarUrl;
  final children = <ClubParentChildRef>[];
}
