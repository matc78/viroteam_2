import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:viro_team_v2/config/viro_colors.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/auth/providers/sign_in_hint_provider.dart';
import 'package:viro_team_v2/features/auth/widgets/auth_social_buttons.dart';
import 'package:viro_team_v2/features/auth/widgets/forgot_password_sheet.dart';
import 'package:viro_team_v2/models/sign_in_hint.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/services/auth_exceptions.dart';
import 'package:viro_team_v2/utils/viro_snackbar.dart';
import 'package:viro_team_v2/widgets/common/viro_app_version_label.dart';
import 'package:viro_team_v2/widgets/common/viro_logo.dart';
import 'package:viro_team_v2/widgets/common/viro_primary_button.dart';
import 'package:viro_team_v2/widgets/common/viro_scaffold.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;
  bool _googleLoading = false;
  bool _appleLoading = false;
  bool _obscurePassword = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Dernière connexion par e-mail sur ce téléphone : on préremplit.
    final hint = ref.read(signInHintProvider);
    if (hint?.method == SignInMethod.password) {
      _emailController.text = hint?.email ?? '';
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Affiche une erreur de connexion si l’écran est encore monté.
  void _showError(String message) {
    if (!mounted) return;
    setState(() => _error = message);
  }

  /// Connexion e-mail / mot de passe.
  ///
  /// Après Auth OK, [GoRouter] redirige seul (loading → home / signup?complete=1).
  /// On ne fait plus de getUser/context.go ici : l’écran est souvent démonté
  /// dès que [authStateProvider] émet, ce qui provoquait des crashes.
  Future<void> _submit() async {
    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final credential = await ref.read(authServiceProvider).signInWithEmail(
            email: _emailController.text,
            password: _passwordController.text,
          );
      if (credential.user == null) {
        _showError(AppCopy.auth.loginFailedRetry);
      }
    } catch (_) {
      _showError(AppCopy.auth.loginFailedCredentials);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Connexion via Google Sign-In (navigation déléguée au routeur).
  Future<void> _signInWithGoogle() async {
    setState(() {
      _googleLoading = true;
      _error = null;
    });

    try {
      final result = await ref.read(authServiceProvider).signInWithGoogle();
      if (result.user == null) {
        _showError(AppCopy.auth.googleLoginFailed);
      }
    } on EmailUsedWithPasswordException catch (error) {
      final email = error.email?.trim();
      if (email != null && email.isNotEmpty && mounted) {
        _emailController.text = email;
      }
      _showError(AppCopy.auth.authErrorAccountExistsDifferentCredential);
    } on AuthCanceledException {
      // Annulation volontaire.
    } catch (_) {
      _showError(AppCopy.auth.googleLoginFailed);
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  /// Ouvre la sheet reset MDP et affiche le succès sur cet écran.
  Future<void> _openForgotPassword() async {
    final emailSent = await showForgotPasswordSheet(
      context,
      initialEmail: _emailController.text,
    );
    if (emailSent == true && mounted) {
      ViroSnackBar.show(context, AppCopy.auth.forgotPasswordEmailSent);
    }
  }

  /// Connexion via Sign in with Apple (navigation déléguée au routeur).
  Future<void> _signInWithApple() async {
    setState(() {
      _appleLoading = true;
      _error = null;
    });

    try {
      final result = await ref.read(authServiceProvider).signInWithApple();
      if (result.user == null) {
        _showError(AppCopy.auth.appleLoginFailed);
      }
    } on EmailUsedWithPasswordException catch (error) {
      final email = error.email?.trim();
      if (email != null && email.isNotEmpty && mounted) {
        _emailController.text = email;
      }
      _showError(AppCopy.auth.authErrorAccountExistsDifferentCredential);
    } on AuthCanceledException {
      // Annulation volontaire.
    } catch (_) {
      _showError(AppCopy.auth.appleLoginFailed);
    } finally {
      if (mounted) setState(() => _appleLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isBusy = _loading || _googleLoading || _appleLoading;
    final errorMessage = _error;

    // Atteint par redirection (`/login` → profil à compléter, invitation) :
    // la pile peut être vide, retour vers Bienvenue.
    return ViroScaffold(
      fallbackRoute: AppRoutes.entry,
      appBar: ViroAppBar(
        fallbackRoute: AppRoutes.entry,
        title: Text(AppCopy.auth.loginTitle),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(ViroSpacing.lg),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: ViroLogo(height: 112)),
                const SizedBox(height: ViroSpacing.sm),
                Center(
                  child: Container(
                    width: 40,
                    height: 3,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2),
                      color: ViroColors.sportGreen,
                    ),
                  ),
                ),
                const SizedBox(height: ViroSpacing.xl),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: AppCopy.auth.emailFieldLabel,
                  ),
                  validator: (v) =>
                      v != null && v.contains('@')
                          ? null
                          : AppCopy.auth.invalidEmail,
                ),
                const SizedBox(height: ViroSpacing.md),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: AppCopy.auth.password,
                    suffixIcon: IconButton(
                      tooltip: _obscurePassword
                          ? AppCopy.auth.showPassword
                          : AppCopy.auth.hidePassword,
                      icon: ViroIcon(
                        _obscurePassword ? ViroIcons.eye : ViroIcons.eyeSlash,
                      ),
                      onPressed: () => setState(
                        () => _obscurePassword = !_obscurePassword,
                      ),
                    ),
                  ),
                  validator: (v) => v != null && v.length >= 6
                      ? null
                      : AppCopy.auth.passwordMin6,
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: isBusy ? null : _openForgotPassword,
                    child: Text(AppCopy.auth.forgotPassword),
                  ),
                ),
                if (errorMessage != null) ...[
                  const SizedBox(height: ViroSpacing.md),
                  Text(
                    errorMessage,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ],
                const SizedBox(height: ViroSpacing.xl),
                ViroPrimaryButton(
                  label: AppCopy.auth.signInAction,
                  isLoading: _loading,
                  onPressed: isBusy ? null : _submit,
                ),
                const AuthDivider(),
                GoogleSignInButton(
                  isLoading: _googleLoading,
                  onPressed: isBusy ? null : _signInWithGoogle,
                ),
                if (AppleSignInButton.isSupported) ...[
                  const SizedBox(height: ViroSpacing.sm),
                  AppleSignInButton(
                    isLoading: _appleLoading,
                    onPressed: isBusy ? null : _signInWithApple,
                  ),
                ],
                const SizedBox(height: ViroSpacing.xl),
                const ViroAppVersionLabel(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
