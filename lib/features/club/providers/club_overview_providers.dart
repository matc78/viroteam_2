import 'package:viro_team_v2/features/fees/models/fee_season.dart';
import 'package:viro_team_v2/features/fees/models/member_fee.dart';

/// État de la cotisation résumé pour la fiche club (pastille du menu).
enum ClubFeeSummaryKind { upToDate, due }

/// Cotisation de la saison active, réduite à ce que la fiche club affiche.
class ClubFeeSummary {
  const ClubFeeSummary({required this.kind, this.remainingCents = 0});

  final ClubFeeSummaryKind kind;
  final int remainingCents;
}

/// Résume [fee] pour [season] : à jour (payé, exonéré ou rien à régler) ou
/// montant restant dû.
ClubFeeSummary summarizeFee(MemberFee fee, FeeSeason season) {
  if (fee.status == MemberFeeStatus.paye ||
      fee.status == MemberFeeStatus.exonere) {
    return const ClubFeeSummary(kind: ClubFeeSummaryKind.upToDate);
  }
  final remaining = fee.remainingCents(season);
  if (remaining <= 0) {
    return const ClubFeeSummary(kind: ClubFeeSummaryKind.upToDate);
  }
  return ClubFeeSummary(
    kind: ClubFeeSummaryKind.due,
    remainingCents: remaining,
  );
}
