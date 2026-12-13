import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_detail_providers.dart';
import 'package:viro_team_v2/config/navigation_fallback.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/features/members/providers/member_providers.dart';
import 'package:viro_team_v2/features/members/utils/bulk_invite_flow.dart';
import 'package:viro_team_v2/features/members/utils/member_roster_actions.dart';
import 'package:viro_team_v2/features/members/utils/member_roster_permissions.dart';
import 'package:viro_team_v2/features/members/utils/parent_status_for_member.dart';
import 'package:viro_team_v2/features/members/widgets/add_member_sheet.dart';
import 'package:viro_team_v2/features/members/widgets/member_bulk_action_sheet.dart';
import 'package:viro_team_v2/features/members/widgets/member_invite_progress_overlay.dart';
import 'package:viro_team_v2/features/members/widgets/members_roster_slivers.dart';
import 'package:viro_team_v2/features/members/widgets/members_section_header.dart';
import 'package:viro_team_v2/features/members/widgets/member_detail_sheet.dart';
import 'package:viro_team_v2/features/members/widgets/pending_member_sheet.dart';
import 'package:viro_team_v2/features/members/widgets/invite_parent_sheet.dart';
import 'package:viro_team_v2/features/teams/providers/team_providers.dart';
import 'package:viro_team_v2/services/member/member_activation.dart';
import 'package:viro_team_v2/utils/portal_links.dart';
import 'package:viro_team_v2/widgets/common/portal_handoff_sheet.dart';
import 'package:viro_team_v2/models/club_member.dart';
import 'package:viro_team_v2/models/club_permission.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/widgets/common/club_accent_theme.dart';
import 'package:viro_team_v2/widgets/common/viro_floating_icon_button.dart';
import 'package:viro_team_v2/widgets/common/viro_empty_error_state.dart';
import 'package:viro_team_v2/widgets/common/viro_refresh_indicator.dart';
import 'package:viro_team_v2/widgets/common/viro_scaffold.dart';
import 'package:viro_team_v2/widgets/common/viro_logo_loader.dart';
import 'package:viro_team_v2/features/club/providers/club_access_providers.dart';
import 'package:viro_team_v2/models/club_access.dart';

class ClubMembersScreen extends ConsumerStatefulWidget {
  const ClubMembersScreen({super.key, required this.clubId});

  final String clubId;

  @override
  ConsumerState<ClubMembersScreen> createState() => _ClubMembersScreenState();
}

class _ClubMembersScreenState extends ConsumerState<ClubMembersScreen> {
  final _searchController = TextEditingController();
  String _search = '';
  /// Filtre par badge (`null` : tous).
  MemberBadge? _badgeFilter;

  /// Étape d’activation filtrée (carte de suivi), `null` = toutes.
  MemberActivationBucket? _activationFilter;

  MembersScreenSection _section = MembersScreenSection.roster;
  bool _selectionMode = false;
  final _selectedMemberIds = <String>{};

  /// Flux « Inviter les non inscrits » (progression + cooldown + envoi).
  late final BulkInviteFlow _inviteFlow = BulkInviteFlow(
    clubId: widget.clubId,
    ref: ref,
    context: () => context,
    isMounted: () => mounted,
    setState: (fn) => setState(fn),
  );

  /// Actions métier sur une fiche (invitation e-mail, droits, retrait).
  late final MemberRosterActions _actions = MemberRosterActions(
    clubId: widget.clubId,
    ref: ref,
    context: () => context,
    isMounted: () => mounted,
  );

  /// Droits du compte connecté (fiche + réglages coach du club). Lecture
  /// seule : `build` s'y abonne via `ref.watch`.
  ClubAccess get _access => ref.read(clubAccessProvider(widget.clubId));

  MemberRosterPermissions get _permissions => MemberRosterPermissions(_access);

  Future<void> _openManageTeams() async {
    await context.push(
      AppRoutes.clubMyTeamsPath(widget.clubId, tab: 'manage'),
    );
  }

  @override
  void dispose() {
    _inviteFlow.dispose();
    _searchController.dispose();
    super.dispose();
  }

  /// Membres affichés : filtres badge, étape d’activation ([activation],
  /// `null` = toutes) et recherche.
  List<ClubMember> _filterMembers(
    List<ClubMember> members, {
    MemberActivationBucket? activation,
  }) {
    return members.where((m) {
      final filter = _badgeFilter;
      if (filter != null && !m.badges.contains(filter)) return false;
      if (activation != null && memberActivationBucket(m) != activation) {
        return false;
      }
      if (_search.isEmpty) return true;
      return m.fullName.toLowerCase().contains(_search.toLowerCase());
    }).toList();
  }

  Future<void> _addMember() async {
    final club = ref.read(clubForMembersProvider(widget.clubId)).value;
    if (club == null || !mounted) return;
    await showAddMemberSheet(context, club: club);
  }

