import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/providers/club_detail_providers.dart';
import 'package:viro_team_v2/features/teams/widgets/manage_teams_body.dart';
import 'package:viro_team_v2/features/teams/widgets/my_teams_body.dart';
import 'package:viro_team_v2/widgets/common/club_accent_theme.dart';
import 'package:viro_team_v2/widgets/common/viro_floating_icon_button.dart';
import 'package:viro_team_v2/widgets/common/viro_scaffold.dart';
import 'package:viro_team_v2/widgets/common/viro_filter_chip.dart';
import 'package:viro_team_v2/features/club/providers/club_access_providers.dart';
import 'package:viro_team_v2/models/club_permission.dart';
import 'package:viro_team_v2/features/guide/providers/club_guide_anchors.dart';
import 'package:viro_team_v2/widgets/guide/viro_guide_target.dart';

/// Hub unique Équipes : Mes équipes + Gestion (coach+).
class TeamsHubScreen extends ConsumerStatefulWidget {
  const TeamsHubScreen({
    super.key,
    required this.clubId,
    this.initialTab = TeamsHubTab.mine,
  });

  final String clubId;
  final TeamsHubTab initialTab;

  @override
  ConsumerState<TeamsHubScreen> createState() => _TeamsHubScreenState();
}

enum TeamsHubTab { mine, manage }

class _TeamsHubScreenState extends ConsumerState<TeamsHubScreen> {
  late TeamsHubTab _tab;

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab;
  }

  @override
  Widget build(BuildContext context) {
    final clubAsync = ref.watch(clubProvider(widget.clubId));
    final memberAccent = ref.watch(clubMemberAccentProvider(widget.clubId));
    final managementAccent = ref.watch(
      clubManagementAccentProvider(widget.clubId),
    );

    final access = ref.watch(clubAccessProvider(widget.clubId));
    // Onglet « Gérer » : coach d'équipe ou droit équipes.
    final canManage =
        access.isTeamCoach || access.can(ClubPermission.manageTeams);
    final effectiveTab = canManage ? _tab : TeamsHubTab.mine;

    final accent = effectiveTab == TeamsHubTab.manage
        ? managementAccent
        : memberAccent;

    return ClubAccentTheme(
      accentColor: memberAccent,
      child: ViroScaffold(
        fallbackRoute: AppRoutes.clubDetailPath(widget.clubId),
        appBar: ViroAppBar(
          fallbackRoute: AppRoutes.clubDetailPath(widget.clubId),
          title: Text(AppCopy.teams.hubTitle),
        ),
        floatingActionButton:
            effectiveTab == TeamsHubTab.manage &&
                access.can(ClubPermission.manageTeams)
            ? clubAsync.maybeWhen(
                data: (club) {
                  if (club == null) return null;
                  return ViroGuideTarget(
                    anchorId: ClubGuideAnchors.teamCreate,
                    child: ViroFloatingActionButton(
                      icon: ViroIcons.add,
                      label: AppCopy.teams.createTeamFab,
                      onPressed: () => createClubTeam(
                        context: context,
                        ref: ref,
                        clubId: widget.clubId,
                        sport: club.sport,
                      ),
                    ),
                  );
                },
                orElse: () => null,
              )
            : null,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (canManage)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(
                  ViroSpacing.screenHorizontal,
                  ViroSpacing.md,
                  ViroSpacing.screenHorizontal,
                  ViroSpacing.sm,
                ),
                child: Row(
                  children: [
                    ViroFilterChip(
                      label: AppCopy.teams.hubTabMine,
                      selected: effectiveTab == TeamsHubTab.mine,
                      accent: accent,
                      onSelected: (_) =>
                          setState(() => _tab = TeamsHubTab.mine),
                    ),
                    const SizedBox(width: ViroSpacing.sm),
                    ViroGuideTarget(
                      anchorId: ClubGuideAnchors.teamsManageTab,
                      enabled: effectiveTab != TeamsHubTab.manage,
                      child: ViroFilterChip(
                        label: AppCopy.teams.hubTabManage,
                        selected: effectiveTab == TeamsHubTab.manage,
                        accent: accent,
                        onSelected: (_) =>
                            setState(() => _tab = TeamsHubTab.manage),
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: effectiveTab == TeamsHubTab.manage
                  ? ManageTeamsBody(clubId: widget.clubId)
                  : MyTeamsBody(
                      clubId: widget.clubId,
                      onTeamCreated: () =>
                          setState(() => _tab = TeamsHubTab.manage),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
