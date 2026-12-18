import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/models/sign_in_hint.dart';
import 'package:viro_team_v2/providers/service_providers.dart';

/// Souvenir de la dernière connexion sur cet appareil (écran Bienvenue).
class SignInHintNotifier extends Notifier<SignInHint?> {
  @override
  SignInHint? build() => ref.read(signInHintServiceProvider).readSync();

  /// Retient [hint] (état immédiat, écriture sur l'appareil en tâche de fond).
  void remember(SignInHint hint) {
    if (state == hint) return;
    state = hint;
    unawaited(ref.read(signInHintServiceProvider).write(hint));
  }

  /// Oublie le souvenir (« Ce n'est pas toi ? », suppression du compte).
  void forget() {
    state = null;
    unawaited(ref.read(signInHintServiceProvider).clear());
  }
}

final signInHintProvider = NotifierProvider<SignInHintNotifier, SignInHint?>(
  SignInHintNotifier.new,
);

/// Retient la méthode de chaque session ouverte (connexion, inscription ou
/// session déjà là au lancement). Une déconnexion ne touche à rien.
/// À `watch` une fois dans `ViroApp`.
final signInHintSyncProvider = Provider<void>((ref) {
  ref.listen(authStateProvider, (previous, next) {
    final user = next.value;
    if (user == null) return;
    final hint = SignInHint.fromProviders(
      providerIds: user.providerData.map((info) => info.providerId).toList(),
      email: user.email,
    );
    if (hint != null) ref.read(signInHintProvider.notifier).remember(hint);
  }, fireImmediately: true);
});
