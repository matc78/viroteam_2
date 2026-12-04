import 'package:flutter/material.dart';
import 'package:viro_team_v2/config/viro_glyphs.dart';
import 'package:viro_team_v2/config/viro_selection.dart';
import 'package:viro_team_v2/config/viro_theme.dart';
import 'package:viro_team_v2/widgets/lists/member_permission_list_tile.dart';
import 'package:viro_team_v2/widgets/common/viro_selectable_row.dart';
import 'package:viro_team_v2/widgets/common/viro_card.dart';
import 'package:viro_team_v2/widgets/common/viro_floating_icon_button.dart';
import 'package:viro_team_v2/widgets/common/viro_count_badge.dart';
import 'package:viro_team_v2/widgets/common/viro_filter_chip.dart';
import 'package:viro_team_v2/widgets/common/viro_rank_badge.dart';
import 'package:viro_team_v2/widgets/common/viro_role_badge.dart';
import 'package:viro_team_v2/widgets/common/viro_status_badge.dart';
import 'package:viro_team_v2/widgets/common/viro_team_category_dot.dart';
import 'package:viro_team_v2/widgets/common/viro_scaffold.dart';

/// Aperçu local du design system (écran dev, à retirer en prod).
class DesignSystemPreviewScreen extends StatelessWidget {
  const DesignSystemPreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.viroPalette;