  /// Renvoie vers l’import du portail (fenêtre ouverte via `?import=1`).
  Future<void> _openImportOnPortal() => showPortalHandoffSheet(
        context,
        title: AppCopy.members.importMembersTitle,
        message: AppCopy.members.importMembersBody,
        url: portalMembersImportUrl(clubId: widget.clubId),
      );

  void _enterSelectionMode(ClubMember member) {
    if (!_permissions.canSelectMembers) return;
    setState(() {
      _selectionMode = true;
      _selectedMemberIds.add(member.memberId);
    });
  }

  void _toggleMemberSelection(ClubMember member) {
    if (!_selectionMode) return;
    setState(() {
      if (_selectedMemberIds.contains(member.memberId)) {
        _selectedMemberIds.remove(member.memberId);
      } else {
        _selectedMemberIds.add(member.memberId);
      }
      if (_selectedMemberIds.isEmpty) {
        _selectionMode = false;
      }
    });
  }

  void _cancelSelectionMode() {
    setState(() {
      _selectionMode = false;
      _selectedMemberIds.clear();
    });
  }

  Future<void> _openBulkActions(List<ClubMember> allMembers) async {
    if (_selectedMemberIds.isEmpty) return;
    final selectedMembers = allMembers
        .where((member) => _selectedMemberIds.contains(member.memberId))
        .toList();
    if (selectedMembers.isEmpty) {
      _cancelSelectionMode();
      return;
    }

    final auth = ref.read(authStateProvider).value;
    final club = ref.read(clubForMembersProvider(widget.clubId)).value;
    if (auth == null || club == null) return;

    final access = _access;
    final teams = ref.read(clubTeamsProvider(widget.clubId)).value ?? [];
    final addableTeams = teams
        .where((team) => access.canAddPlayerToTeam(team.id))
        .toList(growable: false);

    final acted = await showMemberBulkActionSheet(
      context,
      clubId: widget.clubId,
      club: club,
      sentByUid: auth.uid,
      selectedMembers: selectedMembers,
      memberInviteService: ref.read(memberInviteServiceProvider),
      memberService: ref.read(memberServiceProvider),
      teamService: ref.read(teamServiceProvider),
      addableTeams: addableTeams,
      canSendInvites: _permissions.canAdd,
      canAddToTeam: _permissions.canManageRoster,
    );
    if (!mounted) return;
    if (acted == true) {
      _cancelSelectionMode();
    }
  }

