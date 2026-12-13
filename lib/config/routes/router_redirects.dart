import 'package:viro_team_v2/config/routes/app_routes.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/models/viro_user.dart';

/// Helpers de redirection liés au profil (complétion du nom, création de
/// club), extraits de `lib/config/routes.dart`.

/// `true` si le routeur doit envoyer [user] sur la création de club : pas de
/// club, profil non finalisé, intention « fondateur », et pas de parcours
/// d’invitation en cours ([inInvitationFlow] : écran `/join*` ou invitation
/// en attente). Un invité n’est ainsi jamais bloqué dans `/club-setup`.
bool needsClubSetupRedirect({
  required ViroUser user,
  required SignUpIntent intent,
  required bool inInvitationFlow,
}) {
  if (inInvitationFlow) return false;
  return !user.hasClubs &&
      !user.profileCompleted &&
      intent == SignUpIntent.founder;
}

/// Location `signup?complete=1` pour confirmer prénom / nom : intention
/// « rejoindre » si [intent] l’est ou si un parcours d’invitation est en
/// cours ([inInvitationFlow]), en conservant le [code] d’invitation saisi.
String completeNamesLocation({
  required SignUpIntent intent,
  required bool inInvitationFlow,
  String? code,
}) {
  final isJoin = inInvitationFlow || intent == SignUpIntent.join;
  final trimmedCode = code?.trim();
  return Uri(
    path: AppRoutes.signup,
    queryParameters: {
      'complete': '1',
      'intent': isJoin ? 'join' : 'founder',
      if (trimmedCode != null && trimmedCode.isNotEmpty) 'code': trimmedCode,
    },
  ).toString();
}
