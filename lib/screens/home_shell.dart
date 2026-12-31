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
    final primaryColor = Theme.of(context).colorScheme.primary;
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
          ),
          _MealPlannerTab(
            store: widget.store,
            onOpenRecipe: _openRecipe,
          ),
          _GroceryListTab(store: widget.store),
          _FamilyHubTab(
            store: widget.store,
            currentUser: widget.currentUser,
            onSignOut: widget.onSignOut,
            onDeleteAccount: widget.onDeleteAccount,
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
                              color: HearthColors.espresso,
                            ),
                          ),
                        ],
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
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: HearthColors.divider)),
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
                    backgroundColor: HearthColors.terracotta,
                    label: Text('$groceryBadgeCount'),
                    child: const Icon(Icons.shopping_basket_outlined),
                  ),
                  selectedIcon: Badge(
                    isLabelVisible: groceryBadgeCount > 0,
                    backgroundColor: HearthColors.terracotta,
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
  });

  final CookbookStore store;
  final ValueChanged<Recipe> onOpenRecipe;
  final VoidCallback onAddRecipe;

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
                          color: HearthColors.divider,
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
                              color: selected ? Colors.white : HearthColors.walnut,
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
                              color: selected ? Colors.white : HearthColors.walnut,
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
    final store = widget.store;
    final recipes = store.filteredRecipes;
    final featured = store.featuredRecipe;
    final showFeatured = featured != null &&
        store.searchQuery.trim().isEmpty &&
        store.activeFilterCount == 0;

    if (store.cookbooks.isEmpty) {
      return SafeArea(
        child: ContentFrame(
          maxWidth: 680,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: HearthColors.parchment,
                      shape: BoxShape.circle,
                      border: Border.all(color: HearthColors.divider),
                    ),
                    child: const Icon(
                      Icons.menu_book_outlined,
                      size: 34,
                      color: HearthColors.terracotta,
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
                          color: HearthColors.walnut,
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
                                      color: HearthColors.terracotta,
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
                                      const Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        color: HearthColors.walnut,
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
                            backgroundColor: HearthColors.parchment,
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
                          icon: const Icon(
                            Icons.bookmark_add_outlined,
                            color: HearthColors.walnut,
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton.filledTonal(
                          style: IconButton.styleFrom(
                            backgroundColor: store.favoritesOnly
                                ? HearthColors.terracottaTint
                                : HearthColors.parchment,
                          ),
                          tooltip: 'Show Favorites Only',
                          onPressed: store.toggleFavoritesOnly,
                          icon: Icon(
                            store.favoritesOnly
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color: store.favoritesOnly
                                ? HearthColors.terracotta
                                : HearthColors.walnut,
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
                          color: HearthColors.terracotta,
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
                          color: HearthColors.parchment,
                          shape: const StadiumBorder(
                            side: BorderSide(color: HearthColors.divider),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () async {
                              final created = await showCookbookEditorDialog(context, store);
                              if (created != null) {
                                await store.setActiveCookbook(created.id);
                              }
                            },
                            child: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.add_rounded,
                                      size: 15, color: HearthColors.terracottaDark),
                                  SizedBox(width: 4),
                                  Text(
                                    'New Cookbook',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: HearthColors.terracottaDark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Material(
                          color: HearthColors.sageTint,
                          shape: StadiumBorder(
                            side: BorderSide(color: HearthColors.sage.withValues(alpha: 0.3)),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => showJoinByInviteDialog(context, store),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.key_rounded, size: 14, color: HearthColors.sage),
                                  SizedBox(width: 4),
                                  Text(
                                    'Join Code',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF2D3C2C),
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
                              prefixIcon: const Icon(
                                Icons.search_rounded,
                                color: HearthColors.taupe,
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
                          backgroundColor: HearthColors.terracotta,
                          label: Text(
                            '${store.selectedDietary.length + store.selectedOccasions.length}',
                          ),
                          child: OutlinedButton(
                            onPressed: _openFilterSheet,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.all(14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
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
                            color: selected ? Colors.white : HearthColors.walnut,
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
                      const Icon(Icons.menu_book_outlined,
                          size: 48, color: HearthColors.taupe),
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
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                sliver: SliverLayoutBuilder(
                  builder: (context, constraints) {
                    final crossCount = constraints.crossAxisExtent >= 860
                        ? 3
                        : constraints.crossAxisExtent >= 520
                            ? 2
                            : 1;
                    return SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossCount,
                        mainAxisSpacing: 16,
                        crossAxisSpacing: 16,
                        childAspectRatio: crossCount == 1 ? 1.02 : 0.78,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final recipe = recipes[index];
                          return _RecipeCardTile(
                            recipe: recipe,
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
    required this.onTap,
    required this.onFavorite,
  });

  final Recipe recipe;
  final VoidCallback onTap;
  final VoidCallback onFavorite;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 680;
    return Material(
      color: HearthColors.cardCream,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: HearthColors.divider),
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
                              background: HearthColors.cardCream.withValues(alpha: 0.94),
                              foreground: HearthColors.terracottaDark,
                            ),
                          ),
                          Positioned(
                            top: 10,
                            right: 10,
                            child: Material(
                              color: HearthColors.cardCream.withValues(alpha: 0.92),
                              shape: const CircleBorder(),
                              child: IconButton(
                                visualDensity: VisualDensity.compact,
                                onPressed: onFavorite,
                                icon: Icon(
                                  recipe.isFavorite
                                      ? Icons.favorite_rounded
                                      : Icons.favorite_border_rounded,
                                  color: HearthColors.terracotta,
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (!hideKicker) ...[
          TagPill(
            label: 'FEATURED HEIRLOOM',
            background: HearthColors.terracottaTint,
            foreground: HearthColors.terracottaDark,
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
            style: HearthTheme.storyStyle(fontSize: 13.5, color: HearthColors.walnut),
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
            const Icon(Icons.schedule_rounded, size: 14, color: HearthColors.taupe),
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
    required this.onTap,
    required this.onToggleFavorite,
  });

  final Recipe recipe;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: HearthColors.cardCream,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: HearthColors.divider),
            boxShadow: HearthTheme.softShadow,
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 6,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    RecipePhoto(imageAsset: recipe.imageAsset, title: recipe.title),
                    Positioned(
                      top: 10,
                      left: 10,
                      child: TagPill(
                        label: recipe.category,
                        background: HearthColors.cardCream.withValues(alpha: 0.92),
                        foreground: HearthColors.espresso,
                        compact: true,
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Material(
                        color: HearthColors.cardCream.withValues(alpha: 0.92),
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: onToggleFavorite,
                          child: Padding(
                            padding: const EdgeInsets.all(7),
                            child: Icon(
                              recipe.isFavorite
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              size: 18,
                              color: recipe.isFavorite
                                  ? HearthColors.terracotta
                                  : HearthColors.walnut,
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
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        recipe.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 17.5),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        recipe.attributionLine,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: HearthColors.terracottaDark,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          const Icon(Icons.schedule_rounded, size: 14, color: HearthColors.taupe),
                          const SizedBox(width: 4),
                          Text(
                            formatMinutes(recipe.totalMinutes),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(width: 10),
                          if (recipe.comments.isNotEmpty) ...[
                            const Icon(Icons.star_rounded,
                                size: 15, color: HearthColors.antiqueGold),
                            const SizedBox(width: 2),
                            Text(
                              recipe.averageRating.toStringAsFixed(1),
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ],
                          const Spacer(),
                          if (recipe.dietaryTags.isNotEmpty)
                            TagPill(
                              label: recipe.dietaryTags.first,
                              background: HearthColors.sageTint,
                              foreground: const Color(0xFF334232),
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
    return SafeArea(
      child: ContentFrame(
        maxWidth: 860,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 40),
          children: [
            Text(
              'SHARED TABLE',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: HearthColors.terracotta,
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
    final entries = store.entriesForDay(dayIndex);
    final isSunday = dayIndex == 6;

    return Container(
      decoration: BoxDecoration(
        color: isSunday ? HearthColors.goldTint.withValues(alpha: 0.45) : HearthColors.cardCream,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isSunday
              ? HearthColors.antiqueGold.withValues(alpha: 0.45)
              : HearthColors.divider,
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
                style: HearthTheme.serifDisplay(fontSize: 19),
              ),
              if (isSunday) ...[
                const SizedBox(width: 8),
                const TagPill(
                  label: 'Family Dinner',
                  background: HearthColors.goldTint,
                  foreground: Color(0xFF815C1C),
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
    final recipe = store.findById(entry.recipeId);
    if (recipe == null) return const SizedBox.shrink();

    return InkWell(
      onTap: () => onOpenRecipe(recipe),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: HearthColors.cardCream,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: HearthColors.divider),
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
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: HearthColors.terracotta,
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
              icon: const Icon(Icons.close_rounded, size: 18, color: HearthColors.taupe),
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
    final store = widget.store;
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
                              color: HearthColors.terracotta,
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
                  color: HearthColors.cardCream,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: HearthColors.divider),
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
                        backgroundColor: HearthColors.warmSand,
                        valueColor: const AlwaysStoppedAnimation(HearthColors.sage),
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
                color: HearthColors.parchment.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: HearthColors.divider),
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
                        color: selected ? HearthColors.terracotta : HearthColors.cardCream,
                        shape: StadiumBorder(
                          side: BorderSide(
                            color: selected ? HearthColors.terracotta : HearthColors.divider,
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
                                color: selected ? Colors.white : HearthColors.walnut,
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
                    const Icon(Icons.shopping_basket_outlined,
                        size: 48, color: HearthColors.taupe),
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
                            color: HearthColors.terracottaDark,
                            letterSpacing: 1.4,
                          ),
                    ),
                  ),
                  Material(
                    color: HearthColors.cardCream,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: const BorderSide(color: HearthColors.divider),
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
                            activeColor: HearthColors.sage,
                            onChanged: (_) => store.toggleGroceryItem(entry.value.id),
                            title: Text(
                              entry.value.displayText,
                              style: TextStyle(
                                fontSize: 15,
                                color: entry.value.checked
                                    ? HearthColors.taupe
                                    : HearthColors.espresso,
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
                              icon: const Icon(Icons.close_rounded,
                                  size: 17, color: HearthColors.taupe),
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
    required this.onSignOut,
    this.onDeleteAccount,
    required this.onOpenRecipe,
    required this.onOpenCookbook,
  });

  final CookbookStore store;
  final UserAccount currentUser;
  final Future<void> Function() onSignOut;
  final Future<String?> Function()? onDeleteAccount;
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
    final byContributor = store.recipesByContributor;
    final totalNotes = store.allRecipes.fold<int>(0, (acc, r) => acc + r.comments.length);
    final totalTwists = store.allRecipes.fold<int>(0, (acc, r) => acc + r.variations.length);

    return SafeArea(
      child: ContentFrame(
        maxWidth: 820,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 48),
          children: [
            Text(
              'HEIRLOOM ARCHIVE',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: HearthColors.terracotta,
                    letterSpacing: 1.6,
                  ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Text(store.familyName, style: Theme.of(context).textTheme.displayMedium),
                ),
                IconButton(
                  tooltip: 'Rename Kitchen',
                  onPressed: () => _showRenameDialog(context),
                  icon: const Icon(Icons.edit_outlined, color: HearthColors.walnut),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Signed-in account card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: HearthColors.cardCream,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: HearthColors.divider),
              ),
              child: Row(
                children: [
                  ContributorAvatar(name: currentUser.displayName, radius: 22),
                  const SizedBox(width: 12),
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
                              background: HearthColors.parchment,
                              foreground: HearthColors.walnut,
                            ),
                          ],
                        ),
                        Text(
                          currentUser.email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: onSignOut,
                    icon: const Icon(Icons.logout_rounded, size: 16),
                    label: const Text('Sign Out'),
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Summary counters
            Row(
              children: [
                _metricCard('${store.cookbooks.length}', 'Cookbooks'),
                const SizedBox(width: 10),
                _metricCard('${store.allRecipes.length}', 'Recipes'),
                const SizedBox(width: 10),
                _metricCard('${totalNotes + totalTwists}', 'Notes & Twists'),
              ],
            ),
            const SizedBox(height: 22),

            // My Cookbooks Shelf Manager
            SectionHeader(
              title: 'My Cookbooks',
              subtitle: 'Private unless you share a cookbook invite code',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton.icon(
                    onPressed: () => showJoinByInviteDialog(context, store),
                    icon: const Icon(Icons.key_rounded, size: 16),
                    label: const Text('Join'),
                  ),
                  TextButton.icon(
                    onPressed: () => showCookbookEditorDialog(context, store),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('New'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            if (store.cookbooks.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: HearthColors.parchment.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: HearthColors.divider),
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
                      'Create your own family cookbook or tap Join to enter a shared invite code.',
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
                    color: HearthColors.cardCream,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: const BorderSide(color: HearthColors.divider),
                    ),
                    child: InkWell(
                      onTap: () => onOpenCookbook(book.id),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: Color(book.accentColorValue),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                book.name.isNotEmpty ? book.name[0].toUpperCase() : 'K',
                                style: HearthTheme.serifDisplay(
                                  fontSize: 21,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    book.name,
                                    style: Theme.of(context).textTheme.titleMedium,
                                  ),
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
                              icon: const Icon(Icons.key_rounded,
                                  size: 19, color: HearthColors.terracotta),
                              onPressed: () => showInviteCodeSheet(context, store, book),
                            ),
                            PopupMenuButton<String>(
                              tooltip: 'Cookbook options',
                              icon: const Icon(Icons.more_vert_rounded,
                                  size: 20, color: HearthColors.taupe),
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
            const SizedBox(height: 16),

            // Share & Backup Card
            SectionHeader(
              title: 'Share & Back Up',
              subtitle: 'Import or export your cookbooks as portable links or JSON',
            ),
            const SizedBox(height: 12),
            Material(
              color: HearthColors.cardCream,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: const BorderSide(color: HearthColors.divider),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                      child: Icon(
                        Icons.bookmark_add_outlined,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    title: const Text('Save Recipe Link (TikTok / FB / Web)'),
                    subtitle: const Text('Drop any food link straight into Have To Try It'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => showSaveRecipeLinkSheet(context, store),
                  ),
                  const Divider(height: 1, indent: 68),
                  ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: HearthColors.goldTint,
                      child: Icon(Icons.key_rounded, color: HearthColors.antiqueGold),
                    ),
                    title: const Text('Join Shared Cookbook with Code'),
                    subtitle: const Text('Enter a KIN-XXXX-XXXX invite code from family'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => showJoinByInviteDialog(context, store),
                  ),
                  const Divider(height: 1, indent: 68),
                  ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: HearthColors.terracottaTint,
                      child: Icon(Icons.download_rounded, color: HearthColors.terracotta),
                    ),
                    title: const Text('Import Recipe Link or JSON'),
                    subtitle: const Text('Paste a link from a family member or a cookbook backup'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _showImportDialog(context),
                  ),
                  const Divider(height: 1, indent: 68),
                  ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: HearthColors.sageTint,
                      child: Icon(Icons.upload_file_rounded, color: HearthColors.sage),
                    ),
                    title: const Text('Export All My Cookbooks (JSON)'),
                    subtitle: const Text('Copy all recipes, stories, notes & twists to save or share'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () async {
                      final json = store.exportCookbookJson();
                      await Clipboard.setData(ClipboardData(text: json));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Exported ${store.allRecipes.length} recipes as JSON to clipboard!',
                            ),
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),

            const EditorialDivider(verticalPadding: 24),

            // Personal Theme Colors Picker
            const SectionHeader(
              title: 'App Colors',
              subtitle: 'Personalize Kin with your favorite palette',
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: HearthColors.cardCream,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: HearthColors.divider),
              ),
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                children: KinPalettes.all.map((palette) {
                  final selected = store.themePaletteId == palette.id;
                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => store.setThemePalette(palette.id),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: selected ? palette.primaryTint : HearthColors.linen,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected ? palette.primary : HearthColors.divider,
                          width: selected ? 1.8 : 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: palette.primary,
                              shape: BoxShape.circle,
                            ),
                            child: selected
                                ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
                                : null,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            palette.name,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                              color: selected ? palette.primaryDark : HearthColors.espresso,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 20),

            // Privacy & Account Card (App Store Guideline 5.1.1(v))
            const SectionHeader(
              title: 'Privacy & Account',
              subtitle: 'Your cookbooks stay private unless you share an invite code',
            ),
            const SizedBox(height: 12),
            Material(
              color: HearthColors.cardCream,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: const BorderSide(color: HearthColors.divider),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                      child: Icon(
                        Icons.verified_user_outlined,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    title: const Text('Privacy Policy'),
                    subtitle: const Text('asialeann20.github.io/hearth/privacy.html'),
                    trailing: const Icon(Icons.copy_rounded, size: 18),
                    onTap: () async {
                      await Clipboard.setData(
                        const ClipboardData(text: 'https://asialeann20.github.io/hearth/privacy.html'),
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
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFF9E5E2),
                        child: Icon(Icons.delete_forever_outlined, color: HearthColors.errorRed),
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
                          }
                        }
                      },
                    ),
                  ],
                ],
              ),
            ),

            const EditorialDivider(verticalPadding: 24),

            // Contributors directory
            SectionHeader(
              title: 'Family Cooks',
              subtitle: 'Every recipe preserved with the person who shared it',
            ),
            const SizedBox(height: 12),
            for (final entry in byContributor.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  padding: const EdgeInsets.all(14),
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

  Widget _metricCard(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: HearthColors.cardCream,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: HearthColors.divider),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: HearthTheme.serifDisplay(
                fontSize: 26,
                color: HearthColors.terracotta,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: HearthColors.walnut,
                fontWeight: FontWeight.w500,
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
    return Material(
      color: selected ? color : HearthColors.cardCream,
      shape: StadiumBorder(
        side: BorderSide(color: selected ? color : HearthColors.divider),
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
                  color: selected ? Colors.white : HearthColors.espresso,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
