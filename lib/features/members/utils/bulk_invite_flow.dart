import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/members/providers/member_providers.dart';
import 'package:viro_team_v2/features/members/utils/member_invite_feedback.dart';
import 'package:viro_team_v2/models/club_member.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/services/member_invite_service.dart';
import 'package:viro_team_v2/utils/callable_error.dart';
import 'package:viro_team_v2/utils/viro_snackbar.dart';
import 'package:viro_team_v2/widgets/common/viro_status_toast.dart';

/// Flux d'invitation en masse (« Inviter les non inscrits ») de l'écran
/// membres : état de progression (overlay), cooldown d'une heure et envoi
/// e-mail séquentiel aux membres éligibles.
///
/// Les callbacks [context] / [isMounted] / [setState] sont fournis par le
/// `State` hôte : la classe reste un simple objet sans cycle de vie propre.
class BulkInviteFlow {
  BulkInviteFlow({
    required this.clubId,
    required WidgetRef ref,
    required BuildContext Function() context,
    required bool Function() isMounted,
    required void Function(VoidCallback fn) setState,
  })  : _ref = ref,
        _context = context,
        _isMounted = isMounted,
        _setState = setState;

  final String clubId;
  final WidgetRef _ref;
  final BuildContext Function() _context;
  final bool Function() _isMounted;
  final void Function(VoidCallback fn) _setState;

  bool _busy = false;
  int _progressDone = 0;
  int _progressTotal = 0;
  String? _progressName;
  String _progressPhase = AppCopy.members.inviteSendingPhase;
  Timer? _cooldownTicker;

  /// Cooldown du bouton « Inviter les non inscrits » (tous).
  static const _cooldown = Duration(hours: 1);

  /// Envoi en cours (overlay + `PopScope`).
  bool get busy => _busy;

  int get progressDone => _progressDone;
  int get progressTotal => _progressTotal;
  String? get progressName => _progressName;
  String get progressPhase => _progressPhase;

  /// Membres non inscrits avec e-mail (éligibles à l’envoi d’invitation).
  List<ClubMember> eligibleMembers(List<ClubMember> members) {
    return members.where((member) => member.canReceiveInviteEmail).toList();
  }

  /// Temps restant avant de pouvoir renvoyer à tous (null = autorisé).
  Duration? cooldownRemaining(DateTime? lastSentAt) {
    if (lastSentAt == null) return null;
    final elapsed = DateTime.now().difference(lastSentAt);
    if (elapsed >= _cooldown) return null;
    return _cooldown - elapsed;
  }

  static String formatCooldown(Duration remaining) {
    final hours = remaining.inHours;
    final minutes = remaining.inMinutes.remainder(60);
    final seconds = remaining.inSeconds.remainder(60);
    if (hours > 0) {
      return '${hours}h${minutes.toString().padLeft(2, '0')} '
          '${seconds.toString().padLeft(2, '0')}s';
    }
    if (minutes > 0) {
      return '$minutes min ${seconds.toString().padLeft(2, '0')}s';
    }
    return '${seconds}s';
  }

