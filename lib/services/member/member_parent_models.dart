import 'package:viro_team_v2/constants/firestore_fields.dart';

/// Un enfant rattaché à un parent (fiche membre + invitation éventuelle).
class ClubParentChildRef {
  const ClubParentChildRef({
    required this.memberId,
    required this.displayName,
    required this.status,
    this.parentUid,
    this.invitationId,
    this.invitationCode,
    this.expiresAt,
  });

  final String memberId;
  final String displayName;
  final String status;
  final String? parentUid;
  final String? invitationId;
  final String? invitationCode;
  final DateTime? expiresAt;

  bool get inviteValid {
    if (status != GuardianStatuses.pending) return true;
    if (expiresAt == null) return true;
    return !expiresAt!.isBefore(DateTime.now());
  }
}

/// Une entrée parent de [MemberService.fetchClubParents] : un parent
/// (uid/e-mail) et ses enfants liés.
class ClubParentEntry {
  const ClubParentEntry({
    required this.rowKey,
    required this.displayName,
    required this.status,
    required this.children,
    this.parentUid,
    this.avatarUrl,
    this.email,
    this.firstName,
    this.lastName,
    this.rosterMemberId,
  });

  final String rowKey;
  final String? parentUid;
  final String displayName;
  final String? firstName;
  final String? lastName;
  final String? avatarUrl;
  final String? email;
  final String status;
  final List<ClubParentChildRef> children;
  final String? rosterMemberId;

  bool get isPending => status == GuardianStatuses.pending;
  bool get isActive => status == GuardianStatuses.active;

  ClubParentChildRef? get primaryPendingChild {
    for (final child in children) {
      if (child.status == GuardianStatuses.pending) return child;
    }
    return null;
  }
}
