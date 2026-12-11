import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_colors.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/lineup/providers/match_lineup_providers.dart';
import 'package:viro_team_v2/widgets/common/viro_filter_chip.dart';

/// État affiché sur un onglet de coach.
enum LineupCoachTabState {
  /// Proposition soumise (coche verte).
  submitted,

  /// Rien de soumis (rond gris).
  notSubmitted,

  /// Mon onglet : changements depuis ma dernière soumission (point orange).
  modified,
}

/// Onglets des coachs au-dessus du terrain : « Toi » puis les collègues,
/// chacun avec l’état de sa proposition.
class LineupCoachTabs extends StatelessWidget {
  const LineupCoachTabs({
    super.key,
    required this.tabs,
    required this.selectedCoachUid,
    required this.myDraftDirty,
    required this.onSelect,
  });

  /// Onglets, mon onglet en premier.
  final List<MatchLineupCoachTab> tabs;

  /// Coach dont l’onglet est affiché.
  final String selectedCoachUid;

  /// `true` si ma compo a des changements non soumis.
  final bool myDraftDirty;

  /// Tap sur un onglet.
  final ValueChanged<MatchLineupCoachTab> onSelect;

  /// État d’un [tab] (mon brouillon modifié prime sur « soumise »).
  LineupCoachTabState stateOf(MatchLineupCoachTab tab) {
    if (tab.isMe && myDraftDirty) return LineupCoachTabState.modified;
    return tab.proposal == null
        ? LineupCoachTabState.notSubmitted
        : LineupCoachTabState.submitted;
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppCopy.lineup;
    // Centrés quand ils tiennent sur la largeur, défilants sinon.
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: constraints.maxWidth),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final tab in tabs) ...[
                if (tab != tabs.first) const SizedBox(width: ViroSpacing.xs),
                Builder(
                  builder: (context) {
                    final state = stateOf(tab);
                    final selected = tab.coachUid == selectedCoachUid;
                    return Semantics(
                      button: true,
                      selected: selected,
                      label: copy.coachTabSemantics(
                        label: tab.label,
                        state: switch (state) {
                          LineupCoachTabState.submitted => copy.tabSubmitted,
                          LineupCoachTabState.notSubmitted =>
                            copy.tabNotSubmitted,
                          LineupCoachTabState.modified => copy.tabModified,
                        },
                      ),
                      excludeSemantics: true,
                      child: ViroFilterChip(
                        label: tab.label,
                        selected: selected,
                        onSelected: (_) => onSelect(tab),
                        avatar: _LineupCoachTabMark(
                          state: state,
                          onSelectedChip: selected,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Marque d’état d’un onglet : coche, rond vide ou point orange.
class _LineupCoachTabMark extends StatelessWidget {
  const _LineupCoachTabMark({
    required this.state,
    required this.onSelectedChip,
  });

  final LineupCoachTabState state;

  /// La puce sélectionnée est pleine : marque en blanc pour rester lisible.
  final bool onSelectedChip;

  static const double _size = 16;

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    return switch (state) {
      LineupCoachTabState.submitted => ViroIcon(
        ViroIcons.checkCircle,
        size: _size,
        color: onSelectedChip ? ViroColors.white : ViroColors.success,
      ),
      LineupCoachTabState.notSubmitted => Container(
        width: _size - 4,
        height: _size - 4,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: onSelectedChip ? ViroColors.white : palette.textMuted,
            width: 1.5,
          ),
        ),
      ),
      LineupCoachTabState.modified => Container(
        width: _size - 6,
        height: _size - 6,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: ViroColors.warning,
          border: onSelectedChip
              ? Border.all(color: ViroColors.white, width: 1.5)
              : null,
        ),
      ),
    };
  }
}
