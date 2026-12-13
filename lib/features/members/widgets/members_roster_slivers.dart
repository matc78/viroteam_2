import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/members/utils/bulk_invite_flow.dart';
import 'package:viro_team_v2/features/members/utils/member_roster_permissions.dart';
import 'package:viro_team_v2/features/members/utils/parent_status_for_member.dart';
import 'package:viro_team_v2/features/members/widgets/members_section_header.dart';
import 'package:viro_team_v2/features/members/widgets/member_activation_card.dart';
import 'package:viro_team_v2/features/members/widgets/parents_section.dart';
import 'package:viro_team_v2/models/club.dart';
import 'package:viro_team_v2/models/club_member.dart';
import 'package:viro_team_v2/models/club_permission.dart';
import 'package:viro_team_v2/services/member/member_activation.dart';
import 'package:viro_team_v2/widgets/common/viro_empty_error_state.dart';
import 'package:viro_team_v2/widgets/common/viro_filter_chip.dart';
import 'package:viro_team_v2/widgets/common/viro_primary_button.dart';
import 'package:viro_team_v2/widgets/lists/member_list_tile.dart';

/// Slivers du corps de l'écran membres : en-tête de section, onglet Parents
/// ou (recherche, filtres, carte d'activation, bouton « inviter tous »,
/// liste des membres). Extrait de [ClubMembersScreen] pour garder l'écran
/// sous la limite de taille ; l'état reste porté par l'écran.
List<Widget> buildMembersRosterSlivers({
  required String clubId,
  required Club club,
  required List<ClubMember> members,
  required List<ClubMember> filtered,
  required Color accent,
  required MemberRosterPermissions permissions,
  required MembersScreenSection section,
  required MemberActivationStats? activationStats,
  required MemberActivationBucket? activationFilter,
  required bool showActivation,
  required String search,
  required MemberBadge? badgeFilter,
  required bool selectionMode,
  required Set<String> selectedMemberIds,
  required String? currentUid,
  required Map<String, ParentLinkStatus> parentStatusByMemberId,
  required BulkInviteFlow inviteFlow,
  required TextEditingController searchController,
  required ValueChanged<String> onSearchChanged,
  required ValueChanged<MemberBadge?> onBadgeFilterChanged,
  required ValueChanged<MemberActivationBucket?> onActivationFilterChanged,
  required ValueChanged<MembersScreenSection> onSectionChanged,
  required VoidCallback onOpenTeams,
  required VoidCallback onAddMember,
  required void Function(ClubMember member) onEnterSelection,
  required void Function(ClubMember member) onToggleSelection,
  required void Function(ClubMember member) onOpenDetail,
  required void Function(ClubMember member) onOpenPending,
  required void Function(ClubMember member) onEditRights,
  required void Function(ClubMember member) onInviteParent,
  required void Function(ClubMember member) onRemove,
  required Future<bool> Function(ClubMember member) onSendEmailInvite,
}) {
  final canManageMembers = permissions.canManageMembers;
  final eligibleInviteCount = inviteFlow.eligibleMembers(members).length;

  return [
    if (canManageMembers)
      SliverToBoxAdapter(
        child: MembersSectionHeader(
          section: section,
          accentColor: accent,
          onSectionChanged: onSectionChanged,
          onOpenTeams: onOpenTeams,
        ),
      ),
    if (section == MembersScreenSection.parents && canManageMembers)
      SliverToBoxAdapter(
        child: ParentsSection(
          clubId: clubId,
          club: club,
          members: members,
          accentColor: accent,
        ),
      )
    else ...[
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            ViroSpacing.screenHorizontal,
            ViroSpacing.md,
            ViroSpacing.screenHorizontal,
            ViroSpacing.sm,
          ),
          child: TextField(
            controller: searchController,
            decoration: InputDecoration(
              hintText: AppCopy.members.searchMemberHint,
              prefixIcon: ViroIcon(ViroIcons.search),
            ),
            onChanged: onSearchChanged,
          ),
        ),
      ),
      SliverToBoxAdapter(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(
            horizontal: ViroSpacing.screenHorizontal,
          ),
          child: Row(
            children: [
              ViroFilterChip(
                label: AppCopy.common.filterAll,
                selected: badgeFilter == null,
                accent: accent,
                onSelected: (_) => onBadgeFilterChanged(null),
              ),
              const SizedBox(width: ViroSpacing.xs),
              ViroFilterChip(
                label: AppCopy.members.filterPlayers,
                selected: badgeFilter == MemberBadge.player,
                accent: accent,
                onSelected: (_) => onBadgeFilterChanged(MemberBadge.player),
              ),
              const SizedBox(width: ViroSpacing.xs),
              ViroFilterChip(
                label: AppCopy.members.tabCoaches,
                selected: badgeFilter == MemberBadge.coach,
                accent: accent,
                onSelected: (_) => onBadgeFilterChanged(MemberBadge.coach),
              ),
              if (canManageMembers) ...[
                const SizedBox(width: ViroSpacing.xs),
                ViroFilterChip(
                  label: AppCopy.members.filterAdmins,
                  selected: badgeFilter == MemberBadge.admin,
                  accent: accent,
                  onSelected: (_) => onBadgeFilterChanged(MemberBadge.admin),
                ),
              ],
            ],
          ),
        ),
      ),
      if (showActivation && activationStats != null)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              ViroSpacing.screenHorizontal,
              ViroSpacing.md,
              ViroSpacing.screenHorizontal,
              0,
            ),
            child: MemberActivationCard(
              stats: activationStats,
              selected: activationFilter,
              accentColor: accent,
              onSelected: onActivationFilterChanged,
            ),
          ),
        ),
      if (permissions.canInviteAll &&
          !selectionMode &&
          eligibleInviteCount > 0)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              ViroSpacing.screenHorizontal,
              ViroSpacing.md,
              ViroSpacing.screenHorizontal,
              ViroSpacing.xs,
            ),
            child: Builder(
              builder: (context) {
                inviteFlow.syncCooldownTicker(club.lastBulkMemberInviteAt);
                final cooldown =
                    inviteFlow.cooldownRemaining(club.lastBulkMemberInviteAt);
                final onCooldown = cooldown != null;
                final label = inviteFlow.busy
                    ? AppCopy.members.sending
                    : onCooldown
                        ? AppCopy.members.inviteAllRetryIn(
                            BulkInviteFlow.formatCooldown(cooldown),
                          )
                        : AppCopy.members.inviteAllLabel(eligibleInviteCount);
                return ViroPrimaryButton(
                  label: label,
                  isLoading: inviteFlow.busy,
                  onPressed: inviteFlow.busy || onCooldown
                      ? null
                      : () => inviteFlow.inviteAllPending(
                            members,
                            canInviteAll: permissions.canInviteAll,
                          ),
                );
              },
            ),
          ),
        ),
      if (filtered.isEmpty)
        SliverFillRemaining(
          hasScrollBody: false,
          child: search.isNotEmpty ||
                  badgeFilter != null ||
                  activationFilter != null
              ? ViroEmptyState(
                  message: AppCopy.members.emptySearch,
                  icon: ViroIcons.search,
                )
              : ViroEmptyState(
                  message: AppCopy.members.empty,
                  actionLabel: permissions.canAdd
                      ? AppCopy.members.addMemberTitle
                      : null,
                  onAction: permissions.canAdd ? onAddMember : null,
                ),
        )
      else
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            ViroSpacing.screenHorizontal,
            ViroSpacing.sm,
            ViroSpacing.screenHorizontal,
            ViroSpacing.md,
          ),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final member = filtered[index];
                final isSelected = selectedMemberIds.contains(member.memberId);
                return MemberListTile(
                  member: member,
                  club: club,
                  accentColor: accent,
                  // Filtre Joueurs / Coachs / Admins actif :
                  // badge inutile s'il redit le filtre.
                  showRole:
                      badgeFilter == null || member.primaryBadge != badgeFilter,
                  selectionMode: selectionMode,
                  selected: isSelected,
                  onLongPress: permissions.canSelectMembers
                      ? () => onEnterSelection(member)
                      : null,
                  onTap: selectionMode
                      ? () => onToggleSelection(member)
                      : member.hasLinkedAccount
                          ? () => onOpenDetail(member)
                          : permissions.canAdd
                              ? () => onOpenPending(member)
                              : null,
                  onEditRights:
                      permissions.access.isAdmin &&
                              member.memberId != currentUid
                          ? () => onEditRights(member)
                          : null,
                  onInviteParent: canManageMembers
                      ? () => onInviteParent(member)
                      : null,
                  onRemove: permissions.canRemove(member)
                      ? () => onRemove(member)
                      : null,
                  onSendEmailInvite: permissions.canAdd
                      ? () => onSendEmailInvite(member)
                      : null,
                  parentLinkStatus: canManageMembers
                      ? parentStatusByMemberId[member.memberId] ??
                          ParentLinkStatus.none
                      : null,
                );
              },
              childCount: filtered.length,
            ),
          ),
        ),
      const SliverToBoxAdapter(
        child: SizedBox(height: ViroSpacing.xl),
      ),
    ],
  ];
}
