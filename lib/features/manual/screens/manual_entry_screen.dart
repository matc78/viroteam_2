import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/manual/models/manual_entry.dart';
import 'package:viro_team_v2/features/manual/providers/manual_providers.dart';
import 'package:viro_team_v2/features/manual/services/manual_analytics.dart';
import 'package:viro_team_v2/features/manual/widgets/manual_access_notice.dart';
import 'package:viro_team_v2/features/manual/widgets/manual_go_actions.dart';
import 'package:viro_team_v2/features/manual/widgets/manual_not_found.dart';
import 'package:viro_team_v2/features/manual/widgets/manual_step_slideshow.dart';
import 'package:viro_team_v2/widgets/common/viro_scaffold.dart';
import 'package:viro_team_v2/widgets/common/viro_status_badge.dart';

/// Fiche du mode d'emploi : étapes en diaporama, puis un « Y aller »
/// par club où le compte a le droit réel, sinon la raison.
class ManualEntryScreen extends ConsumerStatefulWidget {
  const ManualEntryScreen({super.key, required this.entryId});

  final String entryId;

  @override
  ConsumerState<ManualEntryScreen> createState() => _ManualEntryScreenState();
}

class _ManualEntryScreenState extends ConsumerState<ManualEntryScreen> {
  @override
  void initState() {
    super.initState();
    final entry = _find(ref.read(manualEntriesProvider));
    if (entry != null) ref.read(manualAnalyticsProvider).entryOpened(entry.id);
  }

  /// Fiche demandée parmi les fiches visibles, `null` si absente.
  ManualEntry? _find(List<ManualEntry> entries) {
    for (final entry in entries) {
      if (entry.id == widget.entryId) return entry;
    }
    return null;
  }

  void _go(ManualEntry entry, String location) {
    ref.read(manualAnalyticsProvider).goTapped(entry.id);
    unawaited(context.push(location));
  }

  @override
  Widget build(BuildContext context) {
    final entry = _find(ref.watch(manualEntriesProvider));
    if (entry == null) return const ManualNotFound();

    final palette = context.viroPalette;
    final theme = Theme.of(context).textTheme;
    final copy = AppCopy.manual;
    final access = ref.watch(manualEntryAccessProvider(entry));
    final denial = access.denial;
    return ViroScaffold(
      fallbackRoute: AppRoutes.manual,
      appBar: ViroAppBar(
        fallbackRoute: AppRoutes.manual,
        title: Text(copy.categoryName(entry.category.id)),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          ViroSpacing.screenHorizontal,
          ViroSpacing.screenVertical,
          ViroSpacing.screenHorizontal,
          MediaQuery.paddingOf(context).bottom + ViroSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              entry.copy.title,
              style: theme.headlineMedium?.copyWith(
                color: palette.textPrimary,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: ViroSpacing.xs),
            Text(
              entry.copy.summary,
              style: theme.bodyMedium?.copyWith(color: palette.textSecondary),
            ),
            if (entry.requirement.isAdminOnly) ...[
              const SizedBox(height: ViroSpacing.sm),
              Align(
                alignment: Alignment.centerLeft,
                child: ViroStatusBadge(label: copy.adminBadge),
              ),
            ],
            const SizedBox(height: ViroSpacing.md),
            ManualStepSlideshow(entry: entry),
            const SizedBox(height: ViroSpacing.lg),
            if (access.clubs.isNotEmpty)
              ManualGoActions(
                entry: entry,
                clubs: access.clubs,
                nameClubs: ref.watch(manualClubsProvider).length > 1,
                onGo: (location) => _go(entry, location),
              )
            else if (denial != null)
              ManualAccessNotice(denial: denial),
          ],
        ),
      ),
    );
  }
}
