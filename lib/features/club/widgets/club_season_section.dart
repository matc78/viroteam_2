import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/utils/locker_trophy_display.dart';
import 'package:viro_team_v2/features/club/utils/locker_view.dart';
import 'package:viro_team_v2/features/club/widgets/club_section_heading.dart';
import 'package:viro_team_v2/widgets/lists/club_season_summary_list_tile.dart';

/// « Ta saison » (ou « Sa saison, Léo ») sur la fiche club : présence et rang
/// dans l'équipe, série en cours et record ; « Détail › » ouvre le vestiaire.
class ClubSeasonSection extends StatelessWidget {
  const ClubSeasonSection({
    super.key,
    required this.title,
    required this.presencePercent,
    required this.streak,
    required this.bestStreak,
    required this.onOpenDetail,
    this.presenceRank,
  });

  final String title;
  final int presencePercent;

  /// Rang au métronome dans l'équipe ; `null` si non classé.
  final int? presenceRank;
  final int streak;
  final int bestStreak;
  final VoidCallback onOpenDetail;

  @override
  Widget build(BuildContext context) {
    final copy = AppCopy.clubLocker;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClubSectionHeading(
          title: title,
          actionLabel: copy.seasonDetail,
          actionSemantics: copy.seasonDetailSemantics,
          onAction: onOpenDetail,
        ),
        ClubSeasonSummaryListTile(
          icon: LockerTrophyDisplay.icon(LockerTrophyKey.presence),
          title: copy.seasonPresenceTitle(presencePercent),
          detail: copy.seasonPresenceDetail(presenceRank),
        ),
        const SizedBox(height: ViroSpacing.xs),
        ClubSeasonSummaryListTile(
          icon: LockerTrophyDisplay.icon(LockerTrophyKey.streak),
          title: copy.seasonStreakTitle(streak),
          detail: copy.seasonStreakDetail(bestStreak),
        ),
      ],
    );
  }
}
