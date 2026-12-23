import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/config/viro_icons.dart';
import 'package:viro_team_v2/config/viro_manual.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/manual/models/manual_entry.dart';
import 'package:viro_team_v2/features/manual/providers/manual_providers.dart';
import 'package:viro_team_v2/features/manual/services/manual_analytics.dart';
import 'package:viro_team_v2/features/manual/services/manual_search.dart';
import 'package:viro_team_v2/features/manual/widgets/manual_category_grid.dart';
import 'package:viro_team_v2/features/manual/widgets/manual_featured_card.dart';
import 'package:viro_team_v2/features/manual/widgets/manual_release_carousel.dart';
import 'package:viro_team_v2/features/manual/widgets/manual_useful_carousel.dart';
import 'package:viro_team_v2/providers/app_releases_provider.dart';
import 'package:viro_team_v2/widgets/common/viro_empty_error_state.dart';
import 'package:viro_team_v2/widgets/common/viro_scaffold.dart';
import 'package:viro_team_v2/widgets/lists/manual_entry_list_tile.dart';

/// Page Mode d'emploi : nouveautés, à la une, recherche, rubriques et fiches les
/// plus utiles. Une recherche remplace tout par ses résultats.
class ManualScreen extends ConsumerStatefulWidget {
  const ManualScreen({super.key});

  @override
  ConsumerState<ManualScreen> createState() => _ManualScreenState();
}

class _ManualScreenState extends ConsumerState<ManualScreen> {
  final _search = TextEditingController();
  Timer? _searchSettled;

  @override
  void initState() {
    super.initState();
    ref.read(manualAnalyticsProvider).opened();
  }

  @override
  void dispose() {
    _searchSettled?.cancel();
    _search.dispose();
    super.dispose();
  }

  List<ManualEntry> get _results =>
      searchManualEntries(ref.read(manualEntriesProvider), _search.text);

  void _onSearchChanged(String _) {
    setState(() {});
    _searchSettled?.cancel();
    _searchSettled = Timer(ViroManual.searchSettle, () {
      if (_results.isEmpty) ref.read(manualAnalyticsProvider).searchEmpty();
    });
  }

  void _clearSearch() {
    _searchSettled?.cancel();
    setState(_search.clear);
  }

  void _openEntry(ManualEntry entry) =>
      unawaited(context.push(AppRoutes.manualEntryPath(entry.id)));

  @override
  Widget build(BuildContext context) {
    final entries = ref.watch(manualEntriesProvider);
    final searching = _search.text.trim().isNotEmpty;
    return ViroScaffold(
      fallbackRoute: AppRoutes.home,
      appBar: ViroAppBar(
        fallbackRoute: AppRoutes.home,
        title: Text(AppCopy.manual.title),
      ),
      body: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              ViroSpacing.screenHorizontal,
              ViroSpacing.screenVertical,
              ViroSpacing.screenHorizontal,
              ViroSpacing.md,
            ),
            sliver: SliverToBoxAdapter(
              child: Column(
                children: [
                  if (!searching) ...[_releases(), _featured()],
                  TextField(
                    key: const ValueKey('manual-search'),
                    controller: _search,
                    onChanged: _onSearchChanged,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: AppCopy.manual.searchHint,
                      prefixIcon: ViroIcon(ViroIcons.search),
                      suffixIcon: _search.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: AppCopy.manual.searchClear,
                              icon: ViroIcon(ViroIcons.close),
                              onPressed: _clearSearch,
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: ViroSpacing.screenHorizontal,
            ),
            sliver: searching ? _resultsSliver() : _browseSliver(entries),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: MediaQuery.paddingOf(context).bottom + ViroSpacing.lg,
            ),
          ),
        ],
      ),
    );
  }

  Widget _releases() {
    final releases = ref.watch(appReleasesProvider).value ?? const [];
    if (releases.isEmpty) return const SizedBox.shrink();
    return ManualReleaseCarousel(
      releases: releases,
      hasUnseen: ref.watch(hasUnseenReleaseProvider),
      onTap: (release) => unawaited(
        context.push(AppRoutes.manualReleasesPath(release.version)),
      ),
    );
  }

  Widget _featured() {
    final entry = ref.watch(manualFeaturedProvider);
    if (entry == null) return const SizedBox.shrink();
    return ManualFeaturedCard(entry: entry, onTap: () => _openEntry(entry));
  }

  Widget _resultsSliver() {
    final results = _results;
    if (results.isEmpty) {
      return SliverToBoxAdapter(
        child: ViroEmptyState(
          icon: ViroIcons.search,
          message: AppCopy.manual.searchEmpty,
          hint: AppCopy.manual.searchEmptyHint,
        ),
      );
    }
    return SliverList.builder(
      itemCount: results.length,
      itemBuilder: (_, index) => ManualEntryListTile(
        entry: results[index],
        onTap: () => _openEntry(results[index]),
      ),
    );
  }

  Widget _browseSliver(List<ManualEntry> entries) {
    final useful = ref.watch(manualUsefulProvider);
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ManualCategoryGrid(
            entries: entries,
            onTap: (category) => unawaited(
              context.push(AppRoutes.manualCategoryPath(category.id)),
            ),
          ),
          if (useful.isNotEmpty) ...[
            const SizedBox(height: ViroSpacing.md),
            Text(
              AppCopy.manual.usefulTitle,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: context.viroPalette.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: ViroSpacing.sm),
            ManualUsefulCarousel(entries: useful, onTap: _openEntry),
          ],
        ],
      ),
    );
  }
}
