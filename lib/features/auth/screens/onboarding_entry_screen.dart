import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/config/viro_colors.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/auth/providers/sign_in_hint_provider.dart';
import 'package:viro_team_v2/features/auth/widgets/sign_in_hint_card.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/widgets/common/viro_app_version_label.dart';
import 'package:viro_team_v2/widgets/common/viro_card.dart';
import 'package:viro_team_v2/widgets/common/viro_logo.dart';
import 'package:viro_team_v2/widgets/common/viro_scaffold.dart';

class OnboardingEntryScreen extends ConsumerWidget {
  const OnboardingEntryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final authUser = ref.watch(authStateProvider).value;
    final profileAsync = ref.watch(viroUserProvider);
    final needsViroTeamAccount = authUser != null &&
        profileAsync.hasValue &&
        profileAsync.value == null;
    // Souvenir de connexion : seulement déconnecté (sinon le compte est là).
    final signInHint = authUser == null ? ref.watch(signInHintProvider) : null;

    return ViroScaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(ViroSpacing.lg),
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Center(child: ViroLogo(height: 128)),
                          const SizedBox(height: ViroSpacing.xl),
                          if (needsViroTeamAccount) ...[
                            ViroCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      ViroIcon(
                                        ViroIcons.user,
                                        color: ViroColors.sportYellow,
                                        size: 20,
                                      ),
                                      const SizedBox(width: ViroSpacing.sm),
                                      Expanded(
                                        child: Text(
                                          AppCopy.auth.orphanAccountTitle,
                                          style: theme.titleSmall?.copyWith(
                                            color: palette.brandText,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: ViroSpacing.sm),
                                  Text(
                                    AppCopy.auth.orphanAccountHint,
                                    style: theme.bodyMedium?.copyWith(
                                      color: palette.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: ViroSpacing.lg),
                          ],
                          Text(
                            AppCopy.auth.welcomeTitle,
                            style: theme.headlineMedium?.copyWith(
                              color: palette.brandText,
                              fontWeight: FontWeight.w800,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: ViroSpacing.md),
                          Text(
                            AppCopy.auth.welcomeSubtitle,
                            style: theme.bodyLarge?.copyWith(
                              color: palette.textSecondary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: ViroSpacing.xl),
                          _BenefitRow(
                            icon: ViroIcons.calendar,
                            iconColor: ViroColors.sportCyan,
                            text: AppCopy.auth.benefitPlanning,
                          ),
                          _BenefitRow(
                            icon: ViroIcons.users,
                            iconColor: ViroColors.sportGreen,
                            text: AppCopy.auth.benefitRsvp,
                          ),
                          _BenefitRow(
                            icon: ViroIcons.bell,
                            iconColor: ViroColors.sportYellow,
                            text: AppCopy.auth.benefitComms,
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (signInHint != null) ...[
                            SignInHintCard(hint: signInHint),
                            const SizedBox(height: ViroSpacing.lg),
                          ],
                          _AccentButton(
                            label: AppCopy.auth.hasInviteCode,
                            color: ViroColors.sportGreen,
                            outlined: signInHint != null,
                            onPressed: () => context.push(AppRoutes.join),
                          ),
                          if (authUser == null && signInHint == null) ...[
                            const SizedBox(height: ViroSpacing.sm),
                            _AccentButton(
                              label: AppCopy.auth.signInAction,
                              color: palette.accent,
                              outlined: true,
                              onPressed: () => context.push(AppRoutes.login),
                            ),
                          ],
                          const SizedBox(height: ViroSpacing.sm),
                          _AccentButton(
                            label: AppCopy.auth.createClub,
                            color: palette.accent,
                            outlined: true,
                            onPressed: () => context.push(
                              needsViroTeamAccount
                                  ? '${AppRoutes.signup}?intent=founder&complete=1'
                                  : '${AppRoutes.signup}?intent=founder',
                            ),
                          ),
                          const SizedBox(height: ViroSpacing.md),
                          if (authUser != null)
                            TextButton(
                              onPressed: () async {
                                await ref.read(authServiceProvider).signOut();
                                if (context.mounted) {
                                  context.go(AppRoutes.entry);
                                }
                              },
                              child: Text(AppCopy.auth.signOut),
                            ),
                          if (authUser != null)
                            const SizedBox(height: ViroSpacing.md),
                          const ViroAppVersionLabel(),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({
    required this.icon,
    required this.text,
    required this.iconColor,
  });

  final IconData icon;
  final String text;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: ViroSpacing.md),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: ViroIcon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: ViroSpacing.md),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bouton CTA coloré pour l'onboarding (plein ou outlined).
class _AccentButton extends StatelessWidget {
  const _AccentButton({
    required this.label,
    required this.color,
    required this.onPressed,
    this.outlined = false,
  });

  final String label;
  final Color color;
  final VoidCallback onPressed;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(ViroSpacing.cardRadius);

    if (outlined) {
      return SizedBox(
        width: double.infinity,
        height: ViroSpacing.buttonHeightLarge,
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: color,
            side: BorderSide(color: color),
            shape: RoundedRectangleBorder(borderRadius: radius),
          ),
          child: Text(
            label,
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: color),
          ),
        ),
      );
    }

    return SizedBox(
      width: double.infinity,
      height: ViroSpacing.buttonHeightLarge,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: ViroColors.white,
          shape: RoundedRectangleBorder(borderRadius: radius),
          elevation: 0,
        ),
        child: Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
    );
  }
}
