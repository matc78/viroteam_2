import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_detail_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_locker_providers.dart';
import 'package:viro_team_v2/features/club/widgets/club_locker_section.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/providers/usage_tracking_provider.dart';
import 'package:viro_team_v2/widgets/common/club_accent_theme.dart';
import 'package:viro_team_v2/widgets/common/viro_refresh_indicator.dart';
import 'package:viro_team_v2/widgets/common/viro_scaffold.dart';

/// Vestiaire complet du club : puces de périmètre, carte perso, podium et
/// tous les trophées. [initialScopeId] (lien « Tout voir » de la fiche club)
/// ouvre directement cette puce.
class ClubLockerScreen extends ConsumerStatefulWidget {
  const ClubLockerScreen({
    super.key,
    required this.clubId,
    this.initialScopeId,
  });

  final String clubId;
  final String? initialScopeId;

  @override
  ConsumerState<ClubLockerScreen> createState() => _ClubLockerScreenState();
}

class _ClubLockerScreenState extends ConsumerState<ClubLockerScreen> {
  /// Message « T'es dans la course » déjà traité pendant ce passage.
  bool _raceNoticeHandled = false;

  @override
  void initState() {
    super.initState();
    // Inscrit à la course (par la mesure d'audience) : le dire une fois.
    ref.listenManual(usageStatsOptInProvider, (_, next) {
      if (next.value == true) _maybeShowRaceNotice();
    }, fireImmediately: true);
    final scopeId = widget.initialScopeId;
    if (scopeId == null || scopeId.isEmpty) return;
    // Après le premier rendu : le provider de la puce vit avec la section.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref
          .read(selectedLockerScopeIdProvider(widget.clubId).notifier)
          .select(scopeId);
    });
  }

  /// Montre une seule fois par compte « T'es dans la course au plus accro »,
  /// avec la sortie possible : l'inscription vient du consentement à la
  /// mesure d'audience, sans demande propre à la course.
  Future<void> _maybeShowRaceNotice() async {
    if (_raceNoticeHandled) return;
    final uid = ref.read(firestoreAuthReadyProvider).value?.uid;
    if (uid == null) return;
    _raceNoticeHandled = true;
    final prefs = ref.read(usageOptInPreferenceServiceProvider);
    if (await prefs.wasRaceNoticeShown(uid) || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(AppCopy.clubLocker.usageRaceNotice)),
      );
    await prefs.markRaceNoticeShown(uid);
  }

  /// Recharge les stats du vestiaire.
  Future<void> _refresh() async {
    ref.invalidate(teamLockerStatsProvider);
    ref.invalidate(teamLockerStaffStatsProvider);
    ref.invalidate(clubLockerStatsProvider(widget.clubId));
  }

  @override
  Widget build(BuildContext context) {
    final clubId = widget.clubId;
    // Garde la puce choisie en vie pendant le chargement des périmètres
    // (lien ouvert à froid) : sinon le provider autoDispose l'oublie.
    ref.watch(selectedLockerScopeIdProvider(clubId));
    return ClubAccentTheme(
      accentColor: ref.watch(clubMemberAccentProvider(clubId)),
      child: ViroScaffold(
        fallbackRoute: AppRoutes.clubDetailPath(clubId),
        appBar: ViroAppBar(
          title: Text(AppCopy.clubLocker.sectionTitle),
          fallbackRoute: AppRoutes.clubDetailPath(clubId),
        ),
        body: ViroRefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            physics: ViroRefreshIndicator.scrollPhysics,
            padding: const EdgeInsets.only(
              top: ViroSpacing.sm,
              bottom: ViroSpacing.xl,
            ),
            children: [ClubLockerSection(clubId: clubId)],
          ),
        ),
      ),
    );
  }
}
