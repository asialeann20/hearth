import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../models/recipe.dart';
import '../models/user_account.dart';
import '../state/cookbook_store.dart';
import '../theme/hearth_theme.dart';
import '../widgets/cookbook_sheets.dart';
import '../widgets/shared_widgets.dart';
import 'recipe_detail_screen.dart';
import 'recipe_editor_screen.dart';
import 'settings_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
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

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SettingsScreen(
          store: widget.store,
          currentUser: widget.currentUser,
          onSignOut: widget.onSignOut,
          onDeleteAccount: widget.onDeleteAccount,
        ),
      ),
    );
  }

  Future<void> _openRecipe(Recipe recipe) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RecipeDetailScreen(store: widget.store, recipeId: recipe.id),
      ),
    );
  }

  Future<void> _addNewRecipe() async {
    if (widget.store.cookbooks.isEmpty) {
      final created = await showCookbookEditorDialog(context, widget.store);
      if (created == null || !mounted) return;
      await widget.store.setActiveCookbook(created.id);
    }
    if (!mounted) return;
    final created = await Navigator.push<Recipe>(
      context,
      MaterialPageRoute(
        builder: (_) => RecipeEditorScreen(
          cookbooks: widget.store.cookbooks,
          initialCookbookId: widget.store.defaultTargetCookbookId,
          useCloud: widget.store.useCloud,
        ),
      ),
    );
    if (created != null && mounted) {
      final saved = await widget.store.saveRecipe(created);
      final bookName = widget.store.cookbookById(saved.cookbookId)?.name ?? 'your cookbook';
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('"${saved.title}" added to $bookName!')),
        );
        _openRecipe(saved);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final primaryColor = cs.primary;
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        // Adapts seamlessly on iPhone Duo unfolded inner display (669pt+ portrait,
        // 951pt+ landscape) and iPad, while staying compact on 5.4" outer screen.
        final isWide = MediaQuery.sizeOf(context).width >= 660;
        final pages = [
          _CookbookTab(
            store: widget.store,
            onOpenRecipe: _openRecipe,
            onAddRecipe: _addNewRecipe,
            onOpenSettings: _openSettings,
          ),
          _MealPlannerTab(
            store: widget.store,
            onOpenRecipe: _openRecipe,
          ),
          _GroceryListTab(store: widget.store),
          _FamilyHubTab(
            store: widget.store,
            currentUser: widget.currentUser,
            onOpenSettings: _openSettings,
            onOpenRecipe: _openRecipe,
            onOpenCookbook: (cookbookId) {
              widget.store.setActiveCookbook(cookbookId);
              setState(() => _tabIndex = 0);
            },
          ),
        ];

        final groceryBadgeCount = widget.store.uncheckedGroceryCount;
        final showAddFab = _tabIndex == 0 && widget.store.cookbooks.isNotEmpty;

        if (isWide) {
          return Scaffold(
            body: Row(
              children: [
                SafeArea(
                  right: false,
                  child: NavigationRail(
                    selectedIndex: _tabIndex,
                    onDestinationSelected: (i) => setState(() => _tabIndex = i),
                    labelType: NavigationRailLabelType.all,
                    leading: Padding(
                      padding: const EdgeInsets.only(top: 16, bottom: 20),
                      child: Column(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: primaryColor,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'K',
                              style: HearthTheme.serifDisplay(
                                fontSize: 22,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Kin',
                            style: HearthTheme.serifDisplay(
                              fontSize: 13,
                              color: cs.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                    trailing: Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: IconButton(
                            tooltip: 'Settings & Style',
                            onPressed: _openSettings,
                            icon: Icon(
                              Icons.settings_outlined,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    ),
                    destinations: [
                      const NavigationRailDestination(
                        icon: Icon(Icons.menu_book_outlined),
                        selectedIcon: Icon(Icons.menu_book_rounded),
                        label: Text('Cookbook'),
                      ),
                      const NavigationRailDestination(
                        icon: Icon(Icons.calendar_month_outlined),
                        selectedIcon: Icon(Icons.calendar_month_rounded),
                        label: Text('Planner'),
                      ),
                      NavigationRailDestination(
                        icon: Badge(
                          isLabelVisible: groceryBadgeCount > 0,
                          backgroundColor: primaryColor,
                          label: Text('$groceryBadgeCount'),
                          child: const Icon(Icons.shopping_basket_outlined),
                        ),
                        selectedIcon: Badge(
                          isLabelVisible: groceryBadgeCount > 0,
                          backgroundColor: primaryColor,
                          label: Text('$groceryBadgeCount'),
                          child: const Icon(Icons.shopping_basket_rounded),
                        ),
                        label: const Text('Groceries'),
                      ),
                      const NavigationRailDestination(
                        icon: Icon(Icons.people_outline_rounded),
                        selectedIcon: Icon(Icons.people_rounded),
                        label: Text('Family'),
                      ),
                    ],
                  ),
                ),
                const VerticalDivider(width: 1),
                Expanded(
                  child: SafeArea(
                    left: false,
                    child: IndexedStack(index: _tabIndex, children: pages),
                  ),
                ),
              ],
            ),
            floatingActionButton: showAddFab
                ? FloatingActionButton.extended(
                    onPressed: _addNewRecipe,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('New Recipe'),
                  )
                : null,
          );
        }

        return Scaffold(
          body: IndexedStack(index: _tabIndex, children: pages),
          floatingActionButton: showAddFab
              ? FloatingActionButton.extended(
                  onPressed: _addNewRecipe,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add Recipe'),
                )
              : null,
          bottomNavigationBar: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: cs.outline)),
            ),
            child: NavigationBar(
              selectedIndex: _tabIndex,
              onDestinationSelected: (i) => setState(() => _tabIndex = i),
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.menu_book_outlined),
                  selectedIcon: Icon(Icons.menu_book_rounded),
                  label: 'Cookbook',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.calendar_month_outlined),
                  selectedIcon: Icon(Icons.calendar_month_rounded),
                  label: 'Planner',
                ),
                NavigationDestination(
                  icon: Badge(
                    isLabelVisible: groceryBadgeCount > 0,
                    backgroundColor: primaryColor,
                    label: Text('$groceryBadgeCount'),
                    child: const Icon(Icons.shopping_basket_outlined),
                  ),
                  selectedIcon: Badge(
                    isLabelVisible: groceryBadgeCount > 0,
                    backgroundColor: primaryColor,
                    label: Text('$groceryBadgeCount'),
                    child: const Icon(Icons.shopping_basket_rounded),
                  ),
                  label: 'Groceries',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.people_outline_rounded),
                  selectedIcon: Icon(Icons.people_rounded),
                  label: 'Family',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ============================================================================
// TAB 1: COOKBOOK
// ============================================================================
class _CookbookTab extends StatefulWidget {
  const _CookbookTab({
    required this.store,
    required this.onOpenRecipe,
    required this.onAddRecipe,
    required this.onOpenSettings,
  });

  final CookbookStore store;
  final ValueChanged<Recipe> onOpenRecipe;
  final VoidCallback onAddRecipe;
  final VoidCallback onOpenSettings;

  @override
  State<_CookbookTab> createState() => _CookbookTabState();
}

class _CookbookTabState extends State<_CookbookTab> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openFilterSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        final cs = Theme.of(context).colorScheme;
        return ListenableBuilder(
          listenable: widget.store,
          builder: (context, _) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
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
                        Text('Filter Cookbook', style: Theme.of(context).textTheme.headlineMedium),
                        const Spacer(),
                        TextButton(
                          onPressed: () {
                            widget.store.clearFilters();
                            _searchCtrl.clear();
                          },
                          child: const Text('Clear All'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text('Dietary', style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: kDietaryOptions.map((tag) {
                        final selected = widget.store.selectedDietary.contains(tag);
                        return FilterChip(
                          label: Text(
                            tag,
                            style: TextStyle(
                              color: selected ? Colors.white : cs.onSurfaceVariant,
                              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                            ),
                          ),
                          selected: selected,
                          onSelected: (_) => widget.store.toggleDietary(tag),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    Text('Occasion', style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: kOccasionOptions.map((tag) {
                        final selected = widget.store.selectedOccasions.contains(tag);
                        return FilterChip(
                          label: Text(
                            tag,
                            style: TextStyle(
                              color: selected ? Colors.white : cs.onSurfaceVariant,
                              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                            ),
                          ),
                          selected: selected,
                          onSelected: (_) => widget.store.toggleOccasion(tag),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text('Show ${widget.store.filteredRecipes.length} Recipes'),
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

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final store = widget.store;
    final recipes = store.filteredRecipes;
    final featured = store.featuredRecipe;
    final showFeatured = featured != null &&
        store.searchQuery.trim().isEmpty &&
        store.activeFilterCount == 0 &&
        store.cookbookLayout == 'cards';
    final corners = store.themeConfig.corners;

    if (store.cookbooks.isEmpty) {
      return SafeArea(
        child: ContentFrame(
          maxWidth: 680,
          child: Stack(
            children: [
              Positioned(
                top: 10,
                right: 14,
                child: IconButton.filledTonal(
                  style: IconButton.styleFrom(
                    backgroundColor: cs.surfaceContainerLow,
                  ),
                  tooltip: 'Settings & Style',
                  onPressed: widget.onOpenSettings,
                  icon: Icon(Icons.settings_outlined, color: cs.onSurfaceVariant),
                ),
              ),
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: cs.surfaceContainerLow,
                          shape: BoxShape.circle,
                          border: Border.all(color: cs.outline),
                        ),
                        child: Icon(
                          Icons.menu_book_outlined,
                          size: 34,
                          color: cs.primary,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Welcome to ${store.familyName}',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.displayMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Your shelf is completely blank and private. Start your own cookbook, or enter an invite code to join a shared family book.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(height: 26),
                      Wrap(
                        spacing: 12,
                        runSpacing: 10,
                        alignment: WrapAlignment.center,
                        children: [
                          FilledButton.icon(
                            onPressed: () async {
                              final created = await showCookbookEditorDialog(context, store);
                              if (created != null) {
                                await store.setActiveCookbook(created.id);
                              }
                            },
                            icon: const Icon(Icons.add_rounded, size: 20),
                            label: const Text('Create Your First Cookbook'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () async {
                              final saved = await showSaveRecipeLinkSheet(context, store);
                              if (saved != null && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Saved "${saved.title}" to ${store.cookbookById(saved.cookbookId)?.name ?? 'Have To Try It'}!',
                                    ),
                                  ),
                                );
                              }
                            },
                            icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                            label: const Text('Save Recipe Link'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => showJoinByInviteDialog(context, store),
                            icon: const Icon(Icons.key_rounded, size: 18),
                            label: const Text('Join with Invite Code'),
                          ),
                        ],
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

    return SafeArea(
      child: ContentFrame(
        maxWidth: 1080,
        child: CustomScrollView(
          slivers: [
            // Editorial masthead header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'KIN  •  ${store.familyName.toUpperCase()}',
                                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                      color: cs.primary,
                                      letterSpacing: 1.6,
                                    ),
                              ),
                              const SizedBox(height: 4),
                              InkWell(
                                onTap: () => showCookbookSwitcherSheet(context, store),
                                borderRadius: BorderRadius.circular(10),
                                child: Padding(
                                  padding: const EdgeInsets.only(right: 6, top: 2, bottom: 2),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          store.activeCookbook?.name ?? 'All Cookbooks',
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context).textTheme.displayLarge,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        color: cs.onSurfaceVariant,
                                        size: 28,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton.filledTonal(
                          style: IconButton.styleFrom(
                            backgroundColor: cs.surfaceContainerLow,
                          ),
                          tooltip: 'Save Link (TikTok / FB / Web)',
                          onPressed: () async {
                            final saved = await showSaveRecipeLinkSheet(context, store);
                            if (saved != null && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Saved "${saved.title}" to ${store.cookbookById(saved.cookbookId)?.name ?? 'Have To Try It'}!',
                                  ),
                                ),
                              );
                            }
                          },
                          icon: Icon(
                            Icons.bookmark_add_outlined,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton.filledTonal(
                          style: IconButton.styleFrom(
                            backgroundColor: store.favoritesOnly
                                ? cs.primaryContainer
                                : cs.surfaceContainerLow,
                          ),
                          tooltip: 'Show Favorites Only',
                          onPressed: store.toggleFavoritesOnly,
                          icon: Icon(
                            store.favoritesOnly
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color: store.favoritesOnly ? cs.primary : cs.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton.filledTonal(
                          style: IconButton.styleFrom(
                            backgroundColor: cs.surfaceContainerLow,
                          ),
                          tooltip: 'Settings & Style',
                          onPressed: widget.onOpenSettings,
                          icon: Icon(
                            Icons.settings_outlined,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Cookbook shelf switcher pills
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _CookbookShelfPill(
                          label: 'All (${store.allRecipes.length})',
                          selected: store.activeCookbookId == kAllCookbooksId,
                          color: cs.primary,
                          onTap: () => store.setActiveCookbook(kAllCookbooksId),
                        ),
                        for (final book in store.cookbooks)
                          _CookbookShelfPill(
                            label: '${book.name} (${store.recipeCountForCookbook(book.id)})',
                            selected: store.activeCookbookId == book.id,
                            color: Color(book.accentColorValue),
                            dotColor: Color(book.accentColorValue),
                            onTap: () => store.setActiveCookbook(book.id),
                          ),
                        Material(
                          color: cs.surfaceContainerLow,
                          shape: StadiumBorder(
                            side: BorderSide(color: cs.outline),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () async {
                              final created = await showCookbookEditorDialog(context, store);
                              if (created != null) {
                                await store.setActiveCookbook(created.id);
                              }
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.add_rounded, size: 15, color: cs.primary),
                                  const SizedBox(width: 4),
                                  Text(
                                    'New Cookbook',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: cs.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Material(
                          color: cs.secondaryContainer,
                          shape: StadiumBorder(
                            side: BorderSide(color: cs.secondary.withValues(alpha: 0.35)),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => showJoinByInviteDialog(context, store),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.key_rounded, size: 14, color: cs.onSecondaryContainer),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Join Code',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: cs.onSecondaryContainer,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Search + filter row
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _searchCtrl,
                            onChanged: store.setSearchQuery,
                            decoration: InputDecoration(
                              hintText: 'Search recipes, ingredients, or family cooks...',
                              prefixIcon: Icon(
                                Icons.search_rounded,
                                color: cs.onSurfaceVariant,
                              ),
                              suffixIcon: store.searchQuery.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.close_rounded, size: 18),
                                      onPressed: () {
                                        _searchCtrl.clear();
                                        store.setSearchQuery('');
                                      },
                                    )
                                  : null,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Badge(
                          isLabelVisible: store.selectedDietary.isNotEmpty ||
                              store.selectedOccasions.isNotEmpty,
                          backgroundColor: cs.primary,
                          label: Text(
                            '${store.selectedDietary.length + store.selectedOccasions.length}',
                          ),
                          child: OutlinedButton(
                            onPressed: _openFilterSheet,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.all(14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(corners.inputRadius + 2),
                              ),
                            ),
                            child: const Icon(Icons.tune_rounded, size: 20),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Category horizontal chips
            SliverToBoxAdapter(
              child: SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
                  children: ['All', ...kRecipeCategories].map((cat) {
                    final selected = store.selectedCategory == cat;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(
                          cat,
                          style: TextStyle(
                            color: selected ? Colors.white : cs.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        selected: selected,
                        showCheckmark: false,
                        onSelected: (_) => store.setCategory(cat),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),

            // Featured heirloom recipe card
            if (showFeatured)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
                  child: _FeaturedHeirloomBanner(
                    recipe: featured,
                    cardRadius: corners.cardRadius,
                    onTap: () => widget.onOpenRecipe(featured),
                    onFavorite: () => store.toggleFavorite(featured.id),
                  ),
                ),
              ),

            // Grid header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
                child: SectionHeader(
                  title: showFeatured ? 'From Every Kitchen' : 'Matching Recipes',
                  subtitle: '${recipes.length} heirloom recipe${recipes.length == 1 ? '' : 's'}',
                  trailing: store.activeFilterCount > 0 || store.searchQuery.isNotEmpty
                      ? TextButton(
                          onPressed: () {
                            store.clearFilters();
                            _searchCtrl.clear();
                          },
                          child: const Text('Reset'),
                        )
                      : null,
                ),
              ),
            ),

            if (recipes.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(36),
                  child: Column(
                    children: [
                      Icon(Icons.menu_book_outlined, size: 48, color: cs.onSurfaceVariant),
                      const SizedBox(height: 12),
                      Text(
                        store.activeFilterCount > 0 || store.searchQuery.isNotEmpty
                            ? 'No recipes match those filters yet.'
                            : 'No recipes in this cookbook yet.',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      if (store.activeFilterCount > 0 || store.searchQuery.isNotEmpty)
                        TextButton(
                          onPressed: () {
                            store.clearFilters();
                            _searchCtrl.clear();
                          },
                          child: const Text('Reset Filters'),
                        )
                      else
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            FilledButton.icon(
                              onPressed: widget.onAddRecipe,
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: const Text('Add First Recipe'),
                            ),
                            if (store.activeCookbook != null)
                              OutlinedButton.icon(
                                onPressed: () => showInviteCodeSheet(
                                  context,
                                  store,
                                  store.activeCookbook!,
                                ),
                                icon: const Icon(Icons.key_rounded, size: 17),
                                label: const Text('Invite Family'),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              )
            else if (store.cookbookLayout == 'list')
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                sliver: SliverList.separated(
                  itemCount: recipes.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final recipe = recipes[index];
                    return _RecipeListTile(
                      recipe: recipe,
                      cardRadius: corners.cardRadius,
                      onTap: () => widget.onOpenRecipe(recipe),
                      onToggleFavorite: () => store.toggleFavorite(recipe.id),
                    );
                  },
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                sliver: SliverLayoutBuilder(
                  builder: (context, constraints) {
                    final compact = store.cookbookLayout == 'grid';
                    final crossCount = compact
                        ? (constraints.crossAxisExtent >= 860
                            ? 4
                            : constraints.crossAxisExtent >= 520
                                ? 3
                                : 2)
                        : (constraints.crossAxisExtent >= 860
                            ? 3
                            : constraints.crossAxisExtent >= 520
                                ? 2
                                : 1);
                    return SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossCount,
                        mainAxisSpacing: compact ? 12 : 16,
                        crossAxisSpacing: compact ? 12 : 16,
                        childAspectRatio: compact
                            ? 0.78
                            : (crossCount == 1 ? 1.02 : 0.78),
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final recipe = recipes[index];
                          return _RecipeCardTile(
                            recipe: recipe,
                            cardRadius: corners.cardRadius,
                            compact: compact,
                            onTap: () => widget.onOpenRecipe(recipe),
                            onToggleFavorite: () => store.toggleFavorite(recipe.id),
                          );
                        },
                        childCount: recipes.length,
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FeaturedHeirloomBanner extends StatelessWidget {
  const _FeaturedHeirloomBanner({
    required this.recipe,
    required this.cardRadius,
    required this.onTap,
    required this.onFavorite,
  });

  final Recipe recipe;
  final double cardRadius;
  final VoidCallback onTap;
  final VoidCallback onFavorite;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final wide = MediaQuery.sizeOf(context).width >= 680;
    final radius = cardRadius + 4;
    return Material(
      color: cs.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(radius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: cs.outline),
            boxShadow: HearthTheme.softShadow,
          ),
          clipBehavior: Clip.antiAlias,
          child: wide
              ? SizedBox(
                  height: 250,
                  child: Row(
                    children: [
                      Expanded(
                        flex: 6,
                        child: RecipePhoto(imageAsset: recipe.imageAsset, title: recipe.title),
                      ),
                      Expanded(
                        flex: 5,
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: _bannerCopy(context),
                        ),
                      ),
                    ],
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AspectRatio(
                      aspectRatio: 16 / 10,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          RecipePhoto(imageAsset: recipe.imageAsset, title: recipe.title),
                          Positioned(
                            top: 12,
                            left: 12,
                            child: TagPill(
                              label: 'FEATURED HEIRLOOM',
                              background: cs.surfaceContainerLowest.withValues(alpha: 0.94),
                              foreground: cs.primary,
                            ),
                          ),
                          Positioned(
                            top: 10,
                            right: 10,
                            child: Material(
                              color: cs.surfaceContainerLowest.withValues(alpha: 0.92),
                              shape: const CircleBorder(),
                              child: IconButton(
                                visualDensity: VisualDensity.compact,
                                onPressed: onFavorite,
                                icon: Icon(
                                  recipe.isFavorite
                                      ? Icons.favorite_rounded
                                      : Icons.favorite_border_rounded,
                                  color: cs.primary,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(18),
                      child: _bannerCopy(context, hideKicker: true),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _bannerCopy(BuildContext context, {bool hideKicker = false}) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (!hideKicker) ...[
          TagPill(
            label: 'FEATURED HEIRLOOM',
            background: cs.primaryContainer,
            foreground: cs.onPrimaryContainer,
            compact: true,
          ),
          const SizedBox(height: 10),
        ],
        Text(
          recipe.title,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 6),
        if (recipe.story.isNotEmpty)
          Text(
            '"${recipe.story}"',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: HearthTheme.storyStyle(fontSize: 13.5, color: cs.onSurfaceVariant),
          ),
        const SizedBox(height: 12),
        Row(
          children: [
            ContributorAvatar(name: recipe.contributor, radius: 13),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                recipe.attributionLine,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ),
            Icon(Icons.schedule_rounded, size: 14, color: cs.onSurfaceVariant),
            const SizedBox(width: 4),
            Text(
              formatMinutes(recipe.totalMinutes),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ],
    );
  }
}

class _RecipeCardTile extends StatelessWidget {
  const _RecipeCardTile({
    required this.recipe,
    required this.cardRadius,
    this.compact = false,
    required this.onTap,
    required this.onToggleFavorite,
  });

  final Recipe recipe;
  final double cardRadius;
  final bool compact;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(cardRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(cardRadius),
            border: Border.all(color: cs.outline),
            boxShadow: HearthTheme.softShadow,
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: compact ? 5 : 6,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    RecipePhoto(imageAsset: recipe.imageAsset, title: recipe.title),
                    Positioned(
                      top: compact ? 8 : 10,
                      left: compact ? 8 : 10,
                      child: TagPill(
                        label: recipe.category,
                        background: cs.surfaceContainerLowest.withValues(alpha: 0.92),
                        foreground: cs.onSurface,
                        compact: true,
                      ),
                    ),
                    Positioned(
                      top: compact ? 6 : 8,
                      right: compact ? 6 : 8,
                      child: Material(
                        color: cs.surfaceContainerLowest.withValues(alpha: 0.92),
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: onToggleFavorite,
                          child: Padding(
                            padding: EdgeInsets.all(compact ? 5 : 7),
                            child: Icon(
                              recipe.isFavorite
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              size: compact ? 16 : 18,
                              color: recipe.isFavorite ? cs.primary : cs.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 5,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    compact ? 10 : 14,
                    compact ? 9 : 12,
                    compact ? 10 : 14,
                    compact ? 9 : 12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        recipe.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontSize: compact ? 15 : 17.5,
                            ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        recipe.attributionLine,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: cs.primary,
                              fontWeight: FontWeight.w600,
                              fontSize: compact ? 11 : 12,
                            ),
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          Icon(Icons.schedule_rounded, size: 13, color: cs.onSurfaceVariant),
                          const SizedBox(width: 4),
                          Text(
                            formatMinutes(recipe.totalMinutes),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          if (!compact && recipe.comments.isNotEmpty) ...[
                            const SizedBox(width: 10),
                            Icon(Icons.star_rounded, size: 15, color: cs.tertiary),
                            const SizedBox(width: 2),
                            Text(
                              recipe.averageRating.toStringAsFixed(1),
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ],
                          const Spacer(),
                          if (!compact && recipe.dietaryTags.isNotEmpty)
                            TagPill(
                              label: recipe.dietaryTags.first,
                              background: cs.secondaryContainer,
                              foreground: cs.onSecondaryContainer,
                              compact: true,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecipeListTile extends StatelessWidget {
  const _RecipeListTile({
    required this.recipe,
    required this.cardRadius,
    required this.onTap,
    required this.onToggleFavorite,
  });

  final Recipe recipe;
  final double cardRadius;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(cardRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(cardRadius),
            border: Border.all(color: cs.outline),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 72,
                height: 72,
                child: RecipePhoto(
                  imageAsset: recipe.imageAsset,
                  title: recipe.title,
                  borderRadius: BorderRadius.circular((cardRadius - 4).clamp(6, 20)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recipe.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 16.5),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      recipe.attributionLine,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: cs.primary,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        TagPill(label: recipe.category, compact: true),
                        const SizedBox(width: 8),
                        Icon(Icons.schedule_rounded, size: 13, color: cs.onSurfaceVariant),
                        const SizedBox(width: 3),
                        Text(
                          formatMinutes(recipe.totalMinutes),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onToggleFavorite,
                icon: Icon(
                  recipe.isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  color: recipe.isFavorite ? cs.primary : cs.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// TAB 2: WEEKLY MEAL PLANNER
// ============================================================================
class _MealPlannerTab extends StatelessWidget {
  const _MealPlannerTab({
    required this.store,
    required this.onOpenRecipe,
  });

  final CookbookStore store;
  final ValueChanged<Recipe> onOpenRecipe;

  void _showAddMealSheet(BuildContext context, int dayIndex) {
    final recipes = store.allRecipes;
    if (recipes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add a recipe or join a shared cookbook first to start planning meals.'),
        ),
      );
      return;
    }
    String selectedSlot = 'Dinner';
    String selectedRecipeId = recipes.first.id;
    int servings = recipes.first.baseServings;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Plan ${kWeekDayFullNames[dayIndex]}',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 14),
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
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: selectedRecipeId,
                  decoration: const InputDecoration(labelText: 'Choose Recipe'),
                  items: recipes
                      .map((r) => DropdownMenuItem(value: r.id, child: Text(r.title)))
                      .toList(),
                  onChanged: (id) {
                    if (id == null) return;
                    final r = store.findById(id);
                    setModalState(() {
                      selectedRecipeId = id;
                      if (r != null) servings = r.baseServings;
                    });
                  },
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Text('Servings', style: Theme.of(context).textTheme.titleMedium),
                    const Spacer(),
                    IconButton(
                      onPressed: servings > 1 ? () => setModalState(() => servings--) : null,
                      icon: const Icon(Icons.remove_circle_outline_rounded),
                    ),
                    Text('$servings', style: HearthTheme.serifDisplay(fontSize: 18)),
                    IconButton(
                      onPressed: servings < 48 ? () => setModalState(() => servings++) : null,
                      icon: const Icon(Icons.add_circle_outline_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () async {
                      await store.addMealPlanEntry(
                        dayIndex: dayIndex,
                        slot: selectedSlot,
                        recipeId: selectedRecipeId,
                        servings: servings,
                      );
                      if (sheetContext.mounted) Navigator.pop(sheetContext);
                    },
                    child: const Text('Add to Day'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SafeArea(
      child: ContentFrame(
        maxWidth: 860,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 40),
          children: [
            Text(
              'SHARED TABLE',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: cs.primary,
                    letterSpacing: 1.6,
                  ),
            ),
            const SizedBox(height: 4),
            Text('Weekly Meal Plan', style: Theme.of(context).textTheme.displayMedium),
            const SizedBox(height: 6),
            Text(
              'Plan dinners & Sunday gatherings, then merge every ingredient straight into your grocery list.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton.icon(
                  onPressed: store.mealPlan.isEmpty
                      ? null
                      : () async {
                          final count = await store.generateGroceriesFromMealPlan();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Merged $count planned ingredients into your Grocery List!',
                                ),
                              ),
                            );
                          }
                        },
                  icon: const Icon(Icons.shopping_basket_rounded, size: 18),
                  label: const Text('Build Grocery List'),
                ),
                if (store.mealPlan.isNotEmpty)
                  OutlinedButton(
                    onPressed: store.clearMealPlan,
                    child: const Text('Clear Week'),
                  ),
              ],
            ),
            const SizedBox(height: 20),

            for (var dayIdx = 0; dayIdx < kWeekDayFullNames.length; dayIdx++) ...[
              _buildDayCard(context, dayIdx),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDayCard(BuildContext context, int dayIndex) {
    final cs = Theme.of(context).colorScheme;
    final cardRadius = store.themeConfig.corners.cardRadius;
    final entries = store.entriesForDay(dayIndex);
    final isSunday = dayIndex == 6;

    return Container(
      decoration: BoxDecoration(
        color: isSunday
            ? cs.tertiary.withValues(alpha: cs.brightness == Brightness.dark ? 0.14 : 0.11)
            : cs.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(cardRadius),
        border: Border.all(
          color: isSunday ? cs.tertiary.withValues(alpha: 0.45) : cs.outline,
        ),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                kWeekDayFullNames[dayIndex],
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (isSunday) ...[
                const SizedBox(width: 8),
                TagPill(
                  label: 'Family Dinner',
                  background: cs.tertiary.withValues(alpha: 0.2),
                  foreground: cs.brightness == Brightness.dark ? cs.onSurface : const Color(0xFF6B4B13),
                  compact: true,
                ),
              ],
              const Spacer(),
              TextButton.icon(
                onPressed: () => _showAddMealSheet(context, dayIndex),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Plan'),
              ),
            ],
          ),
          if (entries.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                'Open day — tap Plan to add a dish.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            )
          else
            for (final entry in entries) ...[
              const SizedBox(height: 8),
              _buildEntryRow(context, entry),
            ],
        ],
      ),
    );
  }

  Widget _buildEntryRow(BuildContext context, MealPlanEntry entry) {
    final cs = Theme.of(context).colorScheme;
    final recipe = store.findById(entry.recipeId);
    if (recipe == null) return const SizedBox.shrink();

    return InkWell(
      onTap: () => onOpenRecipe(recipe),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: cs.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: cs.outline),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 58,
              height: 58,
              child: RecipePhoto(
                imageAsset: recipe.imageAsset,
                title: recipe.title,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.slot.toUpperCase(),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: cs.primary,
                    ),
                  ),
                  Text(
                    recipe.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    '${entry.servings} servings  •  ${formatMinutes(recipe.totalMinutes)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Remove',
              onPressed: () => store.removeMealPlanEntry(entry.id),
              icon: Icon(Icons.close_rounded, size: 18, color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// TAB 3: GROCERY LIST
// ============================================================================
class _GroceryListTab extends StatefulWidget {
  const _GroceryListTab({required this.store});

  final CookbookStore store;

  @override
  State<_GroceryListTab> createState() => _GroceryListTabState();
}

class _GroceryListTabState extends State<_GroceryListTab> {
  final TextEditingController _customCtrl = TextEditingController();
  String _selectedAisle = 'Produce';

  @override
  void dispose() {
    _customCtrl.dispose();
    super.dispose();
  }

  Future<void> _addCustomItem() async {
    final text = _customCtrl.text.trim();
    if (text.isEmpty) return;
    await widget.store.addCustomGroceryItem(name: text, aisle: _selectedAisle);
    _customCtrl.clear();
  }

  Future<void> _shareList() async {
    final text = widget.store.groceriesToShareText();
    try {
      await SharePlus.instance.share(ShareParams(text: text));
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Grocery list copied to clipboard!')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final store = widget.store;
    final cardRadius = store.themeConfig.corners.cardRadius;
    final items = store.groceries;
    final checkedCount = items.where((g) => g.checked).length;
    final progress = items.isEmpty ? 0.0 : checkedCount / items.length;

    return SafeArea(
      child: ContentFrame(
        maxWidth: 780,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 48),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'MARKET RUN',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: cs.primary,
                              letterSpacing: 1.6,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text('Grocery List', style: Theme.of(context).textTheme.displayMedium),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: items.isEmpty ? null : _shareList,
                  icon: const Icon(Icons.ios_share_rounded, size: 17),
                  label: const Text('Share'),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Progress bar
            if (items.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(cardRadius),
                  border: Border.all(color: cs.outline),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Text(
                          '$checkedCount of ${items.length} gathered',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const Spacer(),
                        if (checkedCount > 0)
                          TextButton(
                            onPressed: store.clearCheckedGroceries,
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                            ),
                            child: const Text('Clear Checked'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 6,
                        backgroundColor: cs.surfaceContainerHigh,
                        valueColor: AlwaysStoppedAnimation(cs.secondary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Quick add custom item
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: cs.surfaceContainerLow,
                borderRadius: BorderRadius.circular(cardRadius),
                border: Border.all(color: cs.outline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _customCtrl,
                          onSubmitted: (_) => _addCustomItem(),
                          decoration: const InputDecoration(
                            hintText: 'Add item (e.g., sourdough loaf)',
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: _addCustomItem,
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        ),
                        child: const Text('Add'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: kGroceryAisles.map((aisle) {
                      final selected = _selectedAisle == aisle;
                      return Material(
                        color: selected ? cs.primary : cs.surfaceContainerLowest,
                        shape: StadiumBorder(
                          side: BorderSide(
                            color: selected ? cs.primary : cs.outline,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => setState(() => _selectedAisle = aisle),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                            child: Text(
                              aisle,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: selected ? Colors.white : cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Column(
                  children: [
                    Icon(Icons.shopping_basket_outlined, size: 48, color: cs.onSurfaceVariant),
                    const SizedBox(height: 10),
                    Text(
                      'Your grocery basket is empty.',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Add ingredients from any recipe or build from your Weekly Meal Plan.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              )
            else
              for (final aisle in kGroceryAisles) ...[
                if (items.any((g) => g.aisle == aisle)) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 6, bottom: 8),
                    child: Text(
                      aisle.toUpperCase(),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: cs.primary,
                            letterSpacing: 1.4,
                          ),
                    ),
                  ),
                  Material(
                    color: cs.surfaceContainerLowest,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(cardRadius),
                      side: BorderSide(color: cs.outline),
                    ),
                    child: Column(
                      children: [
                        for (final entry in items
                            .where((g) => g.aisle == aisle)
                            .toList()
                            .asMap()
                            .entries) ...[
                          if (entry.key > 0) const Divider(height: 1, indent: 50),
                          CheckboxListTile(
                            value: entry.value.checked,
                            activeColor: cs.secondary,
                            onChanged: (_) => store.toggleGroceryItem(entry.value.id),
                            title: Text(
                              entry.value.displayText,
                              style: TextStyle(
                                fontSize: 15,
                                color: entry.value.checked
                                    ? cs.onSurfaceVariant.withValues(alpha: 0.65)
                                    : cs.onSurface,
                                decoration: entry.value.checked
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            subtitle: entry.value.sources.isNotEmpty
                                ? Text(
                                    entry.value.sources.join(', '),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.bodySmall,
                                  )
                                : null,
                            secondary: IconButton(
                              onPressed: () => store.removeGroceryItem(entry.value.id),
                              icon: Icon(Icons.close_rounded,
                                  size: 17, color: cs.onSurfaceVariant),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ],
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// TAB 4: FAMILY CIRCLE & SHARING / IMPORT / EXPORT
// ============================================================================
class _FamilyHubTab extends StatelessWidget {
  const _FamilyHubTab({
    required this.store,
    required this.currentUser,
    required this.onOpenSettings,
    required this.onOpenRecipe,
    required this.onOpenCookbook,
  });

  final CookbookStore store;
  final UserAccount currentUser;
  final VoidCallback onOpenSettings;
  final ValueChanged<Recipe> onOpenRecipe;
  final ValueChanged<String> onOpenCookbook;

  void _showRenameDialog(BuildContext context) {
    final ctrl = TextEditingController(text: store.familyName);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Kitchen Name'),
        content: TextField(
          controller: ctrl,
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

  void _showImportDialog(BuildContext context) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Import Recipe or Cookbook'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Paste a Kin shareable recipe link (https://asialeann20.github.io/hearth/#recipe=...) or exported JSON backup.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                maxLines: 5,
                decoration: const InputDecoration(
                  hintText: 'Paste link or JSON here...',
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
              final count = await store.importFromText(ctrl.text);
              if (dialogContext.mounted) Navigator.pop(dialogContext);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      count > 0
                          ? 'Imported $count recipe${count == 1 ? '' : 's'} into your cookbook!'
                          : 'Could not read that link or JSON. Double-check the pasted text.',
                    ),
                  ),
                );
              }
            },
            child: const Text('Import'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final cardRadius = store.themeConfig.corners.cardRadius;
    final byContributor = store.recipesByContributor;
    final totalNotes = store.allRecipes.fold<int>(0, (acc, r) => acc + r.comments.length);
    final totalTwists = store.allRecipes.fold<int>(0, (acc, r) => acc + r.variations.length);
    final sharedBookCount = store.cookbooks.where((c) => c.memberIds.length > 1).length;

    return SafeArea(
      child: ContentFrame(
        maxWidth: 820,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 48),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'FAMILY CIRCLE',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: cs.primary,
                              letterSpacing: 1.6,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              store.familyName,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.displayMedium,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Rename Kitchen',
                            onPressed: () => _showRenameDialog(context),
                            icon: Icon(
                              Icons.edit_outlined,
                              size: 20,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  style: IconButton.styleFrom(
                    backgroundColor: cs.surfaceContainerLow,
                  ),
                  tooltip: 'Settings & Style',
                  onPressed: onOpenSettings,
                  icon: Icon(Icons.settings_outlined, color: cs.onSurfaceVariant),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Share cookbooks with invite codes, save links from anywhere, and keep every cook\'s dishes together.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),

            // Summary counters
            Row(
              children: [
                _metricCard(context, '${store.cookbooks.length}', 'Cookbooks', cardRadius),
                const SizedBox(width: 10),
                _metricCard(context, '${store.allRecipes.length}', 'Recipes', cardRadius),
                const SizedBox(width: 10),
                _metricCard(
                  context,
                  '${sharedBookCount > 0 ? byContributor.length : totalNotes + totalTwists}',
                  sharedBookCount > 0 ? 'Family Cooks' : 'Notes & Twists',
                  cardRadius,
                ),
              ],
            ),
            const SizedBox(height: 22),

            // Quick Family Actions
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => showCookbookEditorDialog(context, store),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('New Cookbook'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => showJoinByInviteDialog(context, store),
                    icon: const Icon(Icons.key_rounded, size: 17),
                    label: const Text('Join with Code'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // My Cookbooks Shelf Manager
            SectionHeader(
              title: 'My Cookbooks',
              subtitle: 'Private unless you share a cookbook invite code',
              trailing: TextButton.icon(
                onPressed: () => showSaveRecipeLinkSheet(context, store),
                icon: const Icon(Icons.bookmark_add_outlined, size: 17),
                label: const Text('Save Link'),
              ),
            ),
            const SizedBox(height: 10),
            if (store.cookbooks.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(cardRadius),
                  border: Border.all(color: cs.outline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'No cookbooks yet.',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Create your own family cookbook or tap Join with Code to open a shared book.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              )
            else
              for (final book in store.cookbooks)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Material(
                    color: cs.surfaceContainerLowest,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(cardRadius),
                      side: BorderSide(color: cs.outline),
                    ),
                    child: InkWell(
                      onTap: () => onOpenCookbook(book.id),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: Color(book.accentColorValue),
                                borderRadius: BorderRadius.circular(
                                  (cardRadius - 4).clamp(6, 16),
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                book.name.isNotEmpty ? book.name[0].toUpperCase() : 'K',
                                style: HearthTheme.serifDisplay(
                                  fontSize: 22,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          book.name,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context).textTheme.titleMedium,
                                        ),
                                      ),
                                      if (book.memberIds.length > 1) ...[
                                        const SizedBox(width: 6),
                                        TagPill(
                                          label: '${book.memberIds.length} members',
                                          compact: true,
                                          background: cs.secondaryContainer,
                                          foreground: cs.onSecondaryContainer,
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${store.recipeCountForCookbook(book.id)} recipe${store.recipeCountForCookbook(book.id) == 1 ? '' : 's'} • Code: ${book.inviteCode}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Invite Family',
                              icon: Icon(Icons.ios_share_rounded, size: 19, color: cs.primary),
                              onPressed: () => showInviteCodeSheet(context, store, book),
                            ),
                            PopupMenuButton<String>(
                              tooltip: 'Cookbook options',
                              icon: Icon(Icons.more_vert_rounded,
                                  size: 20, color: cs.onSurfaceVariant),
                              onSelected: (action) async {
                                if (action == 'open') {
                                  onOpenCookbook(book.id);
                                } else if (action == 'invite') {
                                  showInviteCodeSheet(context, store, book);
                                } else if (action == 'edit') {
                                  await showCookbookEditorDialog(context, store, existing: book);
                                } else if (action == 'export') {
                                  final json = store.exportCookbookJson(cookbookId: book.id);
                                  await Clipboard.setData(ClipboardData(text: json));
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Exported "${book.name}" JSON to clipboard!'),
                                      ),
                                    );
                                  }
                                } else if (action == 'leave') {
                                  await store.leaveCookbook(book.id);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('Left "${book.name}".')),
                                    );
                                  }
                                } else if (action == 'delete') {
                                  await showDeleteCookbookDialog(context, store, book);
                                }
                              },
                              itemBuilder: (_) {
                                final isOwner = book.isOwnedBy(currentUser.id);
                                return [
                                  const PopupMenuItem(
                                    value: 'open',
                                    child: ListTile(
                                      dense: true,
                                      leading: Icon(Icons.menu_book_outlined),
                                      title: Text('Open Cookbook'),
                                    ),
                                  ),
                                  const PopupMenuItem(
                                    value: 'invite',
                                    child: ListTile(
                                      dense: true,
                                      leading: Icon(Icons.key_rounded),
                                      title: Text('Invite Code & Share'),
                                    ),
                                  ),
                                  const PopupMenuItem(
                                    value: 'edit',
                                    child: ListTile(
                                      dense: true,
                                      leading: Icon(Icons.edit_outlined),
                                      title: Text('Rename / Change Color'),
                                    ),
                                  ),
                                  const PopupMenuItem(
                                    value: 'export',
                                    child: ListTile(
                                      dense: true,
                                      leading: Icon(Icons.upload_file_outlined),
                                      title: Text('Export This Cookbook (JSON)'),
                                    ),
                                  ),
                                  const PopupMenuDivider(),
                                  if (isOwner)
                                    const PopupMenuItem(
                                      value: 'delete',
                                      child: ListTile(
                                        dense: true,
                                        leading: Icon(Icons.delete_outline_rounded,
                                            color: HearthColors.errorRed),
                                        title: Text(
                                          'Delete Cookbook',
                                          style: TextStyle(color: HearthColors.errorRed),
                                        ),
                                      ),
                                    )
                                  else
                                    const PopupMenuItem(
                                      value: 'leave',
                                      child: ListTile(
                                        dense: true,
                                        leading: Icon(Icons.exit_to_app_rounded,
                                            color: HearthColors.errorRed),
                                        title: Text(
                                          'Leave Shared Cookbook',
                                          style: TextStyle(color: HearthColors.errorRed),
                                        ),
                                      ),
                                    ),
                                ];
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            const SizedBox(height: 18),

            // Share & Collect Recipes Card
            const SectionHeader(
              title: 'Collect & Share',
              subtitle: 'Drop links from social media or import recipes from family',
            ),
            const SizedBox(height: 12),
            Material(
              color: cs.surfaceContainerLowest,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(cardRadius),
                side: BorderSide(color: cs.outline),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: cs.primaryContainer,
                      child: Icon(Icons.bookmark_add_outlined, color: cs.primary),
                    ),
                    title: const Text('Save Recipe Link (TikTok / FB / Web)'),
                    subtitle: const Text('Save any food video or blog straight to Have To Try It'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => showSaveRecipeLinkSheet(context, store),
                  ),
                  const Divider(height: 1, indent: 68),
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: cs.secondaryContainer,
                      child: Icon(Icons.key_rounded, color: cs.secondary),
                    ),
                    title: const Text('Join Shared Cookbook with Code'),
                    subtitle: const Text('Enter a KIN-XXXX-XXXX invite code from family'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => showJoinByInviteDialog(context, store),
                  ),
                  const Divider(height: 1, indent: 68),
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: cs.surfaceContainerHigh,
                      child: Icon(Icons.download_rounded, color: cs.tertiary),
                    ),
                    title: const Text('Import Recipe Link or JSON'),
                    subtitle: const Text('Paste a Kin share link or cookbook backup'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _showImportDialog(context),
                  ),
                ],
              ),
            ),

            const EditorialDivider(verticalPadding: 24),

            // Contributors directory
            const SectionHeader(
              title: 'Family Cooks',
              subtitle: 'Every recipe preserved with the person who shared it',
            ),
            const SizedBox(height: 12),
            if (byContributor.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(cardRadius),
                  border: Border.all(color: cs.outline),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: cs.primaryContainer,
                      child: Icon(Icons.groups_2_outlined, color: cs.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Once recipes are added to your cookbooks, every family cook and their dishes will appear here.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              )
            else
              for (final entry in byContributor.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(cardRadius),
                      border: Border.all(color: cs.outline),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            ContributorAvatar(name: entry.key, radius: 20),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(entry.key, style: Theme.of(context).textTheme.titleMedium),
                                  Text(
                                    '${entry.value.length} recipe${entry.value.length == 1 ? '' : 's'} shared',
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: entry.value.map((r) {
                            return ActionChip(
                              label: Text(r.title),
                              onPressed: () => onOpenRecipe(r),
                            );
                          }).toList(),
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

  Widget _metricCard(BuildContext context, String value, String label, double cardRadius) {
    final cs = Theme.of(context).colorScheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: cs.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(cardRadius),
          border: Border.all(color: cs.outline),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontSize: 26,
                    color: cs.primary,
                  ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CookbookShelfPill extends StatelessWidget {
  const _CookbookShelfPill({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
    this.dotColor,
  });

  final String label;
  final bool selected;
  final Color color;
  final Color? dotColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: selected ? color : cs.surfaceContainerLowest,
      shape: StadiumBorder(
        side: BorderSide(color: selected ? color : cs.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (dotColor != null && !selected) ...[
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : cs.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
