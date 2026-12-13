import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/fees/models/member_fee.dart';
import 'package:viro_team_v2/features/fees/providers/fee_providers.dart';
import 'package:viro_team_v2/features/members/utils/member_team_labels.dart';
import 'package:viro_team_v2/features/members/widgets/member_detail_profile_header.dart';
import 'package:viro_team_v2/features/members/widgets/member_detail_rows.dart';
import 'package:viro_team_v2/features/members/widgets/member_license_edit_dialog.dart';
import 'package:viro_team_v2/features/members/widgets/member_permissions_sheet.dart';
import 'package:viro_team_v2/features/members/widgets/member_remove_confirm.dart';
import 'package:viro_team_v2/features/members/widgets/invite_parent_sheet.dart';
import 'package:viro_team_v2/features/members/widgets/member_attendance_section.dart';
import 'package:viro_team_v2/features/members/widgets/member_sparring_section.dart';
import 'package:viro_team_v2/features/teams/providers/team_providers.dart';
import 'package:viro_team_v2/models/club.dart';
import 'package:viro_team_v2/models/club_member.dart';
import 'package:viro_team_v2/models/member_guardian.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/utils/callable_error.dart';
import 'package:viro_team_v2/utils/club_color.dart';
import 'package:viro_team_v2/utils/viro_snackbar.dart';
import 'package:viro_team_v2/widgets/common/club_accent_theme.dart';
import 'package:viro_team_v2/widgets/common/viro_card.dart';
import 'package:viro_team_v2/features/club/providers/club_access_providers.dart';
import 'package:viro_team_v2/models/club_access.dart';
import 'package:viro_team_v2/models/club_permission.dart';

/// Ouvre la fiche récap d’un membre inscrit (statut, équipes, cotisation…).
Future<void> showMemberDetailSheet(
  BuildContext context, {
  required WidgetRef ref,
  required Club club,
  required ClubMember member,
  required Color accentColor,
  VoidCallback? onMemberRemoved,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    isDismissible: true,
    enableDrag: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => ClubAccentTheme(
      accentColor: accentColor,
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.58,
        minChildSize: 0.38,
        maxChildSize: 0.88,
        builder: (_, scrollController) => MemberDetailSheet(
          club: club,
          member: member,
          scrollController: scrollController,
          onMemberRemoved: onMemberRemoved,
        ),
      ),
    ),
  );
}

/// Fiche membre inscrit — layout mobile, couleurs de marque du club.
class MemberDetailSheet extends ConsumerStatefulWidget {
  const MemberDetailSheet({
    super.key,
    required this.club,
    required this.member,
    required this.scrollController,
    this.onMemberRemoved,
  });

  final Club club;
  final ClubMember member;
  final ScrollController scrollController;
  final VoidCallback? onMemberRemoved;

  @override
  ConsumerState<MemberDetailSheet> createState() => _MemberDetailSheetState();
}

class _MemberDetailSheetState extends ConsumerState<MemberDetailSheet> {
  MemberGuardianView? _guardian;
  String? _license;
  bool _loadingExtras = true;
  bool _busy = false;

  /// Droits du compte connecté dans le club de la fiche.
  ClubAccess get _access => ref.watch(clubAccessProvider(widget.club.id));

  /// Gestion des membres (contacts, parents, retrait).
  bool get _canManageMembers => _access.can(ClubPermission.manageMembers);

  /// Cotisation : droit de lecture des cotisations, ou sa propre fiche.
  bool _canSeeFee({required bool isOwnProfile}) =>
      isOwnProfile || _access.can(ClubPermission.viewFees);

  ClubAccentStyle get _accentStyle => clubAccentStyle(
    brandColorHex: widget.club.brandColorHex,
    clubId: widget.club.id,
  );

  Color get _accent => resolveClubBrandColors(
    brandColorHex: widget.club.brandColorHex,
    clubId: widget.club.id,
  ).managementZoneColor;

  @override
  void initState() {
    super.initState();
    _loadExtras();
  }

