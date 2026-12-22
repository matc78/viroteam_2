import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/models/club_guide_progress.dart';
import 'package:viro_team_v2/providers/service_providers.dart';

/// Avancement du guide de lancement du compte, par `clubId`. Flux distinct du
/// profil ([viroUserProvider] ignore `guides`) : une étape enregistrée ne
/// recharge pas l'accueil.
final clubLaunchGuidesProvider = StreamProvider<Map<String, ClubGuideProgress>>(
  (ref) {
    final uid = ref.watch(authUidProvider);
    if (uid == null) return Stream.value(const {});
    return ref.watch(userServiceProvider).watchClubLaunchGuides(uid);
  },
);
