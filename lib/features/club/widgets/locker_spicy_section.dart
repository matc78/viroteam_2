import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/config/viro_haptics.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/providers/club_access_providers.dart';
import 'package:viro_team_v2/features/club/widgets/locker_spicy_info_sheet.dart';
import 'package:viro_team_v2/features/teams/providers/team_providers.dart';
import 'package:viro_team_v2/models/club_permission.dart';
import 'package:viro_team_v2/models/club_team.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/utils/viro_snackbar.dart';
import 'package:viro_team_v2/widgets/lists/team_locker_spicy_list_tile.dart';

/// Réglage « trophées piquants » d'une équipe dans le vestiaire, pour qui
/// peut l'écrire : coach de l'équipe ou titulaire du droit `manageTeams`
/// (mêmes droits que les règles). Rien pour les autres.
class LockerSpicyScopeToggle extends ConsumerWidget {
  const LockerSpicyScopeToggle({
    super.key,
    required this.clubId,
    required this.teamId,
  });

  final String clubId;
  final String teamId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = ref.watch(clubAccessProvider(clubId));
    if (!access.coachesTeam(teamId) &&
        !access.can(ClubPermission.manageTeams)) {
      return const SizedBox.shrink();
    }
    final team = (ref.watch(clubTeamsProvider(clubId)).value ?? const [])
        .where((team) => team.id == teamId)
        .firstOrNull;
    if (team == null) return const SizedBox.shrink();
    return LockerSpicySection(team: team);
  }
}

/// Bascule optimiste des trophées piquants de [team] : retour à l'état
/// d'origine et snackbar si l'écriture échoue ; le bouton i ouvre
/// l'explication ([LockerSpicyInfoSheet]).
class LockerSpicySection extends ConsumerStatefulWidget {
  const LockerSpicySection({super.key, required this.team});

  final ClubTeam team;

  @override
  ConsumerState<LockerSpicySection> createState() =>
      _LockerSpicySectionState();
}

class _LockerSpicySectionState extends ConsumerState<LockerSpicySection> {
  /// Valeur affichée en attendant que le flux équipe rattrape l'écriture ;
  /// `null` : le flux équipe fait foi.
  bool? _override;

  @override
  void didUpdateWidget(LockerSpicySection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.team.id != widget.team.id ||
        _override == widget.team.lockerSpicyTrophies) {
      _override = null;
    }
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
    onInfo: () => LockerSpicyInfoSheet.show(context),
  );
}
