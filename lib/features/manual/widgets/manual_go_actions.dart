import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_manual.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/widgets/club_logo.dart';
import 'package:viro_team_v2/features/manual/models/manual_entry.dart';
import 'package:viro_team_v2/models/club.dart';
import 'package:viro_team_v2/widgets/common/viro_card.dart';
import 'package:viro_team_v2/widgets/common/viro_primary_button.dart';

/// « Y aller » d'une fiche : un bouton par club de [clubs]. Un seul bouton
/// sans nom de club si le compte n'en a qu'un ([nameClubs] à `false`) ou si
/// l'écran est le même pour tous (messagerie).
class ManualGoActions extends StatelessWidget {
  const ManualGoActions({
    super.key,
    required this.entry,
    required this.clubs,
    required this.nameClubs,
    required this.onGo,
  });

  final ManualEntry entry;

  /// Clubs où le compte peut utiliser la fiche (au moins un).
  final List<Club> clubs;
  final bool nameClubs;

  /// Reçoit l'adresse de l'écran à ouvrir.
  final ValueChanged<String> onGo;

  @override
  Widget build(BuildContext context) {
    final copy = AppCopy.manual;
    final first = entry.destination(clubs.first.id);
    if (!nameClubs || !entry.isPerClub) {
      return ViroPrimaryButton(label: copy.go, onPressed: () => onGo(first));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          copy.goIn,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: context.viroPalette.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: ViroSpacing.sm),
        for (final club in clubs)
          _ClubButton(
            club: club,
            onTap: () => onGo(entry.destination(club.id)),
          ),
      ],
    );
  }
}

class _ClubButton extends StatelessWidget {
  const _ClubButton({required this.club, required this.onTap});

  final Club club;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    return ViroCard(
      onTap: onTap,
      margin: const EdgeInsets.only(bottom: ViroSpacing.sm),
      padding: const EdgeInsets.symmetric(
        horizontal: ViroSpacing.md,
        vertical: ViroSpacing.sm,
      ),
      semanticLabel: AppCopy.manual.goInClub(club.name),
      child: ExcludeSemantics(
        child: Row(
          children: [
            ClubLogo(club: club, size: ViroManual.clubLogoSize),
            const SizedBox(width: ViroSpacing.md),
            Expanded(
              child: Text(
                club.name,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: palette.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: ViroSpacing.sm),
            ViroIcon(ViroIcons.chevronRight, color: palette.accent),
          ],
        ),
      ),
    );
  }
}
