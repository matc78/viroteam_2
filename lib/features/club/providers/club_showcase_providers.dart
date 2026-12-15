import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_access_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_audience_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_detail_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_overview_providers.dart';
import 'package:viro_team_v2/features/club/providers/guardian_scope_providers.dart';
import 'package:viro_team_v2/features/club/utils/club_menu_sections.dart';
import 'package:viro_team_v2/features/club/utils/club_showcase_pills.dart';
import 'package:viro_team_v2/features/club/widgets/club_showcase_header.dart';
import 'package:viro_team_v2/features/fees/providers/fee_providers.dart';
import 'package:viro_team_v2/features/members/providers/my_parent_providers.dart';
import 'package:viro_team_v2/features/planning/providers/planning_notice_providers.dart';
import 'package:viro_team_v2/features/teams/providers/team_providers.dart';
import 'package:viro_team_v2/models/club_permission.dart';
import 'package:viro_team_v2/services/analytics_identity.dart';

/// Pastilles de l'en-tête de la fiche club pour le compte connecté
/// ([buildClubShowcasePills]) : sa fiche, et « Parent » s'il suit un enfant
/// du club (autre que lui-même).
final clubShowcasePillsProvider =
    Provider.family<List<ClubShowcaseRolePill>, String>((ref, clubId) {
  final member = ref.watch(clubMemberProvider(clubId)).value;
  final user = ref.watch(viroUserProvider).value;
  final isParent =
      user?.activeParentLinksInClub(clubId).any(
        (link) => link.memberId != member?.memberId,
      ) ??
      false;
  return buildClubShowcasePills(
    member: member,
    teams: ref.watch(clubTeamsProvider(clubId)).value ?? const [],
    isParent: isParent,
  );
});

/// Sections du menu de la fiche club pour le compte connecté, avec leurs
/// pastilles : avis de planning à traiter, demandes d'équipe en attente,
/// cotisation à régler (la sienne, ou celle de l'enfant sélectionné pour un
/// parent sans fiche).
final clubMenuSectionsProvider = Provider.autoDispose
    .family<List<ClubMenuSection>, String>((ref, clubId) {
  final member = ref.watch(clubMemberProvider(clubId)).value;
  final guardianOnly =
      member == null && ref.watch(isGuardianOnlyInClubProvider(clubId));
  final access = ref.watch(clubAccessProvider(clubId));

  final feeMemberId = guardianOnly
      ? ref.watch(selectedClubAudienceProvider(clubId))?.memberId
      : member?.memberId;
  final feeData = feeMemberId == null
      ? null
      : ref
            .watch(myFeeProvider((clubId: clubId, memberId: feeMemberId)))
            .value;
  final season = feeData?.season;
  final fee = feeData?.fee;
  final feeDue =
      season != null &&
      fee != null &&
      summarizeFee(fee, season).kind == ClubFeeSummaryKind.due;

  final planningNotices = member == null
      ? 0
      : ref
                .watch(
                  pendingPlanningNoticesProvider((
                    clubId: clubId,
                    memberId: member.memberId,
                  )),
                )
                .value
                ?.length ??
            0;
  final pendingMembers = access.canOpenMembers
      ? ref.watch(pendingTeamMembersProvider(clubId)).value?.length ?? 0
      : 0;

  return buildClubMenuSections(
    access: access,
    member: member,
    hasActiveSeason: ref.watch(activeSeasonProvider(clubId)).value != null,
    guardianOnly: guardianOnly,
    badges: ClubMenuBadges(
      pendingMembers: pendingMembers,
      planningNotices: planningNotices,
      feeDue: feeDue,
    ),
    hasUnder15Team: ref.watch(myHasUnder15TeamProvider(clubId)) ?? false,
  );
});

/// Rôle envoyé avec les événements de la fiche club ([analyticsActiveRole]) :
/// badge principal de sa fiche, `parent` pour un parent sans fiche (comme
/// l'ancienne vue famille), `none` sinon. Jamais d'identifiant ni de nom.
final clubAnalyticsRoleProvider = Provider.family<String, String>((
  ref,
  clubId,
) {
  final member = ref.watch(clubMemberProvider(clubId)).value;
  if (member == null && ref.watch(isGuardianOnlyInClubProvider(clubId))) {
    return ChatBadgeIds.parent;
  }
  return analyticsActiveRole(
    hasMemberDoc: member != null,
    badge: member?.primaryBadge,
  );
});
