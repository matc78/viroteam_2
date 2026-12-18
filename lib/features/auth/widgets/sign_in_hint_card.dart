import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/auth/providers/sign_in_hint_provider.dart';
import 'package:viro_team_v2/features/auth/widgets/auth_social_buttons.dart';
import 'package:viro_team_v2/models/sign_in_hint.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/services/auth_exceptions.dart';
import 'package:viro_team_v2/utils/viro_snackbar.dart';
import 'package:viro_team_v2/widgets/common/viro_card.dart';

/// Carte « Re-salut ! » de l'écran Bienvenue : propose de se reconnecter avec
/// la méthode retenue dans [hint] (Google, Apple ou e-mail).
///
/// La connexion sociale est lancée ici ; la navigation suit le routeur.
class SignInHintCard extends ConsumerStatefulWidget {
  const SignInHintCard({super.key, required this.hint});

  final SignInHint hint;

  @override
  ConsumerState<SignInHintCard> createState() => _SignInHintCardState();
}

class _SignInHintCardState extends ConsumerState<SignInHintCard> {
  bool _loading = false;

  Future<void> _signInWithProvider() async {
    final isGoogle = widget.hint.method == SignInMethod.google;
    setState(() => _loading = true);
    try {
      final auth = ref.read(authServiceProvider);
      if (isGoogle) {
        await auth.signInWithGoogle();
      } else {
        await auth.signInWithApple();
      }
    } on AuthCanceledException {
      // Annulation volontaire.
    } on EmailUsedWithPasswordException {
      if (mounted) context.push(AppRoutes.login);
    } catch (_) {
      if (mounted) {
        ViroSnackBar.show(
          context,
          isGoogle
              ? AppCopy.auth.googleLoginFailed
              : AppCopy.auth.appleLoginFailed,
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _methodButton() {
    switch (widget.hint.method) {
      case SignInMethod.google:
        return GoogleSignInButton(
          onPressed: _loading ? null : _signInWithProvider,
          isLoading: _loading,
        );
      case SignInMethod.apple when AppleSignInButton.isSupported:
        return AppleSignInButton(
          onPressed: _loading ? null : _signInWithProvider,
          isLoading: _loading,
        );
      case SignInMethod.apple:
      case SignInMethod.password:
        return ElevatedButton(
          onPressed: () => context.push(AppRoutes.login),
          child: Text(AppCopy.auth.welcomeBackEmailAction),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final maskedEmail = widget.hint.maskedEmail;
    return ViroCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            AppCopy.auth.welcomeBackTitle,
            style: theme.titleLarge?.copyWith(
              color: palette.brandText,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: ViroSpacing.xs),
          Text(
            AppCopy.auth.welcomeBackHint,
            style: theme.bodyMedium?.copyWith(color: palette.textSecondary),
          ),
          const SizedBox(height: ViroSpacing.md),
          _methodButton(),
          if (maskedEmail != null) ...[
            const SizedBox(height: ViroSpacing.sm),
            Text(
              maskedEmail,
              textAlign: TextAlign.center,
              style: theme.bodySmall?.copyWith(color: palette.textSecondary),
            ),
          ],
          TextButton(
            onPressed: () => ref.read(signInHintProvider.notifier).forget(),
            child: Text(AppCopy.auth.welcomeBackNotYou),
          ),
        ],
      ),
    );
  }
}
