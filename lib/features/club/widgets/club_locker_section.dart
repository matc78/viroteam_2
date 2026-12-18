import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/config/viro_club_showcase.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/providers/club_audience_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_locker_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_showcase_providers.dart';
import 'package:viro_team_v2/features/club/services/club_analytics.dart';
import 'package:viro_team_v2/features/club/utils/locker_scopes.dart';
import 'package:viro_team_v2/features/club/utils/locker_trophy_display.dart';
import 'package:viro_team_v2/features/club/utils/locker_trophy_tap.dart';
import 'package:viro_team_v2/features/club/utils/locker_update_schedule.dart';
import 'package:viro_team_v2/features/club/utils/locker_view.dart';
import 'package:viro_team_v2/features/club/widgets/locker_player_card.dart';
import 'package:viro_team_v2/features/club/widgets/locker_podium.dart';
import 'package:viro_team_v2/features/club/widgets/locker_scope_selector.dart';
import 'package:viro_team_v2/features/club/widgets/locker_spicy_section.dart';
import 'package:viro_team_v2/features/settings/providers/analytics_consent_provider.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/providers/usage_tracking_provider.dart';
import 'package:viro_team_v2/services/analytics_consent_service.dart';
import 'package:viro_team_v2/utils/date_format_fr.dart';
import 'package:viro_team_v2/widgets/common/section_shimmer.dart';
import 'package:viro_team_v2/widgets/common/viro_empty_error_state.dart';
import 'package:viro_team_v2/widgets/common/viro_pressable.dart';
import 'package:viro_team_v2/widgets/lists/locker_trophy_list_tile.dart';

/// Contenu de l'écran « Le vestiaire » : période, sélecteur de périmètre
/// (masqué s'il n'y a qu'une puce), carte perso, podium du trophée phare,
/// liste des trophées et date de mise à jour. Aucune puce ou rien à
/// montrer : état vide.
class ClubLockerSection extends ConsumerWidget {
  const ClubLockerSection({super.key, required this.clubId});

  final String clubId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final copy = AppCopy.clubLocker;
    final scopesAsync = ref.watch(lockerScopesProvider(clubId));
    final scopes = scopesAsync.value ?? const <LockerScope>[];
    final scope = ref.watch(activeLockerScopeProvider(clubId));

    // Marge intérieure de la carte sur tout, sauf le sélecteur de puces : il
    // défile de bord à bord de la carte et porte lui-même cette marge.
    Widget inset(Widget child) => Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: ViroSpacing.screenHorizontal,
      ),
      child: child,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Le titre « Le vestiaire » est dans la barre de l'écran.
        inset(
          Padding(
            padding: const EdgeInsets.only(bottom: ViroSpacing.sm + 6),
            child: Text(
              copy.sectionSubtitle,
              style: theme.bodyMedium?.copyWith(color: palette.textSecondary),
            ),
          ),
        ),
        if (!scopesAsync.hasValue && scopesAsync.hasError)
          inset(ViroErrorState(message: copy.loadError))
        else if (!scopesAsync.hasValue)
          inset(_loading)
        else if (scope == null)
          inset(_emptyState())
        else ...[
          if (scopes.length > 1)
            LockerScopeSelector(
              scopes: scopes,
              selectedId: scope.id,
              onSelected: (id) => _selectScope(ref, scopes, id),
            ),
          // Réglage des trophées piquants : coach de l'équipe (ou droit
          // manageTeams) seulement, sinon rien.
          if (scope.teamId case final teamId?)
            inset(LockerSpicyScopeToggle(clubId: clubId, teamId: teamId)),
          inset(_LockerScopeContent(clubId: clubId, scope: scope)),
        ],
      ],
    );
  }

  /// Choisit la puce [id] et le signale (genre de périmètre, jamais
  /// l'équipe).
  void _selectScope(WidgetRef ref, List<LockerScope> scopes, String id) {
    ref.read(selectedLockerScopeIdProvider(clubId).notifier).select(id);
    final kind = scopes.where((scope) => scope.id == id).firstOrNull?.kind;
    if (kind == null) return;
    ref
        .read(clubAnalyticsProvider)
        .trackLockerScopeChanged(
          scopeKind: ClubAnalytics.snakeId(kind),
          role: ref.read(clubAnalyticsRoleProvider(clubId)),
        );
  }

  /// Chargement (puces ou contenu) : même squelette partout.
  static const Widget _loading = Padding(
    padding: EdgeInsets.only(top: ViroSpacing.md),
    child: SectionShimmer(itemCount: 3),
  );

  /// État vide : sans puce, inviter à rejoindre une équipe ; puce sans
  /// stats, patienter.
  static Widget _emptyState({bool hasScope = false}) => ViroEmptyState(
    icon: ViroIcons.lockerShirt,
    message: hasScope
        ? AppCopy.clubLocker.notEnoughSessions(lockerMinConvocations)
        : AppCopy.clubLocker.emptyTitle,
    hint: hasScope
        ? AppCopy.clubLocker.notEnoughSessionsHint
        : AppCopy.clubLocker.emptyBody,
  );
}