  Future<void> _loadExtras() async {
    setState(() => _loadingExtras = true);
    try {
      final memberService = ref.read(memberServiceProvider);
      final licenseFuture = memberService.getMemberLicense(
        clubId: widget.club.id,
        memberId: widget.member.memberId,
      );
      final guardianFuture =
          ref
              .read(clubAccessProvider(widget.club.id))
              .can(ClubPermission.manageMembers)
          ? ref
                .read(guardianServiceProvider)
                .getMemberGuardian(
                  clubId: widget.club.id,
                  memberId: widget.member.memberId,
                )
          : Future<MemberGuardianView?>.value(null);

      final results = await Future.wait<Object?>([
        licenseFuture,
        guardianFuture,
      ]);

      if (!mounted) return;
      setState(() {
        _license = results[0] as String?;
        _guardian = results[1] as MemberGuardianView?;
        _loadingExtras = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingExtras = false);
    }
  }

  MemberFee? _feeForMember(List<MemberFee> fees) {
    for (final fee in fees) {
      if (fee.memberId == widget.member.memberId) return fee;
    }
    return null;
  }

  /// Licence : droit membres, ou coach autorisé d'une équipe de la fiche.
  bool get _canEditLicense =>
      _access.canEditMemberLicense(widget.member.teamIds);

  Future<void> _editRights() async {
    if (widget.member.memberId == ref.read(authStateProvider).value?.uid) {
      ViroSnackBar.show(context, AppCopy.permissions.cannotChangeOwnRights);
      return;
    }
    final teams = ref.read(clubTeamsProvider(widget.club.id)).value ?? [];
    final next = await showMemberPermissionsSheet(
      context,
      member: widget.member,
      accentColor: _accent,
      coachPermissions: widget.club.coachPermissions,
      coachedTeamNames: resolveCoachedTeamNames(widget.member, teams),
      onEditCoachRights: ref.read(clubAccessProvider(widget.club.id)).isAdmin
          ? () => context.push(AppRoutes.clubSettingsPath(widget.club.id))
          : null,
    );
    if (next == null) return;

    setState(() => _busy = true);
    try {
      await ref
          .read(memberServiceProvider)
          .updateMemberPermissions(
            clubId: widget.club.id,
            memberId: widget.member.memberId,
            permissions: next,
          );
      if (!mounted) return;
      ViroSnackBar.show(context, AppCopy.permissions.rightsUpdated);
      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      ViroSnackBar.show(
        context,
        callableErrorMessage(
          error,
          fallback: AppCopy.permissions.rightsUpdateFailed,
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _removeMember() async {
    setState(() => _busy = true);
    try {
      await ref
          .read(memberServiceProvider)
          .removeMember(
            clubId: widget.club.id,
            memberId: widget.member.memberId,
          );
      if (!mounted) return;
      widget.onMemberRemoved?.call();
      Navigator.of(context).pop();
      ViroSnackBar.show(context, AppCopy.members.memberRemoved);
    } catch (error) {
      if (!mounted) return;
      ViroSnackBar.show(
        context,
        callableErrorMessage(
          error,
          fallback: AppCopy.members.removeMemberImpossible,
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openParentSheet() async {
    await showInviteParentSheet(
      context,
      club: widget.club,
      member: widget.member,
    );
    await _loadExtras();
  }

  Future<void> _editLicense() async {
    final newLicense = await showMemberLicenseEditDialog(
      context,
      initialLicense: _license ?? '',
    );
    if (newLicense == null || !mounted) return;

    setState(() => _busy = true);
    try {
      await ref
          .read(memberServiceProvider)
          .updateMemberLicense(
            clubId: widget.club.id,
            memberId: widget.member.memberId,
            rawLicense: newLicense,
          );
      if (!mounted) return;
      await _loadExtras();
      if (!mounted) return;
      ViroSnackBar.show(context, AppCopy.members.licenseUpdated);
    } catch (error) {
      if (!mounted) return;
      ViroSnackBar.show(
        context,
        callableErrorMessage(
          error,
          fallback: AppCopy.members.licenseUpdateImpossible,
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Résumé des droits de la fiche (« Entraîneur · 1 droit club », …).
  String get _rightsSummary => AppCopy.permissions.rightsSummary(
    isAdmin: widget.member.isAdmin,
    permissionCount: widget.member.permissionCount,
    isTeamCoach: widget.member.coachTeamIds.isNotEmpty,
  );

  String? _parentSubtitle() {
    if (_loadingExtras) return null;
    final guardian = _guardian;
    if (guardian?.hasOccupant != true) {
      return AppCopy.members.noParentLinked;
    }
    final name =
        guardian!.displayName ??
        guardian.email ??
        AppCopy.members.parentInvited;
    if (guardian.inviteExpired) {
      return AppCopy.members.parentWithInviteExpired(name);
    }
    if (guardian.isPending) return AppCopy.members.parentWithPending(name);
    return name;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final accentStyle = _accentStyle;
    final accent = _accent;
    final teams = ref.watch(clubTeamsProvider(widget.club.id)).value ?? [];
    final teamLabels = resolveMemberTeamLabels(widget.member, teams);
    final access = _access;
    final canManageMembers = _canManageMembers;
    final showParentAction = canManageMembers;
    final canEditLicense = _canEditLicense;
    final isOwnProfile =
        widget.member.memberId == ref.watch(authStateProvider).value?.uid;
    final canSeeContact = canManageMembers || isOwnProfile;
    final canSeeFee = _canSeeFee(isOwnProfile: isOwnProfile);
    final canSeeLicense = canEditLicense || canManageMembers;
    final fees = canSeeFee
        ? (ref.watch(allMemberFeesProvider(widget.club.id)).value ?? [])
        : const <MemberFee>[];
    final feeLabel = _feeForMember(fees)?.status.label ?? '—';
    final emailDisplay = widget.member.email?.trim().isNotEmpty == true
        ? widget.member.email!.trim()
        : '—';
    // Attribuer des droits : droit Administrateur, jamais sur soi.
    final canEditRights = access.isAdmin && !isOwnProfile;
    // Retirer un admin exige d'être admin (garde « dernier admin » côté
    // serveur) ; jamais sa propre fiche ici.
    final showDangerAction =
        canManageMembers &&
        !isOwnProfile &&
        (!widget.member.isAdmin || access.isAdmin);
    final licenseValue = _loadingExtras
        ? '…'
        : (_license?.isNotEmpty == true ? _license! : '—');

    return Material(
      color: palette.surfaceCard,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      clipBehavior: Clip.antiAlias,
      child: ListView(
        controller: widget.scrollController,
        padding: const EdgeInsets.fromLTRB(
          ViroSpacing.lg,
          ViroSpacing.sm,
          ViroSpacing.lg,
          ViroSpacing.xl,
        ),
        children: [
          MemberDetailProfileHeader(
            member: widget.member,
            accent: accent,
            accentStyle: accentStyle,
            subtitle:
                canSeeContact && widget.member.email?.trim().isNotEmpty == true
                ? widget.member.email!.trim()
                : AppCopy.members.accountLinked,
          ),
          const SizedBox(height: ViroSpacing.lg),
          MemberSectionLabel(label: AppCopy.members.sectionInfo),
          const SizedBox(height: ViroSpacing.sm),
          ViroCard(
            margin: EdgeInsets.zero,
            padding: EdgeInsets.zero,
            borderColor: accentStyle.border,
            accentColor: accent,
            child: Column(
              children: [
                MemberInfoRow(
                  label: AppCopy.members.labelRegistration,
                  value: AppCopy.members.accountLinked,
                  accent: accent,
                ),
                if (canSeeContact) ...[
                  MemberInfoDivider(color: accentStyle.border),
                  MemberInfoRow(
                    label: AppCopy.members.labelEmail,
                    value: emailDisplay,
                    accent: accent,
                  ),
                ],
                MemberInfoDivider(color: accentStyle.border),
                MemberInfoRow(
                  label: AppCopy.members.labelTeams,
                  value: teamLabels.isNotEmpty
                      ? teamLabels.join(', ')
                      : AppCopy.common.none,
                  accent: accent,
                ),
                if (canSeeFee) ...[
                  MemberInfoDivider(color: accentStyle.border),
                  MemberInfoRow(
                    label: AppCopy.members.labelFee,
                    value: feeLabel,
                    accent: accent,
                  ),
                ],
                if (canSeeLicense) ...[
                  MemberInfoDivider(color: accentStyle.border),
                  if (canEditLicense)
                    MemberActionRow(
                      label: AppCopy.members.labelLicense,
                      subtitle: licenseValue == '—'
                          ? AppCopy.members.addPhone
                          : licenseValue,
                      accent: accent,
                      loading: _loadingExtras,
                      onTap: _busy ? null : _editLicense,
                    )
                  else
                    MemberInfoRow(
                      label: AppCopy.members.labelLicense,
                      value: licenseValue,
                      accent: accent,
                    ),
                ],
              ],
            ),
          ),
          MemberAttendanceSection(
            clubId: widget.club.id,
            memberId: widget.member.memberId,
            accent: accent,
            borderColor: accentStyle.border,
            titleBuilder: (label) => MemberSectionLabel(label: label),
          ),
          MemberSparringSection(
            clubId: widget.club.id,
            member: widget.member,
            accent: accent,
            borderColor: accentStyle.border,
            titleBuilder: (label) => MemberSectionLabel(label: label),
          ),
          if (canManageMembers || access.isAdmin) ...[
            const SizedBox(height: ViroSpacing.lg),
            MemberSectionLabel(label: AppCopy.members.sectionAdmin),
            const SizedBox(height: ViroSpacing.sm),
            ViroCard(
              margin: EdgeInsets.zero,
              padding: EdgeInsets.zero,
              borderColor: accentStyle.border,
              accentColor: accent,
              child: Column(
                children: [
                  if (showParentAction)
                    MemberActionRow(
                      label: AppCopy.members.labelParent,
                      subtitle: _parentSubtitle(),
                      accent: accent,
                      loading: _loadingExtras,
                      onTap: _busy ? null : _openParentSheet,
                    ),
                  if (showParentAction)
                    MemberInfoDivider(color: accentStyle.border),
                  if (canEditRights)
                    MemberActionRow(
                      label: AppCopy.permissions.manageRights,
                      subtitle: _rightsSummary,
                      accent: accent,
                      onTap: _busy ? null : _editRights,
                    )
                  else
                    MemberInfoRow(
                      label: AppCopy.permissions.rightsReadOnlyLabel,
                      value: _rightsSummary,
                      accent: accent,
                    ),
                ],
              ),
            ),
          ],
          if (showDangerAction) ...[
            const SizedBox(height: ViroSpacing.lg),
            MemberRemoveConfirm(
              memberName: widget.member.fullName,
              busy: _busy,
              onRemove: _removeMember,
            ),
          ],
        ],
      ),
    );
  }
}
