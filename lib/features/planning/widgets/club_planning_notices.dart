import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/providers/club_detail_providers.dart';
import 'package:viro_team_v2/features/planning/providers/planning_notice_providers.dart';
import 'package:viro_team_v2/models/planning_notice.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/utils/viro_snackbar.dart';
import 'package:viro_team_v2/widgets/lists/planning_notice_list_tile.dart';

/// Avis de planning fédération à traiter (accusé / rétablissement), en tête
/// du planning du club. Ce sont ceux de la fiche du compte connecté : rien
/// sans fiche (parent seul) ni sans avis. Au-delà de
/// [maxHeightFactor] de l'écran, la liste défile.
class ClubPlanningNotices extends ConsumerStatefulWidget {
  const ClubPlanningNotices({super.key, required this.clubId});

  final String clubId;

  /// Part maximale de la hauteur d'écran occupée par les avis.
  static const double maxHeightFactor = 0.4;

  @override
  ConsumerState<ClubPlanningNotices> createState() =>
      _ClubPlanningNoticesState();
}

class _ClubPlanningNoticesState extends ConsumerState<ClubPlanningNotices> {
  final _busyNoticeIds = <String>{};

  /// Lance [action] sur [notice] (bouton occupé pendant l'appel) puis
  /// affiche [successMessage], ou l'erreur générique.
  Future<void> _run(
    PlanningNotice notice,
    Future<void> Function() action,
    String successMessage,
  ) async {
    setState(() => _busyNoticeIds.add(notice.id));
    try {
      await action();
      if (!mounted) return;
      ViroSnackBar.show(context, successMessage);
    } catch (_) {
      if (!mounted) return;
      ViroSnackBar.show(context, AppCopy.planning.federationNoticeActionFailed);
    } finally {
      if (mounted) setState(() => _busyNoticeIds.remove(notice.id));
    }
  }

  void _acknowledge(PlanningNotice notice) => unawaited(
    _run(
      notice,
      () => ref
          .read(planningNoticeServiceProvider)
          .acknowledge(clubId: widget.clubId, noticeId: notice.id),
      AppCopy.planning.federationNoticeAcked,
    ),
  );

  void _restore(PlanningNotice notice) => unawaited(
    _run(
      notice,
      () => ref
          .read(planningNoticeServiceProvider)
          .restore(
            clubId: widget.clubId,
            eventId: notice.eventId,
            noticeId: notice.id,
          ),
      AppCopy.planning.federationNoticeRestored,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final clubId = widget.clubId;
    final memberId = ref.watch(clubMemberProvider(clubId)).value?.memberId;
    if (memberId == null) return const SizedBox.shrink();
    final notices =
        ref
            .watch(
              pendingPlanningNoticesProvider((
                clubId: clubId,
                memberId: memberId,
              )),
            )
            .value ??
        const <PlanningNotice>[];
    if (notices.isEmpty) return const SizedBox.shrink();

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight:
            MediaQuery.sizeOf(context).height *
            ClubPlanningNotices.maxHeightFactor,
      ),
      child: ListView.builder(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(
          ViroSpacing.screenHorizontal,
          0,
          ViroSpacing.screenHorizontal,
          ViroSpacing.xs,
        ),
        itemCount: notices.length,
        itemBuilder: (_, index) => PlanningNoticeListTile(
          notice: notices[index],
          busy: _busyNoticeIds.contains(notices[index].id),
          onAcknowledge: () => _acknowledge(notices[index]),
          onRestore: notices[index].isRestore
              ? () => _restore(notices[index])
              : null,
        ),
      ),
    );
  }
}
