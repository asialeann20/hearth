import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/user_account.dart';
import '../state/cookbook_store.dart';
import '../theme/hearth_theme.dart';
import '../widgets/shared_widgets.dart';

/// Dedicated Customize & Settings screen separated from the Family tab.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.store,
    required this.currentUser,
    required this.onSignOut,
    this.onDeleteAccount,
  });

  final CookbookStore store;
  final UserAccount currentUser;
  final Future<void> Function() onSignOut;
  final Future<String?> Function()? onDeleteAccount;

  void _showRenameKitchenDialog(BuildContext context) {
    final ctrl = TextEditingController(text: store.familyName);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Kitchen Name'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Family or Kitchen Name',
            hintText: 'e.g., The Garcia Kitchen',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              await store.setFamilyName(ctrl.text);
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final cs = Theme.of(context).colorScheme;
        final cfg = store.themeConfig;
        final palette = cfg.palette;
        final paper = cfg.paper;
        final font = cfg.font;
        final corners = cfg.corners;
        final isCustomized = cfg.paletteId != 'terracotta' ||
            cfg.paperId != 'linen' ||
            cfg.fontId != 'heirloom' ||
            cfg.cornerId != 'rounded' ||
            cfg.layoutMode != 'cards';

        return Scaffold(
          appBar: AppBar(
            title: const Text('Settings & Style'),
            actions: [
              if (isCustomized)
                TextButton.icon(
                  onPressed: () async {
                    await store.resetCustomization();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Reset to Classic Kin style.')),
                      );
                    }
                  },
                  icon: const Icon(Icons.restart_alt_rounded, size: 18),
                  label: const Text('Reset'),
                ),
            ],
          ),
          body: SafeArea(
            child: ContentFrame(
              maxWidth: 820,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 48),
                children: [
                  Text(
                    'MAKE IT YOURS',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: cs.primary,
                          letterSpacing: 1.6,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Kitchen Studio',
                    style: Theme.of(context).textTheme.displayMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Pick your colors, paper mood, lettering, and cookbook layout. Changes save automatically to your account.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 18),

                  // LIVE PREVIEW CARD
                  _LiveStylePreview(
                    palette: palette,
                    paper: paper,
                    font: font,
                    corners: corners,
                    layoutMode: cfg.layoutMode,
                  ),
                  const SizedBox(height: 26),

                  // 1. COLOR PALETTE
                  const SectionHeader(
                    title: 'Color Palette',
                    subtitle: 'Eight curated themes for buttons, tags, and accents',
                  ),
                  const SizedBox(height: 12),
                  _SurfaceCard(
                    corners: corners,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final cols = constraints.maxWidth >= 560 ? 4 : 2;
                        final spacing = 10.0;
                        final tileW = (constraints.maxWidth - spacing * (cols - 1)) / cols;
                        return Wrap(
                          spacing: spacing,
                          runSpacing: spacing,
                          children: KinPalettes.all.map((p) {
                            final selected = cfg.paletteId == p.id;
                            return SizedBox(
                              width: tileW,
                              child: Material(
                                color: selected
                                    ? (paper.isDark
                                        ? p.primary.withValues(alpha: 0.25)
                                        : p.primaryTint)
                                    : paper.surfaceAlt.withValues(alpha: 0.55),
                                borderRadius: BorderRadius.circular(corners.inputRadius + 2),
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: () => store.setThemePalette(p.id),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(corners.inputRadius + 2),
                                      border: Border.all(
                                        color: selected ? p.primary : paper.border,
                                        width: selected ? 2 : 1,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            _SwatchDot(color: p.primary, size: 18),
                                            const SizedBox(width: 4),
                                            _SwatchDot(color: p.secondary, size: 14),
                                            const SizedBox(width: 4),
                                            _SwatchDot(color: p.accent, size: 12),
                                            const Spacer(),
                                            if (selected)
                                              Icon(
                                                Icons.check_circle_rounded,
                                                size: 17,
                                                color: p.primary,
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          p.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                                            color: paper.textPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 22),

                  // 2. PAPER & MOOD (incl. Midnight Dark Mode)
                  const SectionHeader(
                    title: 'Paper & Mood',
                    subtitle: 'Switch between warm recipe-card paper and Midnight dark mode',
                  ),
                  const SizedBox(height: 12),
                  _SurfaceCard(
                    corners: corners,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final cols = constraints.maxWidth >= 560 ? 3 : 2;
                        final spacing = 10.0;
                        final tileW = (constraints.maxWidth - spacing * (cols - 1)) / cols;
                        return Wrap(
                          spacing: spacing,
                          runSpacing: spacing,
                          children: KinPapers.all.map((p) {
                            final selected = cfg.paperId == p.id;
                            return SizedBox(
                              width: tileW,
                              child: Material(
                                color: p.background,
                                borderRadius: BorderRadius.circular(corners.inputRadius + 2),
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: () => store.setPaperStyle(p.id),
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(corners.inputRadius + 2),
                                      border: Border.all(
                                        color: selected ? palette.primary : p.border,
                                        width: selected ? 2.2 : 1.2,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 30,
                                          height: 30,
                                          decoration: BoxDecoration(
                                            color: p.card,
                                            borderRadius: BorderRadius.circular(8),
                                            border: Border.all(color: p.border),
                                          ),
                                          child: Icon(
                                            p.isDark
                                                ? Icons.dark_mode_rounded
                                                : Icons.wb_sunny_outlined,
                                            size: 16,
                                            color: p.isDark ? palette.accent : p.textSecondary,
                                          ),
                                        ),
                                        const SizedBox(width: 9),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                p.name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: p.textPrimary,
                                                ),
                                              ),
                                              Text(
                                                p.isDark ? 'Dark mode' : 'Light paper',
                                                style: TextStyle(
                                                  fontSize: 10.5,
                                                  color: p.textMuted,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (selected)
                                          Icon(
                                            Icons.check_circle_rounded,
                                            size: 17,
                                            color: palette.primary,
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 22),

                  // 3. FONT STYLE
                  const SectionHeader(
                    title: 'Font Style',
                    subtitle: 'Give your titles a classic, clean, storybook, or handwritten feel',
                  ),
                  const SizedBox(height: 12),
                  _SurfaceCard(
                    corners: corners,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final cols = constraints.maxWidth >= 560 ? 2 : 1;
                        final spacing = 10.0;
                        final tileW = cols == 1
                            ? constraints.maxWidth
                            : (constraints.maxWidth - spacing) / 2;
                        return Wrap(
                          spacing: spacing,
                          runSpacing: spacing,
                          children: KinFonts.all.map((f) {
                            final selected = cfg.fontId == f.id;
                            return SizedBox(
                              width: tileW,
                              child: Material(
                                color: selected
                                    ? cs.primaryContainer
                                    : paper.surfaceAlt.withValues(alpha: 0.5),
                                borderRadius: BorderRadius.circular(corners.inputRadius + 2),
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: () => store.setFontStyle(f.id),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(corners.inputRadius + 2),
                                      border: Border.all(
                                        color: selected ? palette.primary : paper.border,
                                        width: selected ? 2 : 1,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                f.name,
                                                style: HearthTheme.displayFont(
                                                  f.id,
                                                  fontSize: 20,
                                                  color: selected
                                                      ? cs.onPrimaryContainer
                                                      : paper.textPrimary,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                f.tagline,
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  color: selected
                                                      ? cs.onPrimaryContainer.withValues(alpha: 0.85)
                                                      : paper.textMuted,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (selected)
                                          Icon(
                                            Icons.check_circle_rounded,
                                            color: palette.primary,
                                            size: 20,
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 22),

                  // 4. CARD CORNERS & COOKBOOK LAYOUT
                  const SectionHeader(
                    title: 'Cards & Layout',
                    subtitle: 'Shape how recipe cards look on your Cookbook shelf',
                  ),
                  const SizedBox(height: 12),
                  _SurfaceCard(
                    corners: corners,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CORNER SHAPE',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                letterSpacing: 1.3,
                              ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: KinCorners.all.map((c) {
                            final selected = cfg.cornerId == c.id;
                            return Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(
                                  right: c.id == KinCorners.all.last.id ? 0 : 8,
                                ),
                                child: Material(
                                  color: selected
                                      ? cs.primaryContainer
                                      : paper.surfaceAlt.withValues(alpha: 0.55),
                                  borderRadius: BorderRadius.circular(c.inputRadius),
                                  clipBehavior: Clip.antiAlias,
                                  child: InkWell(
                                    onTap: () => store.setCornerStyle(c.id),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(c.inputRadius),
                                        border: Border.all(
                                          color: selected ? palette.primary : paper.border,
                                          width: selected ? 2 : 1,
                                        ),
                                      ),
                                      child: Column(
                                        children: [
                                          Container(
                                            width: 30,
                                            height: 20,
                                            decoration: BoxDecoration(
                                              borderRadius: BorderRadius.circular(
                                                (c.cardRadius * 0.45).clamp(3, 10),
                                              ),
                                              border: Border.all(
                                                color: selected
                                                    ? palette.primary
                                                    : paper.textSecondary,
                                                width: 1.8,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            c.name,
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight:
                                                  selected ? FontWeight.w700 : FontWeight.w600,
                                              color: selected
                                                  ? cs.onPrimaryContainer
                                                  : paper.textPrimary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'COOKBOOK LAYOUT',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                letterSpacing: 1.3,
                              ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            _LayoutOptionTile(
                              label: 'Editorial',
                              icon: Icons.view_agenda_outlined,
                              selected: cfg.layoutMode == 'cards',
                              corners: corners,
                              paper: paper,
                              palette: palette,
                              onTap: () => store.setCookbookLayout('cards'),
                            ),
                            const SizedBox(width: 8),
                            _LayoutOptionTile(
                              label: 'Compact Grid',
                              icon: Icons.grid_view_rounded,
                              selected: cfg.layoutMode == 'grid',
                              corners: corners,
                              paper: paper,
                              palette: palette,
                              onTap: () => store.setCookbookLayout('grid'),
                            ),
                            const SizedBox(width: 8),
                            _LayoutOptionTile(
                              label: 'Clean List',
                              icon: Icons.view_list_rounded,
                              selected: cfg.layoutMode == 'list',
                              corners: corners,
                              paper: paper,
                              palette: palette,
                              onTap: () => store.setCookbookLayout('list'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const EditorialDivider(verticalPadding: 26),

                  // 5. ACCOUNT & PROFILE
                  const SectionHeader(
                    title: 'Account & Kitchen',
                    subtitle: 'Manage your sign-in profile and kitchen name',
                  ),
                  const SizedBox(height: 12),
                  _SurfaceCard(
                    corners: corners,
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              ContributorAvatar(name: currentUser.displayName, radius: 24),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            currentUser.displayName,
                                            overflow: TextOverflow.ellipsis,
                                            style: Theme.of(context).textTheme.titleMedium,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        TagPill(
                                          label: currentUser.provider.label,
                                          compact: true,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      currentUser.email,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: Icon(Icons.edit_outlined, color: cs.primary),
                          title: const Text('Kitchen Name'),
                          subtitle: Text(store.familyName),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => _showRenameKitchenDialog(context),
                        ),
                        const Divider(height: 1, indent: 56),
                        ListTile(
                          leading: Icon(Icons.logout_rounded, color: cs.onSurfaceVariant),
                          title: const Text('Sign Out'),
                          subtitle: const Text('Return to the Kin sign-in screen'),
                          onTap: () async {
                            Navigator.of(context).pop();
                            await onSignOut();
                          },
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 22),

                  // 6. PRIVACY & DATA (App Store Guideline 5.1.1(v))
                  const SectionHeader(
                    title: 'Privacy & Data',
                    subtitle: 'Your cookbooks stay private unless you share an invite code',
                  ),
                  const SizedBox(height: 12),
                  _SurfaceCard(
                    corners: corners,
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        ListTile(
                          leading: CircleAvatar(
                            backgroundColor: cs.secondaryContainer,
                            child: Icon(Icons.upload_file_rounded, color: cs.secondary),
                          ),
                          title: const Text('Export All Cookbooks (JSON)'),
                          subtitle: const Text('Copy a full backup of your recipes to clipboard'),
                          trailing: const Icon(Icons.copy_rounded, size: 18),
                          onTap: () async {
                            final json = store.exportCookbookJson();
                            await Clipboard.setData(ClipboardData(text: json));
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Exported ${store.allRecipes.length} recipes as JSON!',
                                  ),
                                ),
                              );
                            }
                          },
                        ),
                        const Divider(height: 1, indent: 68),
                        ListTile(
                          leading: CircleAvatar(
                            backgroundColor: cs.primaryContainer,
                            child: Icon(Icons.verified_user_outlined, color: cs.primary),
                          ),
                          title: const Text('Privacy Policy'),
                          subtitle: const Text('asialeann20.github.io/hearth/privacy.html'),
                          trailing: const Icon(Icons.copy_rounded, size: 18),
                          onTap: () async {
                            await Clipboard.setData(
                              const ClipboardData(
                                text: 'https://asialeann20.github.io/hearth/privacy.html',
                              ),
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Privacy Policy link copied!')),
                              );
                            }
                          },
                        ),
                        if (onDeleteAccount != null) ...[
                          const Divider(height: 1, indent: 68),
                          ListTile(
                            leading: CircleAvatar(
                              backgroundColor: paper.isDark
                                  ? HearthColors.errorRed.withValues(alpha: 0.25)
                                  : const Color(0xFFF9E5E2),
                              child: const Icon(
                                Icons.delete_forever_outlined,
                                color: HearthColors.errorRed,
                              ),
                            ),
                            title: const Text(
                              'Delete Account',
                              style: TextStyle(
                                color: HearthColors.errorRed,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: const Text('Permanently remove your Kin login'),
                            onTap: () async {
                              final confirm = await showDialog<bool>(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: const Text('Delete Your Account?'),
                                  content: const Text(
                                    'This permanently deletes your Kin sign-in account. Any recipes you want to keep should be exported as JSON first.',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(ctx, false),
                                      child: const Text('Cancel'),
                                    ),
                                    FilledButton(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: HearthColors.errorRed,
                                      ),
                                      onPressed: () => Navigator.pop(ctx, true),
                                      child: const Text('Delete Account'),
                                    ),
                                  ],
                                ),
                              );
                              if (confirm == true && context.mounted) {
                                final err = await onDeleteAccount!();
                                if (err != null && context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(err)),
                                  );
                                } else if (context.mounted) {
                                  Navigator.of(context).pop();
                                }
                              }
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LiveStylePreview extends StatelessWidget {
  const _LiveStylePreview({
    required this.palette,
    required this.paper,
    required this.font,
    required this.corners,
    required this.layoutMode,
  });

  final KinColorPalette palette;
  final KinPaperStyle paper;
  final KinFontStyle font;
  final KinCornerStyle corners;
  final String layoutMode;

  @override
  Widget build(BuildContext context) {
    final layoutLabel = layoutMode == 'grid'
        ? 'Compact Grid'
        : layoutMode == 'list'
            ? 'Clean List'
            : 'Editorial';
    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: paper.card,
        borderRadius: BorderRadius.circular(corners.cardRadius),
        border: Border.all(color: palette.primary.withValues(alpha: 0.45), width: 1.4),
        boxShadow: HearthTheme.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: palette.primary,
                  borderRadius: BorderRadius.circular(HearthRadii.pill),
                ),
                child: const Text(
                  'LIVE PREVIEW',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                    color: Colors.white,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '${palette.name} • $layoutLabel',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: paper.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(corners.inputRadius),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [palette.primary, palette.secondary],
                  ),
                ),
                child: const Icon(
                  Icons.restaurant_menu_rounded,
                  color: Colors.white,
                  size: 30,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sunday Lemon Pasta',
                      style: HearthTheme.displayFont(
                        font.id,
                        fontSize: 21,
                        color: paper.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'From Grandma • 25 min',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: palette.primary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: paper.isDark
                                ? palette.secondary.withValues(alpha: 0.3)
                                : palette.secondaryTint,
                            borderRadius: BorderRadius.circular(HearthRadii.pill),
                          ),
                          child: Text(
                            'Dinner',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: paper.isDark ? Colors.white : palette.secondaryDark,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: paper.isDark
                                ? palette.accent.withValues(alpha: 0.28)
                                : palette.accentTint,
                            borderRadius: BorderRadius.circular(HearthRadii.pill),
                          ),
                          child: Text(
                            paper.name,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: paper.isDark ? const Color(0xFFFFF0D2) : paper.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SurfaceCard extends StatelessWidget {
  const _SurfaceCard({
    required this.corners,
    required this.child,
    this.padding = const EdgeInsets.all(14),
  });

  final KinCornerStyle corners;
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surfaceContainerLowest,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(corners.cardRadius),
        side: BorderSide(color: cs.outline),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

class _SwatchDot extends StatelessWidget {
  const _SwatchDot({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: 1),
      ),
    );
  }
}

class _LayoutOptionTile extends StatelessWidget {
  const _LayoutOptionTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.corners,
    required this.paper,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final KinCornerStyle corners;
  final KinPaperStyle paper;
  final KinColorPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Expanded(
      child: Material(
        color: selected ? cs.primaryContainer : paper.surfaceAlt.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(corners.inputRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(corners.inputRadius),
              border: Border.all(
                color: selected ? palette.primary : paper.border,
                width: selected ? 2 : 1,
              ),
            ),
            child: Column(
              children: [
                Icon(
                  icon,
                  size: 22,
                  color: selected ? palette.primary : paper.textSecondary,
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: selected ? cs.onPrimaryContainer : paper.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
