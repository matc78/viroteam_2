import 'package:flutter/material.dart';
import 'package:viro_team_v2/features/fees/models/member_fee.dart';
import 'package:viro_team_v2/widgets/common/viro_status_badge.dart';

/// Statut de cotisation affiché en [ViroStatusBadge] (Payé, En retard…).
class FeeStatusChip extends StatelessWidget {
  const FeeStatusChip({
    super.key,
    required this.status,
    this.compact = false,
  });

  final MemberFeeDisplayStatus status;
  final bool compact;

  /// Ton du badge pour un statut de cotisation.
  static ViroStatusTone toneFor(MemberFeeDisplayStatus status) =>
      switch (status) {
        MemberFeeDisplayStatus.paye => ViroStatusTone.success,
        MemberFeeDisplayStatus.exonere => ViroStatusTone.neutral,
        MemberFeeDisplayStatus.enRetard => ViroStatusTone.danger,
        MemberFeeDisplayStatus.echeanceAujourdhui => ViroStatusTone.danger,
        MemberFeeDisplayStatus.partiel => ViroStatusTone.info,
        MemberFeeDisplayStatus.aPayer => ViroStatusTone.warning,
      };

  @override
  Widget build(BuildContext context) {
    return ViroStatusBadge(
      label: status.label,
      tone: toneFor(status),
      compact: compact,
    );
  }
}
