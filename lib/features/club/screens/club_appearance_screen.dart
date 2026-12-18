import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/config/navigation_fallback.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/features/club/providers/club_detail_providers.dart';
import 'package:viro_team_v2/features/club/widgets/club_appearance_preview.dart';
import 'package:viro_team_v2/features/club/widgets/club_brand_color_picker.dart';
import 'package:viro_team_v2/features/club/widgets/club_context_avatar.dart';
import 'package:viro_team_v2/features/club_setup/club_setup_defaults.dart';
import 'package:viro_team_v2/models/club.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/utils/club_color.dart';
import 'package:viro_team_v2/widgets/common/viro_empty_error_state.dart';
import 'package:viro_team_v2/widgets/common/viro_pressable.dart';
import 'package:viro_team_v2/widgets/common/club_accent_theme.dart';
import 'package:viro_team_v2/widgets/common/viro_primary_button.dart';
import 'package:viro_team_v2/widgets/common/viro_scaffold.dart';
import 'package:viro_team_v2/widgets/common/viro_status_toast.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/widgets/common/viro_logo_loader.dart';

/// Écran admin : logo et couleur de marque du club.
class ClubAppearanceScreen extends ConsumerStatefulWidget {
  const ClubAppearanceScreen({super.key, required this.clubId});

  final String clubId;

  @override
  ConsumerState<ClubAppearanceScreen> createState() =>
      _ClubAppearanceScreenState();
}

class _ClubAppearanceScreenState extends ConsumerState<ClubAppearanceScreen> {
  String? _selectedPrimaryHex;
  String? _selectedSecondaryHex;
  Uint8List? _logoPreviewBytes;
  bool _saving = false;

