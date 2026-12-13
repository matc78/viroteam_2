import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:viro_team_v2/config/project_config.dart';
import 'package:viro_team_v2/constants/firestore_fields.dart';
import 'package:viro_team_v2/models/club_invitation.dart';
import 'package:viro_team_v2/models/club_member.dart';
import 'package:viro_team_v2/services/member/member_paths.dart';
import 'package:viro_team_v2/utils/firestore_instance.dart';

/// Charge la liste des membres d'un club et l'enrichit (comptes liés via
/// `users`, invitations en attente).
class MemberRosterLoader {
  MemberRosterLoader({FirebaseFirestore? firestore})
      : _db = firestore ?? appFirestore;

  final FirebaseFirestore _db;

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
  }) {
    final members = clubMembersCollection(_db, clubId);
    return members.snapshots().asyncMap((snap) async {
      final baseMembers = snap.docs.map(ClubMember.fromFirestore).toList();
      final membersByAccountUid = await _loadMembersByAccountUid(baseMembers);
      final pendingInvitationsById = enrichPendingInvites
          ? await _loadPendingInvitationsById(clubId)
          : const <String, ClubInvitation>{};

      final members = baseMembers
          .map(
            (member) => _enrichMemberFromPrefetchedData(
              member: member,
              membersByAccountUid: membersByAccountUid,
              pendingInvitationsById: pendingInvitationsById,
              enrichPendingInvites: enrichPendingInvites,
            ),
          )
          .toList();
      members.sort((a, b) {
        final badgeCmp = _badgeRank(a).compareTo(_badgeRank(b));
        if (badgeCmp != 0) return badgeCmp;
        return _sortKeyFirstName(a).compareTo(_sortKeyFirstName(b));
      });
      return members;
    });
  }

  /// Rang de tri : admin, entraîneur, joueur, puis membre.
  static int _badgeRank(ClubMember member) => member.primaryBadge.index;

  static String _sortKeyFirstName(ClubMember member) {
    final first = member.firstName?.trim();
    if (first != null && first.isNotEmpty) {
      return first.toLowerCase();
    }
    final parts = member.fullName.trim().split(RegExp(r'\s+'));
    if (parts.isNotEmpty && parts.first.isNotEmpty) {
      return parts.first.toLowerCase();
    }
    return member.fullName.toLowerCase();
  }

  /// Préfère [primary] s’il est non vide, sinon [fallback] non vide.
  static String? _preferNonEmpty(String? primary, String? fallback) {
    final primaryTrimmed = primary?.trim() ?? '';
    if (primaryTrimmed.isNotEmpty) return primaryTrimmed;
    final fallbackTrimmed = fallback?.trim() ?? '';
    if (fallbackTrimmed.isNotEmpty) return fallbackTrimmed;
    return null;
  }

  ClubMember _enrichMemberFromPrefetchedData({
    required ClubMember member,
    required Map<String, Map<String, dynamic>> membersByAccountUid,
    required Map<String, ClubInvitation> pendingInvitationsById,
    required bool enrichPendingInvites,
  }) {
    var enriched = member;

    final accountUid = member.accountUid?.trim();
    if (accountUid != null && accountUid.isNotEmpty) {
      // Aligné portal / CF : lié seulement si le profil `users` existe.
      final userData = membersByAccountUid[accountUid];
      if (userData != null) {
        enriched = enriched.copyWith(
          hasLinkedAccount: true,
          firstName: _preferNonEmpty(
            enriched.firstName,
            userData[FirestoreFields.firstName] as String?,
          ),
          lastName: _preferNonEmpty(
            enriched.lastName,
            userData[FirestoreFields.lastName] as String?,
          ),
          displayName: _preferNonEmpty(
            enriched.displayName,
            userData[FirestoreFields.displayName] as String?,
          ),
          avatarUrl: enriched.avatarUrl ??
              userData[FirestoreFields.avatarUrl] as String?,
          email: enriched.email ?? userData[FirestoreFields.email] as String?,
        );
      }
    }

    final activeInvitationId = member.activeInvitationId?.trim();
    if (enrichPendingInvites &&
        activeInvitationId != null &&
        activeInvitationId.isNotEmpty) {
      final invite = pendingInvitationsById[activeInvitationId];
      if (invite != null && invite.isPending) {
        enriched = enriched.copyWith(
          pendingInviteCode: invite.code,
          pendingInviteExpiresAt: invite.expiresAt,
          email: enriched.email ?? invite.email,
        );
      }
    }

    return enriched;
  }

  Future<Map<String, Map<String, dynamic>>> _loadMembersByAccountUid(
    List<ClubMember> members,
  ) async {
    final accountUids = members
        .map((member) => member.accountUid?.trim() ?? '')
        .where((uid) => uid.isNotEmpty)
        .toSet()
        .toList();
    if (accountUids.isEmpty) return const {};

    // `users` autorise `get` mais pas `list` : pas de whereIn sur __name__.
    final snaps = await Future.wait(
      accountUids.map(
        (uid) async {
          try {
            return await _db
                .collection(ProjectConfig.usersCollection)
                .doc(uid)
                .get();
          } on FirebaseException catch (error) {
            if (error.code == 'permission-denied') return null;
            rethrow;
          }
        },
      ),
    );

    final membersByUid = <String, Map<String, dynamic>>{};
    for (final userSnap in snaps) {
      if (userSnap == null || !userSnap.exists || userSnap.data() == null) {
        continue;
      }
      membersByUid[userSnap.id] = userSnap.data()!;
    }
    return membersByUid;
  }

  Future<Map<String, ClubInvitation>> _loadPendingInvitationsById(
    String clubId,
  ) async {
    try {
      final pendingInvitesSnap = await _invitations(clubId)
          .where(FirestoreFields.status, isEqualTo: InvitationStatus.pending)
          .get();
      final pendingById = <String, ClubInvitation>{};
      for (final inviteDoc in pendingInvitesSnap.docs) {
        pendingById[inviteDoc.id] = ClubInvitation.fromDocument(inviteDoc);
      }
      return pendingById;
    } on FirebaseException catch (error) {
      if (error.code == 'permission-denied') return const {};
      rethrow;
    }
  }
}
