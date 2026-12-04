import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/models/planning_notice.dart';
import 'package:viro_team_v2/providers/service_providers.dart';

/// Notices planning non acquittées pour un membre du club.
final pendingPlanningNoticesProvider = StreamProvider.autoDispose
    .family<List<PlanningNotice>, ({String clubId, String memberId})>((
      ref,
      args,
    ) {
  if (args.clubId.isEmpty || args.memberId.isEmpty) {
    return Stream.value(const []);
  }
  return ref.watch(planningNoticeServiceProvider).watchForMember(
        clubId: args.clubId,
        memberId: args.memberId,
      );
});
