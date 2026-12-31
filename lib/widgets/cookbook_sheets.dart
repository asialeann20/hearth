import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/recipe.dart';
import '../state/cookbook_store.dart';
import '../theme/hearth_theme.dart';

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

/// Bottom sheet for saving a recipe link from TikTok, Facebook, Instagram,
/// YouTube, Pinterest, or any website directly into "Have To Try It"
/// (creating the cookbook automatically if needed).
Future<Recipe?> showSaveRecipeLinkSheet(
  BuildContext context,
  CookbookStore store, {
  String initialUrl = '',
}) async {
  final urlCtrl = TextEditingController(text: initialUrl);
  final titleCtrl = TextEditingController();
  final noteCtrl = TextEditingController();
  String? selectedBookId;
  for (final c in store.cookbooks) {
    if (c.name.trim().toLowerCase() == CookbookStore.kHaveToTryCookbookName.toLowerCase()) {
      selectedBookId = c.id;
      break;
    }
  }
  String? error;
  bool saving = false;

  return showModalBottomSheet<Recipe>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => StatefulBuilder(
      builder: (context, setModalState) {
        final detectedUrl = Recipe.extractFirstUrl(urlCtrl.text);
        final platform = detectedUrl.isNotEmpty
            ? Recipe.detectSourcePlatform(detectedUrl)
            : '';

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
                      color: HearthColors.divider,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                      child: Icon(
                        Icons.bookmark_add_outlined,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Save Recipe Link',
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          Text(
                            'TikTok, Facebook, Instagram, YouTube, or any blog',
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
                    labelText: 'Paste Link or Share Text *',
                    hintText: 'https://www.tiktok.com/... or Facebook link',
                    errorText: error,
                    suffixIcon: TextButton(
                      onPressed: () async {
                        final data = await Clipboard.getData(Clipboard.kTextPlain);
                        if (data?.text != null && data!.text!.trim().isNotEmpty) {
                          setModalState(() {
                            urlCtrl.text = data.text!.trim();
                            error = null;
                          });
                        }
                      },
                      child: const Text('Paste'),
                    ),
                  ),
                  onChanged: (_) => setModalState(() => error = null),
                ),
                if (platform.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.link_rounded,
                          size: 14,
                          color: Theme.of(context).colorScheme.secondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Detected: $platform',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context).colorScheme.onSecondaryContainer,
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
                  controller: noteCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Quick Note (optional)',
                    hintText: 'e.g., Swap heavy cream for half & half',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  initialValue: selectedBookId,
                  decoration: const InputDecoration(
                    labelText: 'Save to Cookbook',
                    prefixIcon: Icon(Icons.menu_book_outlined, color: HearthColors.taupe),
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
                            if (Recipe.extractFirstUrl(urlCtrl.text).isEmpty) {
                              setModalState(
                                () => error = 'Please paste a valid link starting with http:// or https://',
                              );
                              return;
                            }
                            setModalState(() => saving = true);
                            final saved = await store.saveRecipeLink(
                              rawInput: urlCtrl.text,
                              title: titleCtrl.text,
                              note: noteCtrl.text,
                              cookbookId: selectedBookId,
                            );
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
                    label: Text(saving ? 'Saving…' : 'Save to Cookbook'),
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
