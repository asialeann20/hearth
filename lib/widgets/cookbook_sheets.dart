import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/recipe.dart';
import '../services/recipe_import_service.dart';
import '../state/cookbook_store.dart';
import '../theme/hearth_theme.dart';
import 'shared_widgets.dart';

/// Dialog for creating a new cookbook or editing an existing one.
Future<Cookbook?> showCookbookEditorDialog(
  BuildContext context,
  CookbookStore store, {
  Cookbook? existing,
}) async {
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  final descCtrl = TextEditingController(text: existing?.description ?? '');
  int selectedColor = existing?.accentColorValue ?? kCookbookAccentColors.first;

  return showDialog<Cookbook>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setModalState) => AlertDialog(
        title: Text(existing == null ? 'New Cookbook' : 'Edit Cookbook'),
        content: SingleChildScrollView(
          child: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Cookbook Name *',
                    hintText: 'e.g., Holiday Baking, Mom’s Classics',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Short Note (optional)',
                    hintText: 'What brings these recipes together?',
                  ),
                ),
                const SizedBox(height: 16),
                Text('Spine Color', style: Theme.of(context).textTheme.labelMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: kCookbookAccentColors.map((hex) {
                    final active = selectedColor == hex;
                    return InkWell(
                      onTap: () => setModalState(() => selectedColor = hex),
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: Color(hex),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: active ? HearthColors.espresso : Colors.transparent,
                            width: 2.5,
                          ),
                        ),
                        child: active
                            ? const Icon(Icons.check_rounded, color: Colors.white, size: 18)
                            : null,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              if (existing == null) {
                final created = await store.createCookbook(
                  name: name,
                  description: descCtrl.text,
                  accentColorValue: selectedColor,
                );
                if (dialogContext.mounted) Navigator.pop(dialogContext, created);
              } else {
                await store.updateCookbook(
                  existing.id,
                  name: name,
                  description: descCtrl.text,
                  accentColorValue: selectedColor,
                );
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext, store.cookbookById(existing.id));
                }
              }
            },
            child: Text(existing == null ? 'Create' : 'Save'),
          ),
        ],
      ),
    ),
  );
}