/// Contenu d'une puce : carte perso, podium, trophées, mise à jour.
class _LockerScopeContent extends ConsumerWidget {
  const _LockerScopeContent({required this.clubId, required this.scope});

  final String clubId;
  final LockerScope scope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewAsync = ref.watch(lockerViewProvider(clubId));
    return viewAsync.when(
      skipLoadingOnReload: true,
      loading: () => ClubLockerSection._loading,
      error: (_, _) => ViroErrorState(message: AppCopy.clubLocker.loadError),
      data: (view) => view.isEmpty
          ? ClubLockerSection._emptyState(hasScope: true)
          : _LockerViewBody(clubId: clubId, scope: scope, view: view),
    );
  }
}

class _LockerViewBody extends ConsumerWidget {
  const _LockerViewBody({
    required this.clubId,
    required this.scope,
    required this.view,
  });

  final String clubId;
  final LockerScope scope;
  final LockerView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final copy = AppCopy.clubLocker;
    final card = view.card;
    final podium = view.podium;
    final computedAt = view.computedAt;
    final target = ref.watch(selectedClubAudienceProvider(clubId));
    // « Aide le dev » tant que la mesure d’audience n’a jamais été demandée.
    final askHelp =
        ref.watch(analyticsConsentProvider) == AnalyticsConsent.unknown;
    // Déjà dans la course mais seul : le dire plutôt que « Rejoins ».
    final waiting =
        !(target?.isChild ?? false) &&
        ref.watch(usageStatsOptInProvider).value == true;
    final blockTitleStyle = theme.titleMedium?.copyWith(
      fontSize: ViroClubShowcase.blockTitleSize,
      fontWeight: FontWeight.w800,
      color: palette.textPrimary,
    );