    return ViroScaffold(
      appBar: const ViroAppBar(title: Text('ViroTeam v2')),
      body: ListView(
        padding: const EdgeInsets.symmetric(
          horizontal: ViroSpacing.screenHorizontal,
          vertical: ViroSpacing.lg,
        ),
        children: [
          Text('Design system', style: textTheme.headlineLarge),
          const SizedBox(height: ViroSpacing.sm),
          Text(
            'Bleu profond, surfaces flottantes.',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: ViroSpacing.lg),
          Text('ICÔNES PHOSPHOR', style: ViroTypography.sectionHeader(palette)),
          const SizedBox(height: ViroSpacing.sm),
          Text(
            'Via ViroIcons — pas de Material Icons.',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: ViroSpacing.sm),
          const _IconsCatalog(),
          const SizedBox(height: ViroSpacing.lg),
          Text('ICÔNES SUR MESURE', style: ViroTypography.sectionHeader(palette)),
          const SizedBox(height: ViroSpacing.sm),
          Text(
            'Via ViroGlyphIcon — au repos puis sélectionnée.',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: ViroSpacing.sm),
          const _GlyphsCatalog(),
          const SizedBox(height: ViroSpacing.lg),
          Text('SÉLECTION', style: ViroTypography.sectionHeader(palette)),
          const SizedBox(height: ViroSpacing.sm),
          const _SelectionDemo(),
          const SizedBox(height: ViroSpacing.lg),
          Text('BOUTONS FLOTTANTS', style: ViroTypography.sectionHeader(palette)),
          const SizedBox(height: ViroSpacing.sm),
          Row(
            children: [
              ViroFloatingIconButton(
                icon: ViroIcons.menu,
                tooltip: 'Menu',
                onPressed: () => _showSampleMenu(context),
              ),
              const SizedBox(width: ViroSpacing.sm),
              ViroFloatingIconButton(
                icon: ViroIcons.settings,
                tooltip: 'Réglages',
                onPressed: () {},
              ),
              const Spacer(),
              ViroFloatingActionButton(
                icon: ViroIcons.add,
                label: 'Créer',
                onPressed: () {},
              ),
            ],
          ),
          const SizedBox(height: ViroSpacing.lg),
          Text('BOUTONS', style: ViroTypography.sectionHeader(palette)),
          const SizedBox(height: ViroSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {},
              child: const Text('Action principale'),
            ),
          ),
          const SizedBox(height: ViroSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () {},
              child: const Text('Action secondaire'),
            ),
          ),
          const SizedBox(height: ViroSpacing.sm),
          TextButton(onPressed: () {}, child: const Text('Action tertiaire')),
          const SizedBox(height: ViroSpacing.lg),
          Text('CARTES', style: ViroTypography.sectionHeader(palette)),
          const SizedBox(height: ViroSpacing.sm),
          const _SampleEventCard(),
          const SizedBox(height: ViroSpacing.sm),
          Row(
            children: const [
              Expanded(
                child: ViroStatsCard(
                  label: 'Matchs',
                  value: '12',
                  subtitle: '10 titulaire',
                ),
              ),
              SizedBox(width: ViroSpacing.sm),
              Expanded(
                child: ViroStatsCard(label: 'Buts', value: '3'),
              ),
            ],
          ),
          const SizedBox(height: ViroSpacing.lg),
          Text('BADGES RÔLES', style: ViroTypography.sectionHeader(palette)),
          const SizedBox(height: ViroSpacing.sm),
          Wrap(
            spacing: ViroSpacing.sm,
            runSpacing: ViroSpacing.sm,
            children: const [
              ViroRoleBadge(role: ViroRole.player),
              ViroRoleBadge(role: ViroRole.coach),
              ViroRoleBadge(role: ViroRole.parent),
              ViroRoleBadge(role: ViroRole.admin),
              ViroRoleBadge(role: ViroRole.member),
              ViroRoleBadge(role: ViroRole.sparring),
            ],
          ),
          const SizedBox(height: ViroSpacing.md),
          Text('Taille compacte', style: textTheme.bodySmall),
          const SizedBox(height: ViroSpacing.sm),
          Wrap(
            spacing: ViroSpacing.sm,
            runSpacing: ViroSpacing.sm,
            children: const [
              ViroRoleBadge(role: ViroRole.player, compact: true),
              ViroRoleBadge(role: ViroRole.coach, compact: true),
              ViroRoleBadge(role: ViroRole.parent, compact: true),
              ViroRoleBadge(role: ViroRole.admin, compact: true),
              ViroRoleBadge(role: ViroRole.member, compact: true),
              ViroRoleBadge(role: ViroRole.sparring, compact: true),
            ],
          ),
          const SizedBox(height: ViroSpacing.md),
          Text('Icône seule / satellite', style: textTheme.bodySmall),
          const SizedBox(height: ViroSpacing.sm),
          const Wrap(
            spacing: ViroSpacing.sm,
            runSpacing: ViroSpacing.sm,
            children: [
              ViroRoleBadge(role: ViroRole.admin, iconOnly: true),
              ViroRoleBadge(role: ViroRole.coach, compact: true, iconOnly: true),
              ViroRoleSatelliteBadge(role: ViroRole.parent),
            ],
          ),
          const SizedBox(height: ViroSpacing.lg),
          Text('BADGES STATUTS', style: ViroTypography.sectionHeader(palette)),
          const SizedBox(height: ViroSpacing.sm),
          const Wrap(
            spacing: ViroSpacing.sm,
            runSpacing: ViroSpacing.sm,
            children: [
              ViroStatusBadge(label: 'Exonéré'),
              ViroStatusBadge(label: 'Partiel', tone: ViroStatusTone.info),
              ViroStatusBadge(label: 'Payé', tone: ViroStatusTone.success),
              ViroStatusBadge(label: 'À payer', tone: ViroStatusTone.warning),
              ViroStatusBadge(label: 'En retard', tone: ViroStatusTone.danger),
              ViroStatusBadge(
                label: 'Nouveau',
                tone: ViroStatusTone.info,
                dot: true,
              ),
              ViroStatusBadge(
                label: 'Peu répondant',
                tone: ViroStatusTone.warning,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: ViroSpacing.lg),
          Text('COMPTEURS', style: ViroTypography.sectionHeader(palette)),
          const SizedBox(height: ViroSpacing.sm),
          const Wrap(
            spacing: ViroSpacing.sm,
            runSpacing: ViroSpacing.sm,
            children: [
              ViroCountBadge(count: 3),
              ViroCountBadge(count: 42),
              ViroCountBadge(count: 120),
              ViroCountBadge(count: 2, tone: ViroCountTone.danger),
            ],
          ),
          const SizedBox(height: ViroSpacing.lg),
          Text('RANGS', style: ViroTypography.sectionHeader(palette)),
          const SizedBox(height: ViroSpacing.sm),
          Wrap(
            spacing: ViroSpacing.sm,
            runSpacing: ViroSpacing.sm,
            children: [
              for (final rank in const [1, 2, 3, 4, 12])
                ViroRankBadge(
                  rank: rank,
                  clubColor: palette.accent,
                  size: 28,
                  shine: false,
                ),
            ],
          ),
          const SizedBox(height: ViroSpacing.lg),
          Text(
            'CATÉGORIES ET FILTRES',
            style: ViroTypography.sectionHeader(palette),
          ),
          const SizedBox(height: ViroSpacing.sm),
          Wrap(
            spacing: ViroSpacing.sm,
            runSpacing: ViroSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const ViroTeamCategoryDot(color: ViroColors.sportGreen),
              ViroFilterChip(
                label: 'Tous',
                selected: true,
                onSelected: (_) {},
              ),
              ViroFilterChip(
                label: 'Joueurs',
                selected: false,
                onSelected: (_) {},
              ),
            ],
          ),
          const SizedBox(height: ViroSpacing.xl),
        ],
      ),
    );
  }
}

class _IconsCatalog extends StatelessWidget {
  const _IconsCatalog();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.viroPalette;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final group in ViroIcons.catalog) ...[
          Padding(
            padding: const EdgeInsets.only(
              top: ViroSpacing.sm,
              bottom: ViroSpacing.sm,
            ),
            child: Text(
              group.title.toUpperCase(),
              style: textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: palette.textSecondary,
                letterSpacing: 0.5,
              ),
            ),
          ),
          ViroCard(
            elevated: false,
            margin: EdgeInsets.zero,
            padding: const EdgeInsets.all(ViroSpacing.md),
            child: LayoutBuilder(
              builder: (context, constraints) {
                const columns = 4;
                const spacing = ViroSpacing.sm;
                final tileWidth =
                    (constraints.maxWidth - spacing * (columns - 1)) / columns;

                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: [
                    for (final (name, icon) in group.icons)
                      SizedBox(
                        width: tileWidth,
                        child: _IconTile(name: name, icon: icon),
                      ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: ViroSpacing.sm),
        ],
      ],
    );
  }
}

