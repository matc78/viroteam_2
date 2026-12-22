import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_access_providers.dart';
import 'package:viro_team_v2/features/clubs/providers/user_clubs_provider.dart';
import 'package:viro_team_v2/features/guide/providers/club_guide_controller.dart';
import 'package:viro_team_v2/features/guide/providers/club_launch_guides_provider.dart';
import 'package:viro_team_v2/features/home/providers/home_teams_provider.dart';
import 'package:viro_team_v2/providers/session_provider.dart';

/// Club du guide à rejouer depuis l'aide de l'accueil (« ? ») : le club actif si l'utilisateur
/// y est admin, sinon son premier club où il l'est ; `null` = rien à rejouer.
final clubGuideHelpClubIdProvider = Provider<String?>((ref) {
  final clubs = ref.watch(userClubsProvider).value;
  if (clubs == null) return null;
  final adminClubIds = [
    for (final entry in clubs)
      if (entry.isLicensed &&
          ref.watch(clubAccessProvider(entry.club.id)).isAdmin)
        entry.club.id,
  ];
  final active = ref.watch(sessionProvider).activeClubId;
  if (active != null && adminClubIds.contains(active)) return active;
  return adminClubIds.isEmpty ? null : adminClubIds.first;
});

/// Club et nature de la carte du guide sur l'accueil : proposition
/// ([isOffer]) ou rappel.
typedef ClubGuideHomeTarget = ({String clubId, bool isOffer});

/// Carte du guide à afficher sur l'accueil, `null` si aucune (ou si un guide
/// est en cours). Proposition : admin d'un club sans équipe et sans réponse ;
/// sinon rappel d'un guide remis à plus tard ou quitté.
final clubGuideHomeTargetProvider = Provider<ClubGuideHomeTarget?>((ref) {
  if (ref.watch(clubGuideControllerProvider) != null) return null;
  final user = ref.watch(viroUserProvider).value;
  final clubs = ref.watch(userClubsProvider).value;
  final teamsByClub = ref.watch(homeClubTeamsProvider).value;
  final guides = ref.watch(clubLaunchGuidesProvider).value;
  if (user == null || clubs == null || teamsByClub == null || guides == null) {
    return null;
  }

  final clubIds = [
    for (final entry in clubs)
      if (entry.isLicensed) entry.club.id,
  ];
  bool isAdmin(String clubId) => ref.watch(clubAccessProvider(clubId)).isAdmin;

  final offer = pickClubGuideOffer(
    clubIds: clubIds,
    isAdmin: isAdmin,
    teamCountByClub: {
      for (final entry in teamsByClub.entries) entry.key: entry.value.length,
    },
    guides: guides,
  );
  if (offer != null) return (clubId: offer, isOffer: true);
  final reminder = pickClubGuideReminder(
    clubIds: clubIds,
    isAdmin: isAdmin,
    guides: guides,
  );
  return reminder == null ? null : (clubId: reminder, isOffer: false);
});