    void onTrophyTap(LockerTrophy trophy) => openLockerTrophy(
      context,
      ref,
      clubId: clubId,
      scope: scope,
      trophy: trophy,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (card != null) ...[
          const SizedBox(height: ViroSpacing.md + 2),
          LockerPlayerCard(
            card: card,
            title: target != null && target.isChild
                ? copy.childCardTitle(target.label)
                : copy.cardTitle,
            teamName: scope.teamName,
            challenge: ref.watch(lockerChallengeProvider(clubId)),
            isChild: target != null && target.isChild,
          ),
        ],
        if (podium != null) ...[
          const SizedBox(height: ViroSpacing.lg),
          Row(
            children: [
              Expanded(
                child: Text(
                  LockerTrophyDisplay.title(podium.key),
                  style: blockTitleStyle,
                ),
              ),
              ViroPressable(
                onTap: () => onTrophyTap(podium),
                floating: false,
                label: copy.seeAllSemantics(
                  LockerTrophyDisplay.title(podium.key),
                ),
                child: ExcludeSemantics(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: ViroSpacing.sm,
                      vertical: ViroSpacing.sm + 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          copy.seeAll,
                          style: theme.labelLarge?.copyWith(
                            color: palette.readableAccent(palette.accent),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        ViroIcon(
                          ViroIcons.chevronRight,
                          size: ViroSpacing.md,
                          color: palette.readableAccent(palette.accent),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          Text(
            LockerTrophyDisplay.subtitle(podium.key),
            style: theme.bodySmall?.copyWith(color: palette.textSecondary),
          ),
          const SizedBox(height: ViroSpacing.sm),
          LockerPodium(trophy: podium),
        ],
        if (view.trophies.any(_hasTile)) ...[
          const SizedBox(height: ViroSpacing.lg + 6),
          Text(copy.trophiesTitle, style: blockTitleStyle),
          const SizedBox(height: ViroSpacing.xs + 2),
          for (final trophy in view.trophies)
            if (_hasTile(trophy))
              _trophyTile(
                trophy,
                askHelp: askHelp,
                waiting: waiting,
                onTap: () => onTrophyTap(trophy),
              ),
        ],
        if (computedAt != null) ...[
          const SizedBox(height: ViroSpacing.md),
          // Date et heure exactes du dernier calcul, puis du prochain.
          Text(
            '${copy.updatedAt(formatDayMonthAtTime(computedAt))}\n'
            '${copy.nextUpdateAt(formatDayMonthAtTime(nextLockerUpdate(DateTime.now())))}',
            textAlign: TextAlign.center,
            style: theme.labelSmall?.copyWith(color: palette.textMuted),
          ),
        ],
      ],
    );
  }

  /// Vrai si le trophée a une tuile : un détenteur, l'état « Rejoins la
  /// course » ou le doigt d'or (toujours montré, même sans record).
  static bool _hasTile(LockerTrophy trophy) =>
      trophy.joinRace ||
      trophy.rows.isNotEmpty ||
      trophy.key == LockerTrophyKey.goldenFinger;

  /// Tuile d'un trophée, détenue par sa première ligne (classée d'abord),
  /// l'invitation « Rejoins la course », ou « Personne n'a encore joué »
  /// (trophée sans ligne : le doigt d'or sans record).
  static Widget _trophyTile(
    LockerTrophy trophy, {
    required bool askHelp,
    required bool waiting,
    required VoidCallback onTap,
  }) {
    if (trophy.joinRace) {
      return LockerTrophyListTile.joinRace(
        title: LockerTrophyDisplay.title(trophy.key),
        subtitle: LockerTrophyDisplay.subtitle(trophy.key),
        icon: LockerTrophyDisplay.icon(trophy.key),
        toneColor: LockerTrophyDisplay.tone(trophy.key),
        askHelp: askHelp,
        waiting: waiting,
        onTap: onTap,
      );
    }
    if (trophy.rows.isEmpty) {
      return LockerTrophyListTile.empty(
        title: LockerTrophyDisplay.title(trophy.key),
        subtitle: LockerTrophyDisplay.subtitle(trophy.key),
        icon: LockerTrophyDisplay.icon(trophy.key),
        toneColor: LockerTrophyDisplay.tone(trophy.key),
        emptyLabel: AppCopy.clubLocker.goldenFingerNoRecord,
        onTap: onTap,
      );
    }
    final holder = trophy.rows.first;
    return LockerTrophyListTile(
      title: LockerTrophyDisplay.title(trophy.key),
      subtitle: LockerTrophyDisplay.subtitle(trophy.key),
      holderName: holder.name,
      holderPhotoUrl: holder.photoUrl,
      holderIsMe: holder.isMe,
      valueLabel: LockerTrophyDisplay.rowValue(trophy.key, holder),
      icon: LockerTrophyDisplay.icon(trophy.key),
      toneColor: LockerTrophyDisplay.tone(trophy.key),
      onTap: onTap,
    );
  }
}