/// Safe deletion dialog that lets the user keep recipes by moving them to another cookbook.
Future<bool> showDeleteCookbookDialog(
  BuildContext context,
  CookbookStore store,
  Cookbook cookbook,
) async {
  final others = store.cookbooks.where((c) => c.id != cookbook.id).toList();
  if (others.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('You need to keep at least one cookbook.')),
    );
    return false;
  }

  final count = store.recipeCountForCookbook(cookbook.id);
  String? moveToId = others.first.id;
  bool deleteRecipesToo = false;

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setModalState) => AlertDialog(
        title: Text('Delete "${cookbook.name}"?'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (count == 0)
                const Text('This cookbook is empty and will be removed.')
              else ...[
                Text(
                  'This cookbook has $count recipe${count == 1 ? '' : 's'}. What should happen to them?',
                ),
                const SizedBox(height: 14),
                RadioGroup<bool>(
                  groupValue: deleteRecipesToo,
                  onChanged: (v) => setModalState(() => deleteRecipesToo = v ?? false),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const RadioListTile<bool>(
                        value: false,
                        contentPadding: EdgeInsets.zero,
                        title: Text('Move recipes to another cookbook'),
                      ),
                      if (!deleteRecipesToo) ...[
                        const SizedBox(height: 4),
                        DropdownButtonFormField<String>(
                          initialValue: moveToId,
                          decoration: const InputDecoration(
                            labelText: 'Destination Cookbook',
                            isDense: true,
                          ),
                          items: others
                              .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                              .toList(),
                          onChanged: (v) => setModalState(() => moveToId = v),
                        ),
                        const SizedBox(height: 6),
                      ],
                      RadioListTile<bool>(
                        value: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Delete these $count recipe${count == 1 ? '' : 's'} too',
                          style: const TextStyle(color: HearthColors.errorRed),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: HearthColors.errorRed),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    ),
  );

  if (confirmed == true) {
    return store.deleteCookbook(
      cookbook.id,
      moveRecipesToId: deleteRecipesToo ? null : moveToId,
    );
  }
  return false;
}

/// Bottom sheet for switching between cookbooks or creating a new one.
void showCookbookSwitcherSheet(BuildContext context, CookbookStore store) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final activeId = store.activeCookbookId;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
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
                Row(
                  children: [
                    Text('My Cookbooks', style: Theme.of(context).textTheme.headlineMedium),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () async {
                        final created = await showCookbookEditorDialog(context, store);
                        if (created != null) {
                          await store.setActiveCookbook(created.id);
                          if (sheetContext.mounted) Navigator.pop(sheetContext);
                        }
                      },
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('New'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // All Cookbooks option
                        Material(
                          color: activeId == kAllCookbooksId
                              ? HearthColors.terracottaTint
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(14),
                          clipBehavior: Clip.antiAlias,
                          child: ListTile(
                            leading: const CircleAvatar(
                              backgroundColor: HearthColors.parchment,
                              child: Icon(Icons.auto_stories_outlined,
                                  color: HearthColors.terracotta, size: 20),
                            ),
                            title: const Text(
                              'All Cookbooks',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              '${store.allRecipes.length} recipe${store.allRecipes.length == 1 ? '' : 's'} across ${store.cookbooks.length} cookbook${store.cookbooks.length == 1 ? '' : 's'}',
                            ),
                            trailing: activeId == kAllCookbooksId
                                ? const Icon(Icons.check_rounded, color: HearthColors.terracotta)
                                : null,
                            onTap: () {
                              store.setActiveCookbook(kAllCookbooksId);
                              Navigator.pop(sheetContext);
                            },
                          ),
                        ),
                        const Divider(height: 16),
                        for (final book in store.cookbooks)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Material(
                              color: activeId == book.id
                                  ? Color(book.accentColorValue).withValues(alpha: 0.12)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(14),
                              clipBehavior: Clip.antiAlias,
                              child: ListTile(
                                leading: Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: Color(book.accentColorValue),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    book.name.isNotEmpty ? book.name[0].toUpperCase() : 'K',
                                    style: HearthTheme.serifDisplay(
                                      fontSize: 18,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  book.name,
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                                subtitle: Text(
                                  '${store.recipeCountForCookbook(book.id)} recipe${store.recipeCountForCookbook(book.id) == 1 ? '' : 's'}${book.description.isNotEmpty ? ' • ${book.description}' : ''}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (activeId == book.id)
                                      Icon(
                                        Icons.check_rounded,
                                        color: Color(book.accentColorValue),
                                      ),
                                    IconButton(
                                      tooltip: 'Edit Cookbook',
                                      visualDensity: VisualDensity.compact,
                                      icon: const Icon(Icons.edit_outlined,
                                          size: 18, color: HearthColors.taupe),
                                      onPressed: () => showCookbookEditorDialog(
                                        context,
                                        store,
                                        existing: book,
                                      ),
                                    ),
                                  ],
                                ),
                                onTap: () {
                                  store.setActiveCookbook(book.id);
                                  Navigator.pop(sheetContext);
                                },
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

/// Picker sheet to move or copy a recipe into another cookbook.
void showMoveOrCopyRecipeSheet(
  BuildContext context,
  CookbookStore store,
  Recipe recipe, {
  bool isCopy = false,
}) {
  showModalBottomSheet(
    context: context,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isCopy ? 'Copy to Cookbook' : 'Move to Cookbook',
              style: Theme.of(sheetContext).textTheme.headlineMedium,
            ),
            const SizedBox(height: 4),
            Text(
              isCopy
                  ? 'Keep "${recipe.title}" here and save a copy elsewhere.'
                  : 'Choose which cookbook should hold "${recipe.title}".',
              style: Theme.of(sheetContext).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            for (final book in store.cookbooks)
              Material(
                color: Colors.transparent,
                child: ListTile(
                  leading: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: Color(book.accentColorValue),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      book.name.isNotEmpty ? book.name[0].toUpperCase() : 'K',
                      style: HearthTheme.serifDisplay(fontSize: 16, color: Colors.white),
                    ),
                  ),
                  title: Text(book.name),
                  trailing: (!isCopy && book.id == recipe.cookbookId)
                      ? const Icon(Icons.check_rounded, color: HearthColors.terracotta)
                      : null,
                  onTap: () async {
                    if (isCopy) {
                      await store.duplicateRecipeToCookbook(recipe.id, book.id);
                    } else {
                      await store.moveRecipeToCookbook(recipe.id, book.id);
                    }
                    if (sheetContext.mounted) Navigator.pop(sheetContext);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            isCopy
                                ? 'Copied "${recipe.title}" to "${book.name}".'
                                : 'Moved "${recipe.title}" to "${book.name}".',
                          ),
                        ),
                      );
                    }
                  },
                ),
              ),
            const Divider(height: 12),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: HearthColors.terracottaTint,
                child: Icon(Icons.add_rounded, color: HearthColors.terracotta),
              ),
              title: const Text('Create New Cookbook…'),
              onTap: () async {
                Navigator.pop(sheetContext);
                final created = await showCookbookEditorDialog(context, store);
                if (created != null) {
                  if (isCopy) {
                    await store.duplicateRecipeToCookbook(recipe.id, created.id);
                  } else {
                    await store.moveRecipeToCookbook(recipe.id, created.id);
                  }
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          isCopy
                              ? 'Copied "${recipe.title}" to "${created.name}".'
                              : 'Moved "${recipe.title}" to "${created.name}".',
                        ),
                      ),
                    );
                  }
                }
              },
            ),
          ],
        ),
      ),
    ),
  );
}

