import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/recipe.dart';
import '../state/cookbook_store.dart';
import '../theme/hearth_theme.dart';
import '../widgets/cookbook_sheets.dart';
import '../widgets/shared_widgets.dart';
import 'cook_mode_screen.dart';
import 'recipe_card_studio_screen.dart';
import 'recipe_editor_screen.dart';

class RecipeDetailScreen extends StatefulWidget {
  const RecipeDetailScreen({
    super.key,
    required this.store,
    required this.recipeId,
  });

  final CookbookStore store;
  final String recipeId;

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  late int _servings;
  final Set<String> _checkedIngredients = {};
  bool _initialized = false;

  void _ensureInit(Recipe recipe) {
    if (!_initialized) {
      _servings = recipe.baseServings;
      _initialized = true;
    }
  }

  Future<void> _openCookMode(Recipe recipe) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CookModeScreen(recipe: recipe, servings: _servings),
      ),
    );
  }

  Future<void> _openCardStudio(Recipe recipe) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RecipeCardStudioScreen(
          recipe: recipe,
          initialServings: _servings,
        ),
      ),
    );
  }

  Future<void> _editRecipe(Recipe recipe) async {
    final updated = await Navigator.push<Recipe>(
      context,
      MaterialPageRoute(
        builder: (_) => RecipeEditorScreen(
          existing: recipe,
          cookbooks: widget.store.cookbooks,
          useCloud: widget.store.useCloud,
        ),
      ),
    );
    if (updated != null && mounted) {
      await widget.store.saveRecipe(updated);
      setState(() => _servings = updated.baseServings);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Recipe changes saved.')),
        );
      }
    }
  }

  Future<void> _confirmDelete(Recipe recipe) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove from Cookbook?'),
        content: Text(
          'Are you sure you want to remove "${recipe.title}" from your family cookbook?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: HearthColors.errorRed),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await widget.store.deleteRecipe(recipe.id);
      if (mounted) Navigator.pop(context);
    }
  }

  void _showShareSheet(Recipe recipe) {
    showModalBottomSheet(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: HearthColors.divider,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text('Share Recipe', style: Theme.of(sheetContext).textTheme.headlineMedium),
                const SizedBox(height: 4),
                Text(
                  'Send "${recipe.title}" to family members—no account needed.',
                  style: Theme.of(sheetContext).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: HearthColors.terracottaTint,
                    child: Icon(Icons.link_rounded, color: HearthColors.terracotta),
                  ),
                  title: const Text('Copy Shareable Link'),
                  subtitle: const Text('Encodes the full recipe in a private offline link'),
                  onTap: () async {
                    final link = recipe.toShareLink();
                    await Clipboard.setData(ClipboardData(text: link));
                    if (sheetContext.mounted) Navigator.pop(sheetContext);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Shareable recipe link copied!')),
                      );
                    }
                  },
                ),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: HearthColors.goldTint,
                    child: Icon(Icons.style_outlined, color: HearthColors.antiqueGold),
                  ),
                  title: const Text('Heirloom Print Card (PDF / PNG)'),
                  subtitle: const Text('Customize paper tint, print, or save as image'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _openCardStudio(recipe);
                  },
                ),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: HearthColors.sageTint,
                    child: Icon(Icons.chat_bubble_outline_rounded, color: HearthColors.sage),
                  ),
                  title: const Text('Share Formatted Text'),
                  subtitle: const Text('Great for family group chats and email'),
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    final text = recipe.toShareText(servings: _servings);
                    try {
                      await SharePlus.instance.share(ShareParams(text: text));
                    } catch (_) {
                      await Clipboard.setData(ClipboardData(text: text));
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Recipe text copied to clipboard!')),
                        );
                      }
                    }
                  },
                ),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: HearthColors.parchment,
                    child: Icon(Icons.code_rounded, color: HearthColors.walnut),
                  ),
                  title: const Text('Copy Recipe JSON Backup'),
                  subtitle: const Text('Portable format for importing into another Kin app'),
                  onTap: () async {
                    final jsonStr = const JsonEncoder.withIndent('  ').convert(recipe.toJson());
                    await Clipboard.setData(ClipboardData(text: jsonStr));
                    if (sheetContext.mounted) Navigator.pop(sheetContext);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Recipe JSON copied to clipboard.')),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showAddToPlannerDialog(Recipe recipe) {
    int selectedDay = 6; // Sunday
    String selectedSlot = recipe.category == 'Desserts'
        ? 'Dessert'
        : recipe.category == 'Breakfast' || recipe.category == 'Baking'
            ? 'Breakfast'
            : 'Dinner';

    showModalBottomSheet(
      context: context,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Add to Meal Plan', style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: 14),
                    Text('Day', style: Theme.of(context).textTheme.labelMedium),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: List.generate(kWeekDays.length, (idx) {
                        return ChoiceChip(
                          label: Text(kWeekDays[idx]),
                          selected: selectedDay == idx,
                          onSelected: (_) => setModalState(() => selectedDay = idx),
                        );
                      }),
                    ),
                    const SizedBox(height: 14),
                    Text('Meal', style: Theme.of(context).textTheme.labelMedium),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: kMealSlots.map((slot) {
                        return ChoiceChip(
                          label: Text(slot),
                          selected: selectedSlot == slot,
                          onSelected: (_) => setModalState(() => selectedSlot = slot),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () async {
                          await widget.store.addMealPlanEntry(
                            dayIndex: selectedDay,
                            slot: selectedSlot,
                            recipeId: recipe.id,
                            servings: _servings,
                          );
                          if (sheetContext.mounted) Navigator.pop(sheetContext);
                          if (mounted) {
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Planned for ${kWeekDayFullNames[selectedDay]} $selectedSlot ($_servings servings).',
                                ),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.calendar_today_rounded, size: 17),
                        label: const Text('Save to Week Plan'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showAddVariationDialog(Recipe recipe) {
    final authorCtrl = TextEditingController();
    final labelCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Make It My Way'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: authorCtrl,
                decoration: const InputDecoration(
                  labelText: 'Your Name',
                  hintText: 'e.g., Aunt Mei',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: labelCtrl,
                decoration: const InputDecoration(
                  labelText: 'Twist Title',
                  hintText: 'e.g., Dairy-Free Swap',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: noteCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'How do you make it?',
                  hintText: 'Share your ingredient swap or secret touch...',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (noteCtrl.text.trim().isEmpty) return;
              await widget.store.addVariation(
                recipeId: recipe.id,
                author: authorCtrl.text,
                label: labelCtrl.text,
                note: noteCtrl.text,
              );
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: const Text('Add Variation'),
          ),
        ],
      ),
    );
  }

  void _showAddCommentDialog(Recipe recipe) {
    final authorCtrl = TextEditingController();
    final textCtrl = TextEditingController();
    int rating = 5;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          title: const Text('Leave a Family Note'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Your Rating', style: Theme.of(context).textTheme.labelMedium),
                const SizedBox(height: 6),
                Row(
                  children: List.generate(5, (idx) {
                    final star = idx + 1;
                    return IconButton(
                      onPressed: () => setModalState(() => rating = star),
                      icon: Icon(
                        star <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
                        color: HearthColors.antiqueGold,
                        size: 30,
                      ),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                    );
                  }),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: authorCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Your Name',
                    hintText: 'e.g., Cousin Sam',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: textCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Note or Memory',
                    hintText: 'How did it turn out tonight?',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (textCtrl.text.trim().isEmpty) return;
                await widget.store.addComment(
                  recipeId: recipe.id,
                  author: authorCtrl.text,
                  text: textCtrl.text,
                  rating: rating,
                );
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
              child: const Text('Post Note'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final recipe = widget.store.findById(widget.recipeId);
        if (recipe == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Recipe')),
            body: const Center(child: Text('This recipe is no longer in your cookbook.')),
          );
        }
        _ensureInit(recipe);
        final scale = _servings / recipe.baseServings;

        return Scaffold(
          backgroundColor: HearthColors.linen,
          body: CustomScrollView(
            slivers: [
              // Editorial Hero Photo AppBar
              SliverAppBar(
                expandedHeight: 310,
                pinned: true,
                backgroundColor: HearthColors.linen,
                surfaceTintColor: Colors.transparent,
                leading: _circleBarButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: 'Back',
                  onTap: () => Navigator.pop(context),
                ),
                actions: [
                  _circleBarButton(
                    icon: recipe.isFavorite
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: recipe.isFavorite ? HearthColors.terracotta : HearthColors.espresso,
                    tooltip: 'Favorite',
                    onTap: () => widget.store.toggleFavorite(recipe.id),
                  ),
                  _circleBarButton(
                    icon: Icons.ios_share_rounded,
                    tooltip: 'Share',
                    onTap: () => _showShareSheet(recipe),
                  ),
                  PopupMenuButton<String>(
                    icon: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: HearthColors.cardCream.withValues(alpha: 0.92),
                        shape: BoxShape.circle,
                        boxShadow: HearthTheme.softShadow,
                      ),
                      child: const Icon(
                        Icons.more_horiz_rounded,
                        color: HearthColors.espresso,
                        size: 20,
                      ),
                    ),
                    onSelected: (value) {
                      if (value == 'edit') _editRecipe(recipe);
                      if (value == 'card') _openCardStudio(recipe);
                      if (value == 'plan') _showAddToPlannerDialog(recipe);
                      if (value == 'move') {
                        showMoveOrCopyRecipeSheet(context, widget.store, recipe);
                      }
                      if (value == 'copy') {
                        showMoveOrCopyRecipeSheet(
                          context,
                          widget.store,
                          recipe,
                          isCopy: true,
                        );
                      }
                      if (value == 'delete') _confirmDelete(recipe);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'card',
                        child: ListTile(
                          dense: true,
                          leading: Icon(Icons.style_outlined),
                          title: Text('Print / Heirloom Card'),
                        ),
                      ),
                      PopupMenuItem(
                        value: 'plan',
                        child: ListTile(
                          dense: true,
                          leading: Icon(Icons.calendar_today_outlined),
                          title: Text('Add to Meal Plan'),
                        ),
                      ),
                      PopupMenuItem(
                        value: 'move',
                        child: ListTile(
                          dense: true,
                          leading: Icon(Icons.drive_file_move_outlined),
                          title: Text('Move to Cookbook'),
                        ),
                      ),
                      PopupMenuItem(
                        value: 'copy',
                        child: ListTile(
                          dense: true,
                          leading: Icon(Icons.copy_rounded),
                          title: Text('Copy to Cookbook'),
                        ),
                      ),
                      PopupMenuItem(
                        value: 'edit',
                        child: ListTile(
                          dense: true,
                          leading: Icon(Icons.edit_outlined),
                          title: Text('Edit Recipe'),
                        ),
                      ),
                      PopupMenuDivider(),
                      PopupMenuItem(
                        value: 'delete',
                        child: ListTile(
                          dense: true,
                          leading: Icon(Icons.delete_outline_rounded, color: HearthColors.errorRed),
                          title: Text(
                            'Delete Recipe',
                            style: TextStyle(color: HearthColors.errorRed),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 6),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      RecipePhoto(imageAsset: recipe.imageAsset, title: recipe.title),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.25),
                              Colors.transparent,
                              HearthColors.linen.withValues(alpha: 0.85),
                            ],
                            stops: const [0, 0.55, 1.0],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              SliverToBoxAdapter(
                child: ContentFrame(
                  maxWidth: 820,
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 48),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Category, cookbook & rating header
                      Row(
                        children: [
                          Flexible(
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                TagPill(
                                  label: recipe.category.toUpperCase(),
                                  background: HearthColors.terracottaTint,
                                  foreground: HearthColors.terracottaDark,
                                ),
                                if (widget.store.cookbookById(recipe.cookbookId) case final cb?)
                                  InkWell(
                                    onTap: () => showMoveOrCopyRecipeSheet(
                                      context,
                                      widget.store,
                                      recipe,
                                    ),
                                    borderRadius: BorderRadius.circular(HearthRadii.pill),
                                    child: TagPill(
                                      label: cb.name,
                                      background: Color(cb.accentColorValue).withValues(alpha: 0.14),
                                      foreground: Color(cb.accentColorValue),
                                      icon: Icons.menu_book_outlined,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (recipe.comments.isNotEmpty) ...[
                            RatingStars(rating: recipe.averageRating, size: 16),
                            const SizedBox(width: 6),
                            Text(
                              '${recipe.averageRating.toStringAsFixed(1)} (${recipe.comments.length})',
                              style: Theme.of(context).textTheme.labelMedium,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        recipe.title,
                        style: Theme.of(context).textTheme.displayMedium,
                      ),
                      if (recipe.subtitle.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          recipe.subtitle,
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                color: HearthColors.walnut,
                              ),
                        ),
                      ],
                      const SizedBox(height: 16),

                      // Contributor attribution row
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: HearthColors.cardCream,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: HearthColors.divider),
                        ),
                        child: Row(
                          children: [
                            ContributorAvatar(name: recipe.contributor, radius: 22),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'From ${recipe.contributor}',
                                    style: Theme.of(context).textTheme.titleMedium,
                                  ),
                                  Text(
                                    [
                                      if (recipe.relationship.isNotEmpty) recipe.relationship,
                                      if (recipe.originYear != null) 'Est. ${recipe.originYear}',
                                    ].join('  •  '),
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => _openCardStudio(recipe),
                              icon: const Icon(Icons.style_outlined, size: 16),
                              label: const Text('Card'),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                visualDensity: VisualDensity.compact,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Time summary row
                      Row(
                        children: [
                          _statTile('Prep', formatMinutes(recipe.prepMinutes), Icons.schedule_rounded),
                          const SizedBox(width: 10),
                          _statTile('Cook', formatMinutes(recipe.cookMinutes), Icons.local_fire_department_outlined),
                          const SizedBox(width: 10),
                          _statTile('Total', formatMinutes(recipe.totalMinutes), Icons.hourglass_bottom_rounded),
                        ],
                      ),

                      if (recipe.occasionTags.isNotEmpty || recipe.dietaryTags.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            ...recipe.occasionTags.map(
                              (t) => TagPill(
                                label: t,
                                background: HearthColors.goldTint,
                                foreground: const Color(0xFF815C1C),
                                icon: Icons.celebration_outlined,
                              ),
                            ),
                            ...recipe.dietaryTags.map(
                              (t) => TagPill(
                                label: t,
                                background: HearthColors.sageTint,
                                foreground: const Color(0xFF364935),
                                icon: Icons.eco_outlined,
                              ),
                            ),
                          ],
                        ),
                      ],

                      // Family story quote
                      if (recipe.story.isNotEmpty) ...[
                        const SizedBox(height: 22),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: HearthColors.parchment,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: HearthColors.divider),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.auto_stories_outlined,
                                    size: 16,
                                    color: HearthColors.terracotta,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'THE FAMILY STORY',
                                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                          color: HearthColors.terracotta,
                                          letterSpacing: 1.4,
                                        ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                '"${recipe.story}"',
                                style: HearthTheme.storyStyle(
                                  fontSize: 15.5,
                                  color: HearthColors.espresso,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      // Saved Social / Web Recipe Link Card
                      if (recipe.hasSourceLink) ...[
                        const SizedBox(height: 18),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.secondaryContainer,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: Theme.of(context).colorScheme.secondary.withValues(alpha: 0.28),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.play_circle_outline_rounded,
                                    size: 18,
                                    color: Theme.of(context).colorScheme.secondary,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'SAVED FROM ${recipe.sourceLabel.toUpperCase()}',
                                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                          color: Theme.of(context).colorScheme.onSecondaryContainer,
                                          letterSpacing: 1.3,
                                        ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                recipe.sourceUrl,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  FilledButton.icon(
                                    onPressed: () async {
                                      final uri = Uri.tryParse(recipe.sourceUrl);
                                      if (uri != null) {
                                        final opened = await launchUrl(
                                          uri,
                                          mode: LaunchMode.externalApplication,
                                        );
                                        if (!opened && context.mounted) {
                                          await Clipboard.setData(
                                            ClipboardData(text: recipe.sourceUrl),
                                          );
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              const SnackBar(
                                                content: Text('Link copied to clipboard!'),
                                              ),
                                            );
                                          }
                                        }
                                      }
                                    },
                                    icon: const Icon(Icons.open_in_new_rounded, size: 17),
                                    label: Text('Open ${recipe.sourceLabel}'),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () async {
                                      await Clipboard.setData(
                                        ClipboardData(text: recipe.sourceUrl),
                                      );
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('Original link copied!')),
                                        );
                                      }
                                    },
                                    icon: const Icon(Icons.copy_rounded, size: 16),
                                    label: const Text('Copy Link'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 22),
                      // Primary CTA row: Start Cook Mode + Add to Meal Plan
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () => _openCookMode(recipe),
                              icon: const Icon(Icons.play_arrow_rounded, size: 22),
                              label: const Text('Start Cook Mode'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton.icon(
                            onPressed: () => _showAddToPlannerDialog(recipe),
                            icon: const Icon(Icons.calendar_today_outlined, size: 17),
                            label: const Text('Plan'),
                          ),
                        ],
                      ),

                      const EditorialDivider(verticalPadding: 26),

                      // Ingredients + Interactive Serving Scaler
                      SectionHeader(
                        title: 'Ingredients',
                        subtitle: 'Tap to check off as you gather everything',
                        trailing: Container(
                          decoration: BoxDecoration(
                            color: HearthColors.cardCream,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: HearthColors.divider),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                onPressed: _servings > 1
                                    ? () => setState(() => _servings--)
                                    : null,
                                icon: const Icon(Icons.remove_rounded, size: 18),
                              ),
                              Text(
                                '$_servings',
                                style: HearthTheme.serifDisplay(fontSize: 16),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                onPressed: _servings < 48
                                    ? () => setState(() => _servings++)
                                    : null,
                                icon: const Icon(Icons.add_rounded, size: 18),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: [0.5, 1.0, 1.5, 2.0].map((mult) {
                          final target = (recipe.baseServings * mult).round().clamp(1, 100);
                          final label = mult == 0.5
                              ? '½×'
                              : mult == 1.5
                                  ? '1½×'
                                  : '${mult.toInt()}×';
                          return ChoiceChip(
                            label: Text('$label ($target)'),
                            selected: _servings == target,
                            onSelected: (_) => setState(() => _servings = target),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        decoration: BoxDecoration(
                          color: HearthColors.cardCream,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: HearthColors.divider),
                        ),
                        child: Column(
                          children: [
                            for (var i = 0; i < recipe.ingredients.length; i++) ...[
                              _buildIngredientTile(recipe.ingredients[i], scale),
                              if (i < recipe.ingredients.length - 1)
                                const Divider(height: 1, indent: 52),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final added = await widget.store.addIngredientsToGroceries(
                              recipe,
                              servings: _servings,
                            );
                            if (mounted) {
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Added $added ingredients (for $_servings servings) to Grocery List.',
                                  ),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
                          label: Text('Add $_servings Servings to Grocery List'),
                        ),
                      ),

                      const EditorialDivider(verticalPadding: 26),

                      // Directions
                      SectionHeader(
                        title: 'Directions',
                        subtitle: '${recipe.steps.length} guided steps',
                      ),
                      const SizedBox(height: 14),
                      for (var i = 0; i < recipe.steps.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: HearthColors.cardCream,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: HearthColors.divider),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 32,
                                  height: 32,
                                  decoration: const BoxDecoration(
                                    color: HearthColors.terracottaTint,
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    '${i + 1}',
                                    style: HearthTheme.serifDisplay(
                                      fontSize: 15,
                                      color: HearthColors.terracottaDark,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      if (recipe.steps[i].title.isNotEmpty) ...[
                                        Text(
                                          recipe.steps[i].title,
                                          style: Theme.of(context).textTheme.titleMedium,
                                        ),
                                        const SizedBox(height: 4),
                                      ],
                                      Text(
                                        recipe.steps[i].instruction,
                                        style: Theme.of(context).textTheme.bodyLarge,
                                      ),
                                      if (recipe.steps[i].timerMinutes != null &&
                                          recipe.steps[i].timerMinutes! > 0) ...[
                                        const SizedBox(height: 10),
                                        TagPill(
                                          label: '${recipe.steps[i].timerMinutes} min timer in Cook Mode',
                                          background: HearthColors.goldTint,
                                          foreground: const Color(0xFF7D5817),
                                          icon: Icons.timer_outlined,
                                        ),
                                      ],
                                      if (recipe.steps[i].tip.isNotEmpty) ...[
                                        const SizedBox(height: 10),
                                        Container(
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            color: HearthColors.sageTint,
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: Row(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              const Icon(Icons.spa_outlined,
                                                  size: 15, color: HearthColors.sage),
                                              const SizedBox(width: 6),
                                              Expanded(
                                                child: Text(
                                                  recipe.steps[i].tip,
                                                  style: HearthTheme.storyStyle(
                                                    fontSize: 13,
                                                    color: const Color(0xFF334232),
                                                    height: 1.45,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                      const EditorialDivider(verticalPadding: 22),

                      // Make It My Way Variations
                      SectionHeader(
                        title: 'Make It My Way',
                        subtitle: 'Family twists & swaps kept beside the original',
                        trailing: TextButton.icon(
                          onPressed: () => _showAddVariationDialog(recipe),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Add Twist'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (recipe.variations.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: HearthColors.parchment.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: HearthColors.divider),
                          ),
                          child: Text(
                            'No variations saved yet. Share how your household likes to customize it!',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        )
                      else
                        for (final v in recipe.variations)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: HearthColors.sageTint.withValues(alpha: 0.65),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: HearthColors.sage.withValues(alpha: 0.25),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.auto_fix_high_rounded,
                                          size: 16, color: HearthColors.sage),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          v.label,
                                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                                color: const Color(0xFF2D3C2C),
                                              ),
                                        ),
                                      ),
                                      Text(
                                        v.author,
                                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                              color: HearthColors.sage,
                                            ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    v.note,
                                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                          color: const Color(0xFF2F3B2E),
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                      const EditorialDivider(verticalPadding: 22),

                      // Family comments & ratings
                      SectionHeader(
                        title: 'Family Table Notes',
                        subtitle: recipe.comments.isEmpty
                            ? 'Be the first to leave a memory or rating'
                            : '${recipe.comments.length} note${recipe.comments.length == 1 ? '' : 's'} from the family',
                        trailing: TextButton.icon(
                          onPressed: () => _showAddCommentDialog(recipe),
                          icon: const Icon(Icons.rate_review_outlined, size: 17),
                          label: const Text('Leave Note'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      for (final c in recipe.comments)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: HearthColors.cardCream,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: HearthColors.divider),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    ContributorAvatar(name: c.author, radius: 15),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        c.author,
                                        style: Theme.of(context).textTheme.titleMedium,
                                      ),
                                    ),
                                    RatingStars(rating: c.rating.toDouble(), size: 14),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(c.text, style: Theme.of(context).textTheme.bodyMedium),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildIngredientTile(Ingredient ing, double scale) {
    final checked = _checkedIngredients.contains(ing.id);
    final amt = ing.amountLabel(scale: scale);
    return InkWell(
      onTap: () {
        setState(() {
          if (checked) {
            _checkedIngredients.remove(ing.id);
          } else {
            _checkedIngredients.add(ing.id);
          }
        });
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: checked ? HearthColors.sage : Colors.transparent,
                borderRadius: BorderRadius.circular(7),
                border: Border.all(
                  color: checked ? HearthColors.sage : HearthColors.taupe,
                  width: 1.4,
                ),
              ),
              child: checked
                  ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: RichText(
                text: TextSpan(
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: checked ? HearthColors.taupe : HearthColors.espresso,
                        decoration: checked ? TextDecoration.lineThrough : null,
                      ),
                  children: [
                    if (amt.isNotEmpty)
                      TextSpan(
                        text: '$amt ',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    TextSpan(text: ing.name),
                    if (ing.notes.isNotEmpty)
                      TextSpan(
                        text: ', ${ing.notes}',
                        style: TextStyle(
                          color: HearthColors.taupe,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    if (ing.optional)
                      TextSpan(
                        text: ' (optional)',
                        style: TextStyle(color: HearthColors.taupe, fontSize: 13),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statTile(String label, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: HearthColors.cardCream,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: HearthColors.divider),
        ),
        child: Column(
          children: [
            Icon(icon, size: 18, color: HearthColors.terracotta),
            const SizedBox(height: 4),
            Text(value, style: Theme.of(context).textTheme.titleMedium),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }

  Widget _circleBarButton({
    required IconData icon,
    required VoidCallback onTap,
    required String tooltip,
    Color color = HearthColors.espresso,
  }) {
    return Padding(
      padding: const EdgeInsets.all(6),
      child: Material(
        color: HearthColors.cardCream.withValues(alpha: 0.92),
        shape: const CircleBorder(),
        elevation: 1,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Tooltip(
            message: tooltip,
            child: SizedBox(
              width: 38,
              height: 38,
              child: Icon(icon, size: 20, color: color),
            ),
          ),
        ),
      ),
    );
  }
}
