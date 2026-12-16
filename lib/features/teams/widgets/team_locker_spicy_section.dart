import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/config/viro_haptics.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/models/club_team.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/utils/viro_snackbar.dart';
import 'package:viro_team_v2/widgets/lists/team_locker_spicy_list_tile.dart';

/// Réglage « trophée du fantôme » d'une équipe (onglet Gérer) : bascule
/// optimiste, retour à l'état d'origine et snackbar si l'écriture échoue.
class TeamLockerSpicySection extends ConsumerStatefulWidget {
  const TeamLockerSpicySection({super.key, required this.team});

  final ClubTeam team;

  @override
  ConsumerState<TeamLockerSpicySection> createState() =>
      _TeamLockerSpicySectionState();
}

class _TeamLockerSpicySectionState
    extends ConsumerState<TeamLockerSpicySection> {
  /// Valeur affichée en attendant que le flux équipe rattrape l'écriture ;
  /// `null` : le flux équipe fait foi.
  bool? _override;

  @override
  void didUpdateWidget(TeamLockerSpicySection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_override == widget.team.lockerSpicyTrophies) _override = null;
  }

  Future<void> _toggle(bool enabled) async {
    ViroHaptics.selection();
    setState(() => _override = enabled);
    try {
      await ref
          .read(lockerStatsServiceProvider)
          .setSpicyTrophies(
            clubId: widget.team.clubId,
            teamId: widget.team.id,
            enabled: enabled,
          );
    } catch (_) {
      if (!mounted) return;
      setState(() => _override = null);
      ViroSnackBar.show(context, AppCopy.clubLocker.spicyToggleError);
    }
  }

  @override
  Widget build(BuildContext context) => TeamLockerSpicyListTile(
    enabled: _override ?? widget.team.lockerSpicyTrophies,
    onChanged: _toggle,
  );
}