  Future<void> _pickLogo() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 85,
    );
    if (file == null || !mounted) return;
    final bytes = await file.readAsBytes();
    setState(() => _logoPreviewBytes = bytes);
  }

  @override
  Widget build(BuildContext context) {
    final clubId = widget.clubId;
    final clubAsync = ref.watch(clubProvider(clubId));

    final club = clubAsync.value;
    final rawStoredHex = club?.brandColorHex ?? ClubSetupDefaults.brandColorHex;
    final storedParts = splitBrandColorHex(sanitizeBrandColorHex(rawStoredHex));
    final previewPrimaryHex = _selectedPrimaryHex ?? storedParts.primary;
    final fallbackAccent = ref.watch(clubMemberAccentProvider(clubId));
    final previewAccent =
        parseBrandColorHex(previewPrimaryHex) ?? fallbackAccent;
    final palette = context.viroPalette;

    return ClubAccentTheme(
      accentColor: previewAccent,
      child: ViroScaffold(
        fallbackRoute: AppRoutes.clubDetailPath(widget.clubId),
        appBar: ViroAppBar(
          fallbackRoute: AppRoutes.clubDetailPath(widget.clubId),
          title: Text(AppCopy.club.appearanceTitle),
        ),
        body: clubAsync.when(
          loading: () => const Center(child: ViroLogoLoader()),
          error: (_, _) => const ViroErrorState(),
          data: (club) {
            if (club == null) {
              return Center(child: Text(AppCopy.common.clubNotFound));
            }

            final rawStoredHex =
                club.brandColorHex ?? ClubSetupDefaults.brandColorHex;
            final storedHex = sanitizeBrandColorHex(rawStoredHex);
            final storedParts = splitBrandColorHex(storedHex);
            final currentPrimaryHex =
                _selectedPrimaryHex ?? storedParts.primary;
            final currentSecondaryHex =
                _selectedSecondaryHex ?? storedParts.secondary;
            final currentHex = encodeBrandColorHex(
              primary: currentPrimaryHex,
              secondary: currentSecondaryHex,
            );
            final brandColors = resolveClubBrandColors(
              brandColorHex: currentHex,
              clubId: clubId,
            );
            final colorChanged = !clubBrandColorsMatch(
              currentHex,
              rawStoredHex,
            );
            final logoChanged = _logoPreviewBytes != null;
            final hasChanges = colorChanged || logoChanged;
            final bottomSafeInset = MediaQuery.paddingOf(context).bottom;
            const fadeHeight = ViroSpacing.lg;
            // Hauteur de la barre fixe (fondu + padding + bouton + safe area).
            final saveBarHeight =
                fadeHeight +
                ViroSpacing.sm +
                ViroSpacing.buttonHeightLarge +
                ViroSpacing.md +
                bottomSafeInset;

            return Stack(
              children: [
                ListView(
                  padding: EdgeInsets.fromLTRB(
                    ViroSpacing.screenHorizontal,
                    ViroSpacing.screenHorizontal,
                    ViroSpacing.screenHorizontal,
                    saveBarHeight + ViroSpacing.md,
                  ),
                  children: [
                    Text(
                      AppCopy.club.logoSection,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: palette.readableAccent(brandColors.primary),
                      ),
                    ),
                    const SizedBox(height: ViroSpacing.sm),
                    Center(
                      child: Column(
                        children: [
                          ClubContextAvatar(
                            club: club,
                            accentColor: brandColors.primary,
                            logoPreviewBytes: _logoPreviewBytes,
                            size: 88,
                            borderRadius: 20,
                            onEdit: _pickLogo,
                          ),
                          const SizedBox(height: ViroSpacing.xs),
                          ViroPressable(
                            onTap: _pickLogo,
                            borderRadius: BorderRadius.circular(
                              ViroSpacing.buttonRadius,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: ViroSpacing.sm,
                                vertical: ViroSpacing.xs,
                              ),
                              child: Text(
                                _logoPreviewBytes != null ||
                                        (club.logoUrl?.trim().isNotEmpty ??
                                            false)
                                    ? AppCopy.club.editLogo
                                    : AppCopy.club.changeLogo,
                                style: Theme.of(context).textTheme.labelLarge
                                    ?.copyWith(
                                      color: palette.readableAccent(
                                        brandColors.primary,
                                      ),
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: ViroSpacing.lg),
                    ClubAppearancePreview(
                      club: club,
                      brandColors: brandColors,
                      logoPreviewBytes: _logoPreviewBytes,
                    ),
                    const SizedBox(height: ViroSpacing.lg),
                    Text(
                      AppCopy.club.clubColorSection,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: palette.readableAccent(brandColors.primary),
                      ),
                    ),
                    const SizedBox(height: ViroSpacing.xs),
                    Text(
                      AppCopy.club.clubColorHelper,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: ViroSpacing.md),
                    Center(
                      child: ClubBrandColorPicker(
                        selectedPrimaryHex: currentPrimaryHex,
                        selectedSecondaryHex: currentSecondaryHex,
                        onPrimarySelected: (hex) {
                          setState(() {
                            _selectedPrimaryHex = hex;
                            if (clubBrandColorsMatch(
                              _selectedSecondaryHex,
                              hex,
                            )) {
                              _selectedSecondaryHex = null;
                            }
                          });
                        },
                        onSecondaryToggled: (hex) {
                          setState(() => _selectedSecondaryHex = hex);
                        },
                      ),
                    ),
                  ],
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IgnorePointer(
                        child: SizedBox(
                          height: fadeHeight,
                          width: double.infinity,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  palette.background.withValues(alpha: 0),
                                  palette.background,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      ColoredBox(
                        color: palette.background,
                        child: SafeArea(
                          top: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(
                              ViroSpacing.screenHorizontal,
                              ViroSpacing.sm,
                              ViroSpacing.screenHorizontal,
                              ViroSpacing.md,
                            ),
                            child: ViroPrimaryButton(
                              label: AppCopy.common.save,
                              isLoading: _saving,
                              onPressed: !hasChanges || _saving
                                  ? null
                                  : () => _save(
                                      club: club,
                                      brandColorHex: currentHex,
                                      colorChanged: colorChanged,
                                      logoChanged: logoChanged,
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _save({
    required Club club,
    required String brandColorHex,
    required bool colorChanged,
    required bool logoChanged,
  }) async {
    setState(() => _saving = true);
    try {
      final clubService = ref.read(clubServiceProvider);
      if (logoChanged && _logoPreviewBytes != null) {
        await clubService.updateClubLogo(
          clubId: widget.clubId,
          logoBytes: _logoPreviewBytes!,
        );
      }
      if (colorChanged) {
        await clubService.updateBrandColor(
          clubId: widget.clubId,
          brandColorHex: brandColorHex,
        );
      }
      invalidateClubVisualCaches(ref, widget.clubId);
      if (mounted) {
        ViroStatusToast.show(
          context,
          message: AppCopy.club.appearanceSaved,
          success: true,
        );
        popOrGo(context, AppRoutes.clubDetailPath(widget.clubId));
      }
    } catch (_) {
      if (mounted) {
        ViroStatusToast.show(
          context,
          message: AppCopy.common.saveFailedRetry,
          success: false,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