/// Displays a cookbook's unique invite code, shareable invite link, member count,
/// and regenerate-code action.
void showInviteCodeSheet(
  BuildContext context,
  CookbookStore store,
  Cookbook cookbook,
) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final current = store.cookbookById(cookbook.id) ?? cookbook;
        final isOwner = current.isOwnedBy(store.currentUserId);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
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
                Text(
                  'Invite Family to "${current.name}"',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Anyone with this code can join this shared cookbook. Everything else stays private.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
                  decoration: BoxDecoration(
                    color: HearthColors.parchment,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: HearthColors.divider),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'INVITE CODE',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.8,
                          color: HearthColors.terracotta,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SelectableText(
                        current.inviteCode,
                        textAlign: TextAlign.center,
                        style: HearthTheme.serifDisplay(
                          fontSize: 28,
                          letterSpacing: 1.8,
                          color: HearthColors.espresso,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${current.memberIds.length} member${current.memberIds.length == 1 ? '' : 's'} in this book',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: current.inviteCode));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Copied invite code ${current.inviteCode}')),
                            );
                          }
                        },
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        label: const Text('Copy Code'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: current.inviteLink));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Invite link copied to clipboard!')),
                            );
                          }
                        },
                        icon: const Icon(Icons.link_rounded, size: 18),
                        label: const Text('Copy Link'),
                      ),
                    ),
                  ],
                ),
                if (isOwner) ...[
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () async {
                      final next = await store.regenerateInviteCode(current.id);
                      if (next != null && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Generated new invite code: $next')),
                        );
                      }
                    },
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Generate New Code (invalidates old code)'),
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  'Share this code with family — anyone who enters it joins this cookbook live from any phone or computer.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

