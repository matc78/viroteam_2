import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_detail_providers.dart';
import 'package:viro_team_v2/features/club/utils/coach_permissions.dart';
import 'package:viro_team_v2/features/members/providers/member_providers.dart';
import 'package:viro_team_v2/features/members/utils/member_invite_feedback.dart';
import 'package:viro_team_v2/features/members/utils/member_team_labels.dart';
import 'package:viro_team_v2/features/members/widgets/member_permissions_sheet.dart';
import 'package:viro_team_v2/features/teams/providers/team_providers.dart';
import 'package:viro_team_v2/models/club_member.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/utils/callable_error.dart';
import 'package:viro_team_v2/utils/viro_snackbar.dart';

/// Actions métier de l'écran membres sur une fiche : invitation e-mail
/// individuelle, édition des droits, retrait du club.
///
/// Les callbacks [context] / [isMounted] sont fournis par le `State` hôte :
/// la classe reste un simple objet sans cycle de vie propre.
class MemberRosterActions {
  MemberRosterActions({
    required this.clubId,
    required WidgetRef ref,
    required BuildContext Function() context,
    required bool Function() isMounted,
  })  : _ref = ref,
        _context = context,
        _isMounted = isMounted;

  final String clubId;
  final WidgetRef _ref;
  final BuildContext Function() _context;
  final bool Function() _isMounted;

  /// Invitation e-mail d'un membre non inscrit. Retourne `true` si envoyée.
  Future<bool> emailInvite(ClubMember member) async {
    try {
      final auth = _ref.read(authStateProvider).value;
      final club = _ref.read(clubForMembersProvider(clubId)).value;
      if (auth == null || club == null) {
        throw StateError(AppCopy.common.sessionOrClubUnavailable);
      }
      await _ref.read(memberServiceProvider).ensureMemberInvitation(
            clubId: clubId,
            club: club,
            member: member,
            sentByUid: auth.uid,
            email: member.email ?? '',
          );
      final result =
          await _ref.read(memberInviteServiceProvider).sendMemberInvites(
        clubId: clubId,
        memberIds: [member.memberId],
      );
      if (result.sent > 0) {
        if (_isMounted()) {
          showInviteSendFeedback(
            _context(),
            result: result,
            members: [member],
          );
        }
        return true;
      }
      final first = result.results.isNotEmpty ? result.results.first : null;
      throw Exception(
        first?.reason ?? AppCopy.members.inviteSendFailed,
      );
    } catch (error) {
      if (_isMounted()) {
        ViroSnackBar.show(
          _context(),
          callableErrorMessage(
            error,
            fallback: AppCopy.members.inviteSendImpossibleSingular,
          ),
        );
      }
      return false;
    }
  }

  /// Ouvre la feuille d'édition des droits puis enregistre via le callable.
  Future<void> editRights(
    ClubMember member, {
    required bool isAdmin,
  }) async {
    final context = _context();
    if (member.memberId == _ref.read(authStateProvider).value?.uid) {
      ViroSnackBar.show(context, AppCopy.permissions.cannotChangeOwnRights);
      return;
    }

    final accent = _ref.read(clubMemberAccentProvider(clubId));
    final club = _ref.read(clubProvider(clubId)).value;
    final teams = _ref.read(clubTeamsProvider(clubId)).value ?? [];
    final next = await showMemberPermissionsSheet(
      context,
      member: member,
      accentColor: accent,
      coachPermissions:
          club?.coachPermissions ?? CoachPermissions.defaults,
      coachedTeamNames: resolveCoachedTeamNames(member, teams),
      onEditCoachRights: isAdmin
          ? () => context.push(AppRoutes.clubSettingsPath(clubId))
          : null,
    );
    if (next == null) return;

    try {
      await _ref.read(memberServiceProvider).updateMemberPermissions(
            clubId: clubId,
            memberId: member.memberId,
            permissions: next,
          );
      if (_isMounted()) {
        ViroSnackBar.show(
          _context(),
          AppCopy.permissions.rightsUpdated,
        );
      }
    } catch (error) {
      if (!_isMounted()) return;
      ViroSnackBar.show(
        _context(),
        callableErrorMessage(
          error,
          fallback: AppCopy.permissions.rightsUpdateFailed,
        ),
      );
    }
  }

  /// Retire le membre après confirmation (garde « dernier admin » côté
  /// serveur).
  Future<void> removeMember(ClubMember member) async {
    final confirmed = await showDialog<bool>(
      context: _context(),
      builder: (ctx) => Theme(
        data: Theme.of(_context()),
        child: AlertDialog(
          title: Text(AppCopy.members.deleteMemberTitle),
          content: Text(
            AppCopy.members.deleteMemberBody(member.fullName),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(AppCopy.common.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(
                AppCopy.common.delete,
                style: TextStyle(color: ctx.viroPalette.errorText),
              ),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) return;

    try {
      await _ref.read(memberServiceProvider).removeMember(
            clubId: clubId,
            memberId: member.memberId,
          );
      if (_isMounted()) {
        ViroSnackBar.show(_context(), AppCopy.members.memberRemoved);
      }
    } catch (error) {
      if (!_isMounted()) return;
      ViroSnackBar.show(
        _context(),
        callableErrorMessage(error,
            fallback: AppCopy.members.removeMemberImpossible),
      );
    }
  }
}