  /// Démarre / arrête le ticker qui rafraîchit le libellé du cooldown.
  void syncCooldownTicker(DateTime? lastSentAt) {
    final remaining = cooldownRemaining(lastSentAt);
    if (remaining == null) {
      _cooldownTicker?.cancel();
      _cooldownTicker = null;
      return;
    }
    if (_cooldownTicker?.isActive == true) return;
    _cooldownTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_isMounted()) {
        _cooldownTicker?.cancel();
        _cooldownTicker = null;
        return;
      }
      final club = _ref.read(clubForMembersProvider(clubId)).value;
      final stillRemaining = cooldownRemaining(club?.lastBulkMemberInviteAt);
      if (stillRemaining == null) {
        _cooldownTicker?.cancel();
        _cooldownTicker = null;
      }
      _setState(() {});
    });
  }

  void dispose() {
    _cooldownTicker?.cancel();
  }

  /// Envoie un e-mail d’invitation à tous les membres non inscrits éligibles.
  Future<void> inviteAllPending(
    List<ClubMember> members, {
    required bool canInviteAll,
  }) async {
    if (!canInviteAll) return;
    if (_busy) {
      ViroSnackBar.show(_context(), AppCopy.members.inviteAlreadyBusy);
      return;
    }

    final clubSnapshot = _ref.read(clubForMembersProvider(clubId)).value;
    final cooldown = cooldownRemaining(clubSnapshot?.lastBulkMemberInviteAt);
    if (cooldown != null) {
      ViroSnackBar.show(
        _context(),
        AppCopy.members.bulkInviteCooldown(formatCooldown(cooldown)),
      );
      return;
    }

    final eligible = eligibleMembers(members);
    if (eligible.isEmpty) {
      ViroSnackBar.show(
        _context(),
        AppCopy.members.noUnregisteredWithEmail,
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: _context(),
      builder: (ctx) => Theme(
        data: Theme.of(_context()),
        child: AlertDialog(
          title: Text(AppCopy.members.inviteAllConfirmTitle),
          content: Text(
            AppCopy.members.inviteAllConfirmBody(eligible.length),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(AppCopy.common.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(AppCopy.common.send),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !_isMounted()) return;

    _setState(() {
      _busy = true;
      _progressDone = 0;
      _progressTotal = eligible.length;
      _progressName = null;
      _progressPhase = AppCopy.members.preparingCodes;
    });
    try {
      final auth = _ref.read(authStateProvider).value;
      final club = _ref.read(clubForMembersProvider(clubId)).value;
      if (auth == null || club == null) {
        throw StateError(AppCopy.common.sessionOrClubUnavailable);
      }

      await _ref.read(memberServiceProvider).ensureMemberInvitations(
            clubId: clubId,
            club: club,
            members: eligible,
            sentByUid: auth.uid,
          );

      if (!_isMounted()) return;
      _setState(
        () => _progressPhase = AppCopy.members.inviteSendingPhase,
      );

      final inviteService = _ref.read(memberInviteServiceProvider);
      final itemResults = <SendMemberInviteItemResult>[];
      var sent = 0;
      var skipped = 0;
      var failed = 0;

      for (var index = 0; index < eligible.length; index++) {
        final member = eligible[index];
        if (!_isMounted()) return;
        _setState(() {
          _progressName = member.fullName.trim().isNotEmpty
              ? member.fullName.trim()
              : AppCopy.members.memberFallback(index + 1);
          _progressDone = index;
        });

        try {
          final partial = await inviteService.sendMemberInvites(
            clubId: clubId,
            memberIds: [member.memberId],
          );
          itemResults.addAll(partial.results);
          sent += partial.sent;
          skipped += partial.skipped;
          failed += partial.failed;
        } catch (error) {
          failed += 1;
          itemResults.add(
            SendMemberInviteItemResult(
              memberId: member.memberId,
              status: 'failed',
              reason: callableErrorMessage(
                error,
                fallback: AppCopy.members.sendFailedShort,
              ),
            ),
          );
        }

        if (!_isMounted()) return;
        _setState(() => _progressDone = index + 1);
      }

      final result = SendMemberInvitesResult(
        sent: sent,
        skipped: skipped,
        failed: failed,
        results: itemResults,
      );

      if (result.sent > 0) {
        await _ref.read(clubServiceProvider).markBulkMemberInviteSent(
              clubId: clubId,
            );
        _ref.invalidate(clubForMembersProvider(clubId));
      }

      if (!_isMounted()) return;
      showInviteSendFeedback(_context(), result: result, members: eligible);
      _ref.invalidate(clubMembersWithInvitesProvider(clubId));
    } catch (error) {
      if (!_isMounted()) return;
      ScaffoldMessenger.of(_context()).clearSnackBars();
      ViroStatusToast.show(
        _context(),
        message: callableErrorMessage(
          error,
          fallback: AppCopy.members.inviteSendImpossible,
        ),
        success: false,
        duration: const Duration(seconds: 4),
      );
    } finally {
      _busy = false;
      _progressDone = 0;
      _progressTotal = 0;
      _progressName = null;
      if (_isMounted()) _setState(() {});
    }
  }
}