/// Dialog for joining someone else's shared cookbook using an invite code or URL.
Future<bool> showJoinByInviteDialog(
  BuildContext context,
  CookbookStore store, {
  String initialCode = '',
}) async {
  final ctrl = TextEditingController(text: initialCode);
  String? error;

  final joined = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setModalState) => AlertDialog(
        title: const Text('Join with Invite Code'),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter a family member’s invite code (like KIN-4F92-8B1C) or paste their invite link.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                autofocus: true,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  labelText: 'Invite Code or Link',
                  hintText: 'KIN-XXXX-XXXX',
                  errorText: error,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final result = await store.joinCookbookByInviteCode(ctrl.text);
              if (!dialogContext.mounted) return;
              if (result.status == JoinCookbookStatus.joined ||
                  result.status == JoinCookbookStatus.alreadyMember) {
                Navigator.pop(dialogContext, true);
                if (context.mounted && result.cookbook != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        result.status == JoinCookbookStatus.joined
                            ? 'Joined "${result.cookbook!.name}"!'
                            : 'You are already in "${result.cookbook!.name}".',
                      ),
                    ),
                  );
                }
              } else if (result.status == JoinCookbookStatus.empty) {
                setModalState(() => error = 'Please enter an invite code.');
              } else {
                setModalState(
                  () => error = 'No cookbook found with that invite code. Double-check and try again.',
                );
              }
            },
            child: const Text('Join Cookbook'),
          ),
        ],
      ),
    ),
  );

  return joined == true;
}