  @override
  Widget build(BuildContext context) {
    final clubId = widget.clubId;
    // Abonnement aux droits : les getters de droits (lus aussi dans les
    // callbacks) se recalculent à chaque changement.
    ref.watch(clubAccessProvider(clubId));
    final membersAsync = ref.watch(clubMembersWithInvitesProvider(clubId));
    final clubAsync = ref.watch(clubForMembersProvider(clubId));
    // Précharge les équipes pour l’action « Ajouter à une équipe ».
    if (_permissions.canManageRoster) {
      ref.watch(clubTeamsProvider(clubId));
    }
    final accent = ref.watch(clubManagementAccentProvider(clubId));
    final memberAccent = ref.watch(clubMemberAccentProvider(clubId));

    return ClubAccentTheme(
      accentColor: memberAccent,
      child: PopScope(
        canPop: !_inviteFlow.busy,
        child: Stack(
          children: [
            ViroScaffold(
              fallbackRoute: AppRoutes.clubDetailPath(widget.clubId),
              appBar: ViroAppBar(
                leading: IconButton(
                  tooltip: AppCopy.common.back,
                  icon: ViroIcon(ViroIcons.chevronLeft),
                  onPressed: _inviteFlow.busy
                      ? null
                      : () => popOrGo(
                            context,
                            AppRoutes.clubDetailPath(widget.clubId),
                          ),
                ),
                title: Text(AppCopy.members.manageTitle),
                actions: [
                  if (_permissions.canImportMembers &&
                      !_selectionMode &&
                      !_inviteFlow.busy &&
                      _section == MembersScreenSection.roster)
                    IconButton(
                      tooltip: AppCopy.members.importMembersTooltip,
                      icon: ViroIcon(ViroIcons.fileImport),
                      onPressed: _openImportOnPortal,
                    ),
                  if (_selectionMode && !_inviteFlow.busy)
                    TextButton(
                      onPressed: _cancelSelectionMode,
                      child: Text(AppCopy.common.cancel),
                    ),
                  if (_selectionMode &&
                      !_inviteFlow.busy &&
                      _selectedMemberIds.isNotEmpty)
                    TextButton(
                      onPressed: membersAsync.value == null
                          ? null
                          : () => _openBulkActions(membersAsync.value!),
                      child: Text(AppCopy.members.actions),
                    ),
                ],
              ),
              floatingActionButton:
                  _permissions.canAdd &&
                          _section == MembersScreenSection.roster &&
                          !_inviteFlow.busy
                      ? ViroFloatingActionButton(
                          icon: ViroIcons.add,
                          semanticLabel: AppCopy.members.addMemberTitle,
                          onPressed: _addMember,
                        )
                      : null,
              body: clubAsync.when(
                loading: () => const Center(child: ViroLogoLoader()),
                error: (error, stackTrace) => ViroErrorState(
                  onRetry: () =>
                      ref.invalidate(clubForMembersProvider(clubId)),
                ),
                data: (club) {
                  if (club == null) {
                    return Center(child: Text(AppCopy.members.clubNotFound));
                  }

                  return membersAsync.when(
                    loading: () =>
                        const Center(child: ViroLogoLoader()),
                    error: (error, stackTrace) => ViroErrorState(
                      onRetry: () => ref.invalidate(
                        clubMembersWithInvitesProvider(clubId),
                      ),
                    ),
                    data: (members) {
                      // Abonnement : les getters de droits lisent ce provider.
                      final access = ref.watch(clubAccessProvider(clubId));
                      final activationStats = ref.watch(
                        clubMemberActivationStatsProvider(clubId),
                      );
                      final showActivation = _permissions.canManageMembers &&
                          !_selectionMode &&
                          members.isNotEmpty &&
                          activationStats != null;
                      // Le filtre d’étape ne vaut que si ses étapes sont
                      // visibles (sinon impossible de l’enlever).
                      final activationFilter =
                          showActivation && !activationStats.allLinked
                              ? _activationFilter
                              : null;
                      final filtered = _filterMembers(
                        members,
                        activation: activationFilter,
                      );
                      final parentStatusByMemberId = _permissions
                              .canManageMembers
                          ? ref.watch(clubParentsProvider(clubId)).maybeWhen(
                                data: buildParentStatusByMemberId,
                                orElse: () =>
                                    const <String, ParentLinkStatus>{},
                              )
                          : const <String, ParentLinkStatus>{};

                      return ViroRefreshIndicator(
                        onRefresh: () async {
                          await Future.wait([
                            ref.refresh(clubForMembersProvider(clubId).future),
                            ref.refresh(
                                clubMembersWithInvitesProvider(clubId).future),
                            ref.refresh(clubMemberProvider(clubId).future),
                            if (_permissions.canManageMembers)
                              ref.refresh(clubParentsProvider(clubId).future),
                          ]);
                        },
                        child: CustomScrollView(
                          physics: ViroRefreshIndicator.scrollPhysics,
                          slivers: buildMembersRosterSlivers(
                            clubId: clubId,
                            club: club,
                            members: members,
                            filtered: filtered,
                            accent: accent,
                            permissions: _permissions,
                            section: _section,
                            activationStats: activationStats,
                            activationFilter: activationFilter,
                            showActivation: showActivation,
                            search: _search,
                            badgeFilter: _badgeFilter,
                            selectionMode: _selectionMode,
                            selectedMemberIds: _selectedMemberIds,
                            currentUid:
                                ref.read(authStateProvider).value?.uid,
                            parentStatusByMemberId: parentStatusByMemberId,
                            inviteFlow: _inviteFlow,
                            searchController: _searchController,
                            onSearchChanged: (v) =>
                                setState(() => _search = v.trim()),
                            onBadgeFilterChanged: (badge) =>
                                setState(() => _badgeFilter = badge),
                            onActivationFilterChanged: (bucket) =>
                                setState(() => _activationFilter = bucket),
                            onSectionChanged: (section) =>
                                setState(() => _section = section),
                            onOpenTeams: _openManageTeams,
                            onAddMember: _addMember,
                            onEnterSelection: _enterSelectionMode,
                            onToggleSelection: _toggleMemberSelection,
                            onOpenDetail: (member) => showMemberDetailSheet(
                              context,
                              ref: ref,
                              club: club,
                              member: member,
                              accentColor: accent,
                            ),
                            onOpenPending: (member) =>
                                showPendingMemberSheet(
                              context,
                              club: club,
                              member: member,
                              canEdit: _permissions.canAdd,
                            ),
                            onEditRights: (member) => _actions.editRights(
                              member,
                              isAdmin: access.isAdmin,
                            ),
                            onInviteParent: (member) =>
                                showInviteParentSheet(
                              context,
                              club: club,
                              member: member,
                            ),
                            onRemove: _actions.removeMember,
                            onSendEmailInvite: _actions.emailInvite,
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            if (_inviteFlow.busy)
              Positioned.fill(
                child: MemberInviteProgressOverlay(
                  completedCount: _inviteFlow.progressDone,
                  totalCount: _inviteFlow.progressTotal,
                  currentMemberName: _inviteFlow.progressName,
                  phaseLabel: _inviteFlow.progressPhase,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
