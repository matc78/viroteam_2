import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_club_showcase.dart';
import 'package:viro_team_v2/config/viro_colors.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/utils/locker_trophy_display.dart';
import 'package:viro_team_v2/features/club/utils/locker_view.dart';
import 'package:viro_team_v2/widgets/common/viro_card.dart';
import 'package:viro_team_v2/widgets/common/viro_status_badge.dart';

/// Carte perso du vestiaire : titre (« Ta carte » ou la saison de l'enfant),
/// équipe et période, rang au métronome, quatre chiffres (présence,
/// convocations, série en cours, meilleure série) et la phrase de défi.
/// Jamais de titulaire ni de banc ici.
class LockerPlayerCard extends StatelessWidget {
  const LockerPlayerCard({
    super.key,
    required this.card,
    required this.title,
    required this.teamName,
    required this.challenge,
    this.isChild = false,
  });

  final LockerCardData card;

  /// « Ta carte », ou `childCardTitle` pour l'enfant suivi.
  final String title;
  final String teamName;

  /// Phrase de défi ; vide → encart masqué.
  final String challenge;

  /// Enfant suivi : la ligne d'avance passe à la troisième personne.
  final bool isChild;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final copy = AppCopy.clubLocker;
    final rank = card.rank;
    // Réactivité : délai après la convoc (ce qui classe à l'éclair), puis
    // avance avant l'événement en info secondaire.
    final medianDelaySec = card.medianDelaySec;
    final avgLeadSec = card.avgLeadSec;
    final delayText = medianDelaySec == null
        ? null
        : copy.leadValue(Duration(seconds: medianDelaySec));
    final leadText = avgLeadSec == null
        ? null
        : copy.leadValue(Duration(seconds: avgLeadSec));
    final reactivityLines = [
      if (delayText != null)
        isChild ? copy.childCardDelay(delayText) : copy.cardDelay(delayText),
      if (leadText != null)
        isChild ? copy.childCardLead(leadText) : copy.cardLead(leadText),
    ];
    final stats = [
      (copy.presenceValue(card.presencePercent), copy.cardPresence),
      ('${card.convoked}', copy.cardConvoked),
      ('${card.streak}', copy.cardStreak),
      ('${card.bestStreak}', copy.cardBestStreak),
    ];

    return ViroCard(
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: ViroClubShowcase.cardAvatarSize,
                height: ViroClubShowcase.cardAvatarSize,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: palette.accentFill,
                  shape: BoxShape.circle,
                ),
                child: ViroIcon(
                  ViroIcons.lockerShirt,
                  size: ViroClubShowcase.trophyIconSize,
                  color: palette.onAccent,
                ),
              ),
              const SizedBox(width: ViroSpacing.sm + 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.titleMedium?.copyWith(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      copy.cardSubtitle(teamName),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.bodySmall?.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (rank != null) ...[
                const SizedBox(width: ViroSpacing.sm),
                ViroStatusBadge(
                  label: copy.rankOf(rank, card.rankedCount),
                  tone: ViroStatusTone.warning,
                ),
              ],
            ],
          ),
          const SizedBox(height: ViroSpacing.md + 2),
          IntrinsicHeight(
            child: Row(
              children: [
                for (final (index, (value, label)) in stats.indexed) ...[
                  if (index > 0)
                    VerticalDivider(
                      width: 1,
                      thickness: 1,
                      color: palette.border,
                    ),
                  Expanded(
                    child: Semantics(
                      label: copy.cardStatSemantics(label, value),
                      excludeSemantics: true,
                      child: Column(
                        children: [
                          Text(
                            value,
                            maxLines: 1,
                            style: theme.headlineSmall?.copyWith(
                              fontSize: ViroClubShowcase.cardStatSize,
                              fontWeight: FontWeight.w800,
                              color: palette.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            label,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            style: theme.labelSmall?.copyWith(
                              color: palette.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (reactivityLines.isNotEmpty) ...[
            const SizedBox(height: ViroSpacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ViroIcon(
                  ViroIcons.lockerQuick,
                  size: ViroSpacing.buttonIconSize,
                  color: palette.textSecondary,
                ),
                const SizedBox(width: ViroSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final line in reactivityLines)
                        Text(
                          line,
                          style: theme.bodySmall?.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ],
          if (challenge.isNotEmpty) ...[
            const SizedBox(height: ViroSpacing.md),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: ViroSpacing.sm + 6,
                vertical: ViroSpacing.sm + 4,
              ),
              decoration: BoxDecoration(
                color: LockerTrophyDisplay.softBackground(
                  ViroColors.sportOrange,
                  palette,
                ),
                borderRadius: BorderRadius.circular(ViroSpacing.cardRadius),
              ),
              child: Row(
                children: [
                  ViroIcon(
                    ViroIcons.lockerFlame,
                    size: ViroSpacing.buttonIconSize,
                    color: LockerTrophyDisplay.softForeground(
                      ViroColors.sportOrange,
                      palette,
                    ),
                  ),
                  const SizedBox(width: ViroSpacing.sm + 2),
                  Expanded(
                    child: Text(
                      challenge,
                      style: theme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                        color: LockerTrophyDisplay.softForeground(
                          ViroColors.sportOrange,
                          palette,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