/// Bottom sheet for saving a recipe link (TikTok, Facebook, Instagram, YouTube,
/// or any food blog) with 100% free auto-import of thumbnails, titles, blog
/// ingredients/steps (Schema.org), and a live caption / voice-dictation parser.
Future<Recipe?> showSaveRecipeLinkSheet(
  BuildContext context,
  CookbookStore store, {
  String initialUrl = '',
}) async {
  final urlCtrl = TextEditingController(text: initialUrl);
  final titleCtrl = TextEditingController();
  final captionCtrl = TextEditingController();
  String? selectedBookId;
  for (final c in store.cookbooks) {
    if (c.name.trim().toLowerCase() == CookbookStore.kHaveToTryCookbookName.toLowerCase()) {
      selectedBookId = c.id;
      break;
    }
  }
  String? error;
  bool saving = false;
  bool fetching = false;
  ImportedRecipeData? fetched;
  ImportedRecipeData? parsedCaption;
  String? lastFetchedUrl;

  Future<void> runFetch(void Function(void Function()) setModalState, String raw) async {
    final url = Recipe.extractFirstUrl(raw);
    if (url.isEmpty || fetching) return;
    lastFetchedUrl = url;
    setModalState(() {
      fetching = true;
      error = null;
    });
    final result = await RecipeImportService.fetchFromUrl(url);
    if (!context.mounted) return;
    setModalState(() {
      fetching = false;
      fetched = result;
      if (titleCtrl.text.trim().isEmpty && result.title.isNotEmpty) {
        titleCtrl.text = result.title;
      }
      if (captionCtrl.text.trim().isEmpty && result.hasRecipeDetails && result.story.isNotEmpty) {
        // Leave caption box clean when structured blog ingredients were already found.
      }
    });
  }

  return showModalBottomSheet<Recipe>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => StatefulBuilder(
      builder: (context, setModalState) {
        final cs = Theme.of(context).colorScheme;
        final detectedUrl = Recipe.extractFirstUrl(urlCtrl.text);
        final platform = detectedUrl.isNotEmpty
            ? Recipe.detectSourcePlatform(detectedUrl)
            : '';

        final captionIngredients = parsedCaption?.ingredients ?? const <Ingredient>[];
        final captionSteps = parsedCaption?.steps ?? const <RecipeStep>[];
        final effectiveIngredients = captionIngredients.isNotEmpty
            ? captionIngredients
            : (fetched?.ingredients ?? const <Ingredient>[]);
        final effectiveSteps = captionSteps.isNotEmpty
            ? captionSteps
            : (fetched?.steps ?? const <RecipeStep>[]);
        final hasAnyParsed = effectiveIngredients.isNotEmpty || effectiveSteps.isNotEmpty;

        // Auto-fetch if launched with an initialUrl.
        if (initialUrl.isNotEmpty && lastFetchedUrl == null && detectedUrl.isNotEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) => runFetch(setModalState, initialUrl));
        }

        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.viewInsetsOf(context).bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: cs.outline,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: cs.primaryContainer,
                      child: Icon(Icons.auto_awesome_rounded, color: cs.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Import Recipe Link',
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          Text(
                            'Auto-grab photos & recipes from blogs, TikTok, or pasted captions',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: urlCtrl,
                  autofocus: initialUrl.isEmpty,
                  maxLines: 2,
                  minLines: 1,
                  decoration: InputDecoration(
                    labelText: 'Recipe Link *',
                    hintText: 'https://www.tiktok.com/... or food blog link',
                    errorText: error,
                    suffixIcon: TextButton(
                      onPressed: () async {
                        final data = await Clipboard.getData(Clipboard.kTextPlain);
                        final pasted = data?.text?.trim() ?? '';
                        if (pasted.isNotEmpty) {
                          setModalState(() {
                            urlCtrl.text = pasted;
                            error = null;
                          });
                          await runFetch(setModalState, pasted);
                        }
                      },
                      child: const Text('Paste'),
                    ),
                  ),
                  onChanged: (_) => setModalState(() => error = null),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (platform.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: cs.secondaryContainer,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.link_rounded, size: 14, color: cs.onSecondaryContainer),
                            const SizedBox(width: 5),
                            Text(
                              platform,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: cs.onSecondaryContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (detectedUrl.isNotEmpty)
                      ActionChip(
                        avatar: fetching
                            ? SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: cs.primary,
                                ),
                              )
                            : Icon(Icons.download_rounded, size: 16, color: cs.primary),
                        label: Text(
                          fetching
                              ? 'Reading link…'
                              : (fetched?.fetchedMetadata ?? false)
                                  ? 'Re-fetch Details'
                                  : 'Grab Details',
                        ),
                        onPressed: fetching ? null : () => runFetch(setModalState, urlCtrl.text),
                      ),
                  ],
                ),

                // Preview card for fetched photo / status message
                if (fetched != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: hasAnyParsed ? cs.secondary : cs.outline,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (fetched!.imageAsset.isNotEmpty) ...[
                          SizedBox(
                            width: 60,
                            height: 60,
                            child: RecipePhoto(
                              imageAsset: fetched!.imageAsset,
                              title: fetched!.title,
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (fetched!.contributor.isNotEmpty)
                                Text(
                                  fetched!.contributor,
                                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                        color: cs.primary,
                                      ),
                                ),
                              Text(
                                fetched!.message,
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: cs.onSurface,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 12),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Recipe Name (optional)',
                    hintText: 'e.g., Marry Me Chicken Pasta',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: captionCtrl,
                  maxLines: 5,
                  minLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Caption, Ingredients, or Mic Dictate 🎤 (optional)',
                    hintText: 'Paste the TikTok/IG caption or recipe text — Kin splits it into Ingredients & Steps automatically!',
                    alignLabelWithHint: true,
                    suffixIcon: TextButton(
                      onPressed: () async {
                        final data = await Clipboard.getData(Clipboard.kTextPlain);
                        final pasted = data?.text?.trim() ?? '';
                        if (pasted.isNotEmpty) {
                          final parsed = RecipeImportService.parseRecipeText(pasted);
                          setModalState(() {
                            captionCtrl.text = pasted;
                            parsedCaption = parsed;
                            if (titleCtrl.text.trim().isEmpty && parsed.title.isNotEmpty) {
                              titleCtrl.text = parsed.title;
                            }
                          });
                        }
                      },
                      child: const Text('Paste'),
                    ),
                  ),
                  onChanged: (txt) {
                    final parsed = txt.trim().isEmpty
                        ? null
                        : RecipeImportService.parseRecipeText(txt);
                    setModalState(() => parsedCaption = parsed);
                  },
                ),
                if (hasAnyParsed) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: cs.secondaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_circle_rounded, size: 15, color: cs.secondary),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Ready: ${effectiveIngredients.length} ingredient${effectiveIngredients.length == 1 ? '' : 's'} • ${effectiveSteps.length} step${effectiveSteps.length == 1 ? '' : 's'}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: cs.onSecondaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  initialValue: selectedBookId,
                  decoration: InputDecoration(
                    labelText: 'Save to Cookbook',
                    prefixIcon: Icon(Icons.menu_book_outlined, color: cs.onSurfaceVariant),
                  ),
                  items: [
                    if (!store.cookbooks.any((c) =>
                        c.name.trim().toLowerCase() ==
                        CookbookStore.kHaveToTryCookbookName.toLowerCase()))
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Have To Try It (auto-create)'),
                      ),
                    ...store.cookbooks.map(
                      (c) => DropdownMenuItem<String?>(
                        value: c.id,
                        child: Text(c.name),
                      ),
                    ),
                  ],
                  onChanged: (v) => setModalState(() => selectedBookId = v),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: saving
                        ? null
                        : () async {
                            final rawUrl = Recipe.extractFirstUrl(urlCtrl.text);
                            if (rawUrl.isEmpty && captionCtrl.text.trim().isEmpty) {
                              setModalState(
                                () => error = 'Paste a recipe link or caption text first.',
                              );
                              return;
                            }
                            setModalState(() => saving = true);

                            // If user pasted a URL without tapping Grab Details yet, try once quickly.
                            if (rawUrl.isNotEmpty && fetched == null && !hasAnyParsed) {
                              try {
                                fetched = await RecipeImportService.fetchFromUrl(rawUrl);
                              } catch (_) {}
                            }

                            final chosenTitle = titleCtrl.text.trim().isNotEmpty
                                ? titleCtrl.text.trim()
                                : (parsedCaption?.title.isNotEmpty ?? false)
                                    ? parsedCaption!.title
                                    : (fetched?.title ?? '');

                            final finalIngredients = captionIngredients.isNotEmpty
                                ? captionIngredients
                                : (fetched?.ingredients ?? const <Ingredient>[]);
                            final finalSteps = captionSteps.isNotEmpty
                                ? captionSteps
                                : (fetched?.steps ?? const <RecipeStep>[]);

                            final targetBook = (selectedBookId != null
                                    ? store.cookbookById(selectedBookId!)
                                    : null) ??
                                await store.ensureHaveToTryCookbook();

                            final Recipe? saved;
                            if (rawUrl.isNotEmpty) {
                              saved = await store.saveRecipeLink(
                                rawInput: urlCtrl.text,
                                title: chosenTitle,
                                note: captionCtrl.text.trim().isNotEmpty && !hasAnyParsed
                                    ? captionCtrl.text.trim()
                                    : fetched?.story,
                                cookbookId: targetBook.id,
                                contributor: fetched?.contributor,
                                imageAsset: fetched?.imageAsset,
                                prepMinutes: (parsedCaption?.prepMinutes ?? 0) > 0
                                    ? parsedCaption!.prepMinutes
                                    : fetched?.prepMinutes,
                                cookMinutes: (parsedCaption?.cookMinutes ?? 0) > 0
                                    ? parsedCaption!.cookMinutes
                                    : fetched?.cookMinutes,
                                baseServings: parsedCaption?.baseServings ?? fetched?.baseServings,
                                ingredients: finalIngredients,
                                steps: finalSteps,
                              );
                            } else {
                              saved = await store.saveRecipe(
                                Recipe(
                                  id: '',
                                  cookbookId: targetBook.id,
                                  title: chosenTitle.isNotEmpty ? chosenTitle : 'New Recipe',
                                  subtitle: 'Imported from text',
                                  contributor: 'Me',
                                  category: 'Mains',
                                  prepMinutes: parsedCaption?.prepMinutes ?? 0,
                                  cookMinutes: parsedCaption?.cookMinutes ?? 0,
                                  baseServings: parsedCaption?.baseServings ?? 4,
                                  story: hasAnyParsed ? '' : captionCtrl.text.trim(),
                                  occasionTags: const ['To Try'],
                                  ingredients: finalIngredients,
                                  steps: finalSteps,
                                  createdAt: DateTime.now(),
                                ),
                              );
                              await store.setActiveCookbook(targetBook.id);
                            }
                            if (sheetContext.mounted) {
                              Navigator.pop(sheetContext, saved);
                            }
                          },
                    icon: saving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.bookmark_added_rounded, size: 19),
                    label: Text(
                      saving
                          ? 'Saving…'
                          : hasAnyParsed
                              ? 'Save Recipe (${effectiveIngredients.length} ing.)'
                              : 'Save to Cookbook',
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