class _GlyphsCatalog extends StatelessWidget {
  const _GlyphsCatalog();

  @override
  Widget build(BuildContext context) {
    final palette = context.viroPalette;
    final accent = Theme.of(context).colorScheme.primary;

    Widget glyphTile(ViroGlyph glyph, {required bool selected}) => Container(
      width: ViroSelection.glyphTileSize,
      height: ViroSelection.glyphTileSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected ? accent : palette.surfaceSubtle,
        borderRadius: BorderRadius.circular(ViroSelection.glyphTileRadius),
      ),
      child: ViroGlyphIcon(
        glyph,
        size: ViroSelection.glyphSize,
        color: selected ? palette.onAccent : palette.textSecondary,
      ),
    );

    return ViroCard(
      elevated: false,
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(ViroSpacing.md),
      child: Wrap(
        spacing: ViroSpacing.md,
        runSpacing: ViroSpacing.md,
        children: [
          for (final glyph in ViroGlyph.values)
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    glyphTile(glyph, selected: false),
                    const SizedBox(width: ViroSpacing.xs),
                    glyphTile(glyph, selected: true),
                  ],
                ),
                const SizedBox(height: ViroSpacing.xs),
                Text(
                  glyph.fileName,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 10,
                    color: palette.textSecondary,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _SelectionDemo extends StatefulWidget {
  const _SelectionDemo();

  @override
  State<_SelectionDemo> createState() => _SelectionDemoState();
}

class _SelectionDemoState extends State<_SelectionDemo> {
  final Set<int> _selectedRows = {0, 1};
  bool? _cardValue;

  static const _names = ['Inès Morel', 'Tom Garnier', 'Jade Lefèvre'];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var index = 0; index < _names.length; index++)
          ViroSelectableRow(
            selected: _selectedRows.contains(index),
            title: _names[index],
            onChanged: (selected) => setState(() {
              selected ? _selectedRows.add(index) : _selectedRows.remove(index);
            }),
          ),
        const SizedBox(height: ViroSpacing.sm),
        MemberPermissionListTile(
          title: 'Responsable sportif',
          subtitle: 'Carte partielle : un tap la complète.',
          glyph: ViroGlyph.sifflet,
          value: _cardValue,
          onChanged: (value) => setState(() => _cardValue = value),
        ),
      ],
    );
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile({required this.name, required this.icon});

  final String name;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.viroPalette;

    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: ViroSpacing.sm,
        horizontal: 4,
      ),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(ViroSpacing.buttonRadius),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ViroIcon(icon, size: 26, color: palette.brandText),
          const SizedBox(height: 6),
          Text(
            name,
            style: textTheme.bodySmall?.copyWith(
              fontSize: 10,
              color: palette.textSecondary,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

void _showSampleMenu(BuildContext context) {
  final renderBox = context.findRenderObject() as RenderBox?;
  final offset = renderBox?.localToGlobal(Offset.zero) ?? Offset.zero;
  showMenu<int>(
    context: context,
    position: RelativeRect.fromLTRB(
      offset.dx,
      offset.dy + ViroSpacing.topBarHeight,
      offset.dx + 200,
      0,
    ),
    items: const [
      PopupMenuItem(value: 1, child: Text('Mon profil')),
      PopupMenuItem(value: 2, child: Text('Changer de club')),
      PopupMenuItem(value: 3, child: Text('Déconnexion')),
    ],
  );
}

class _SampleEventCard extends StatelessWidget {
  const _SampleEventCard();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.viroPalette;

    return ViroCard(
      accentColor: palette.accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: palette.accentSofter,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'SAM. 15 MARS',
                  style: textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: palette.brandText,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '15:00',
                style: textTheme.titleMedium?.copyWith(
                  color: palette.brandText,
                ),
              ),
            ],
          ),
          const SizedBox(height: ViroSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ViroIcon(ViroIcons.ball, size: 20, color: palette.accent),
              const SizedBox(width: ViroSpacing.sm),
              Expanded(
                child: Text('Match — U15 Séniors', style: textTheme.titleMedium),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              ViroIcon(ViroIcons.place, size: 16, color: palette.textMuted),
              const SizedBox(width: 4),
              Expanded(
                child: Text('Stade Municipal', style: textTheme.bodyMedium),
              ),
            ],
          ),
          const SizedBox(height: ViroSpacing.md),
          Divider(height: 1, color: palette.surfaceMuted),
          const SizedBox(height: ViroSpacing.md),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () {},
                  child: const Text('Oui'),
                ),
              ),
              const SizedBox(width: ViroSpacing.sm),
              Expanded(
                child: OutlinedButton(
                  onPressed: () {},
                  child: const Text('Peut-être'),
                ),
              ),
              const SizedBox(width: ViroSpacing.sm),
              Expanded(
                child: OutlinedButton(
                  onPressed: () {},
                  child: const Text('Non'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
