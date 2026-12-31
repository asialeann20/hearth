import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/seed_recipes.dart';
import '../models/recipe.dart';

class CookbookStore extends ChangeNotifier {
  static const _cookbooksKey = 'hearth_cookbooks_v1';
  static const _activeCookbookKey = 'hearth_active_cookbook_v1';
  static const _recipesKey = 'hearth_recipes_v1';
  static const _mealPlanKey = 'hearth_meal_plan_v1';
  static const _groceriesKey = 'hearth_groceries_v1';
  static const _familyNameKey = 'hearth_family_name_v1';

  List<Cookbook> _cookbooks = [];
  String _activeCookbookId = kAllCookbooksId;
  List<Recipe> _recipes = [];
  List<MealPlanEntry> _mealPlan = [];
  List<GroceryItem> _groceries = [];
  String _familyName = 'Our Family Table';
  bool _isLoaded = false;

  // Filters for the Cookbook screen
  String _searchQuery = '';
  String _selectedCategory = 'All';
  final Set<String> _selectedDietary = {};
  final Set<String> _selectedOccasions = {};
  bool _favoritesOnly = false;

  bool get isLoaded => _isLoaded;
  String get familyName => _familyName;
  List<Cookbook> get cookbooks => List.unmodifiable(_cookbooks);
  String get activeCookbookId => _activeCookbookId;
  Cookbook? get activeCookbook =>
      _activeCookbookId == kAllCookbooksId ? null : cookbookById(_activeCookbookId);
  String get activeCookbookLabel =>
      activeCookbook?.name ?? 'All Cookbooks';

  /// Default cookbook ID assigned when adding a brand new recipe.
  String get defaultTargetCookbookId {
    final active = activeCookbook;
    if (active != null) return active.id;
    return _cookbooks.isNotEmpty ? _cookbooks.first.id : kDefaultCookbookId;
  }

  List<Recipe> get allRecipes => List.unmodifiable(_recipes);
  List<MealPlanEntry> get mealPlan => List.unmodifiable(_mealPlan);
  List<GroceryItem> get groceries => List.unmodifiable(_groceries);

  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;
  Set<String> get selectedDietary => Set.unmodifiable(_selectedDietary);
  Set<String> get selectedOccasions => Set.unmodifiable(_selectedOccasions);
  bool get favoritesOnly => _favoritesOnly;

  int get activeFilterCount =>
      (_selectedCategory != 'All' ? 1 : 0) +
      _selectedDietary.length +
      _selectedOccasions.length +
      (_favoritesOnly ? 1 : 0);

  Cookbook? cookbookById(String id) {
    for (final c in _cookbooks) {
      if (c.id == id) return c;
    }
    return null;
  }

  List<Recipe> recipesInCookbook(String cookbookId) =>
      _recipes.where((r) => r.cookbookId == cookbookId).toList();

  int recipeCountForCookbook(String cookbookId) =>
      _recipes.where((r) => r.cookbookId == cookbookId).length;

  List<Recipe> get _scopedRecipes {
    if (_activeCookbookId == kAllCookbooksId) return _recipes;
    return _recipes.where((r) => r.cookbookId == _activeCookbookId).toList();
  }

  List<Recipe> get filteredRecipes {
    final q = _searchQuery.trim().toLowerCase();
    return _scopedRecipes.where((r) {
      if (_favoritesOnly && !r.isFavorite) return false;
      if (_selectedCategory != 'All' && r.category != _selectedCategory) return false;
      if (_selectedDietary.isNotEmpty &&
          !_selectedDietary.every((tag) => r.dietaryTags.contains(tag))) {
        return false;
      }
      if (_selectedOccasions.isNotEmpty &&
          !_selectedOccasions.any((tag) => r.occasionTags.contains(tag))) {
        return false;
      }
      if (q.isNotEmpty) {
        final inTitle = r.title.toLowerCase().contains(q);
        final inSubtitle = r.subtitle.toLowerCase().contains(q);
        final inContributor = r.contributor.toLowerCase().contains(q);
        final inStory = r.story.toLowerCase().contains(q);
        final inCategory = r.category.toLowerCase().contains(q);
        final inOccasion = r.occasionTags.any((t) => t.toLowerCase().contains(q));
        final inIngredients = r.ingredients.any((i) => i.name.toLowerCase().contains(q));
        final cookbookName = cookbookById(r.cookbookId)?.name.toLowerCase() ?? '';
        final inCookbook = cookbookName.contains(q);
        if (!(inTitle ||
            inSubtitle ||
            inContributor ||
            inStory ||
            inCategory ||
            inOccasion ||
            inIngredients ||
            inCookbook)) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  /// Featured heirloom recipe shown at the top of the Cookbook home view.
  Recipe? get featuredRecipe {
    final scope = _scopedRecipes;
    if (scope.isEmpty) return null;
    final favorites = scope.where((r) => r.isFavorite).toList();
    if (favorites.isNotEmpty) return favorites.first;
    return scope.first;
  }

  Map<String, List<Recipe>> get recipesByContributor {
    final map = <String, List<Recipe>>{};
    for (final r in _recipes) {
      map.putIfAbsent(r.contributor, () => []).add(r);
    }
    return map;
  }

  int get uncheckedGroceryCount => _groceries.where((g) => !g.checked).length;

  Recipe? findById(String id) {
    for (final r in _recipes) {
      if (r.id == id) return r;
    }
    return null;
  }

  String _makeId(String prefix) =>
      '$prefix-${DateTime.now().microsecondsSinceEpoch}-${_cookbooks.length + _recipes.length + _groceries.length + _mealPlan.length}';

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _familyName = prefs.getString(_familyNameKey) ?? 'Our Family Table';

      final cookbooksJson = prefs.getString(_cookbooksKey);
      if (cookbooksJson != null && cookbooksJson.isNotEmpty) {
        final decoded = jsonDecode(cookbooksJson);
        if (decoded is List) {
          _cookbooks = decoded
              .whereType<Map<String, dynamic>>()
              .map(Cookbook.fromJson)
              .toList();
        }
      }

      final recipesJson = prefs.getString(_recipesKey);
      if (recipesJson != null && recipesJson.isNotEmpty) {
        final decoded = jsonDecode(recipesJson);
        if (decoded is List) {
          _recipes = decoded
              .whereType<Map<String, dynamic>>()
              .map(Recipe.fromJson)
              .toList();
        }
      }

      if (_recipes.isEmpty && _cookbooks.isEmpty) {
        _cookbooks = buildSeedCookbooks();
        _activeCookbookId = kAllCookbooksId;
        _recipes = buildSeedRecipes();
        _mealPlan = buildSeedMealPlan();
        _groceries = buildSeedGroceries();
        await _persistAll();
      } else {
        // Migrate existing single-cookbook users seamlessly.
        if (_cookbooks.isEmpty) {
          _cookbooks = [
            Cookbook(
              id: kDefaultCookbookId,
              name: _familyName,
              description: 'All saved family recipes.',
              accentColorValue: kCookbookAccentColors.first,
              createdAt: DateTime.now(),
            ),
          ];
        }
        final validIds = _cookbooks.map((c) => c.id).toSet();
        final fallbackId = _cookbooks.first.id;
        _recipes = _recipes
            .map((r) => validIds.contains(r.cookbookId) ? r : r.copyWith(cookbookId: fallbackId))
            .toList();

        final storedActive = prefs.getString(_activeCookbookKey);
        if (storedActive == kAllCookbooksId ||
            (storedActive != null && validIds.contains(storedActive))) {
          _activeCookbookId = storedActive!;
        } else {
          _activeCookbookId = kAllCookbooksId;
        }

        final planJson = prefs.getString(_mealPlanKey);
        if (planJson != null && planJson.isNotEmpty) {
          final decoded = jsonDecode(planJson);
          if (decoded is List) {
            _mealPlan = decoded
                .whereType<Map<String, dynamic>>()
                .map(MealPlanEntry.fromJson)
                .toList();
          }
        }
        final grocJson = prefs.getString(_groceriesKey);
        if (grocJson != null && grocJson.isNotEmpty) {
          final decoded = jsonDecode(grocJson);
          if (decoded is List) {
            _groceries = decoded
                .whereType<Map<String, dynamic>>()
                .map(GroceryItem.fromJson)
                .toList();
          }
        }
      }
    } catch (_) {
      _cookbooks = buildSeedCookbooks();
      _activeCookbookId = kAllCookbooksId;
      _recipes = buildSeedRecipes();
      _mealPlan = buildSeedMealPlan();
      _groceries = buildSeedGroceries();
    }
    _isLoaded = true;
    notifyListeners();
  }

  Future<void> _persistAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_familyNameKey, _familyName);
    await prefs.setString(_activeCookbookKey, _activeCookbookId);
    await prefs.setString(
      _cookbooksKey,
      jsonEncode(_cookbooks.map((c) => c.toJson()).toList()),
    );
    await prefs.setString(
      _recipesKey,
      jsonEncode(_recipes.map((r) => r.toJson()).toList()),
    );
    await prefs.setString(
      _mealPlanKey,
      jsonEncode(_mealPlan.map((m) => m.toJson()).toList()),
    );
    await prefs.setString(
      _groceriesKey,
      jsonEncode(_groceries.map((g) => g.toJson()).toList()),
    );
  }

  // --- Cookbooks management ---
  Future<void> setFamilyName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    _familyName = trimmed;
    notifyListeners();
    await _persistAll();
  }

  Future<void> setActiveCookbook(String cookbookId) async {
    if (cookbookId != kAllCookbooksId && cookbookById(cookbookId) == null) return;
    _activeCookbookId = cookbookId;
    notifyListeners();
    await _persistAll();
  }

  Future<Cookbook> createCookbook({
    required String name,
    String description = '',
    int accentColorValue = 0xFFB54D32,
  }) async {
    final trimmed = name.trim().isEmpty ? 'New Cookbook' : name.trim();
    final created = Cookbook(
      id: _makeId('cb'),
      name: trimmed,
      description: description.trim(),
      accentColorValue: accentColorValue,
      createdAt: DateTime.now(),
    );
    _cookbooks.add(created);
    notifyListeners();
    await _persistAll();
    return created;
  }

  Future<void> updateCookbook(
    String id, {
    String? name,
    String? description,
    int? accentColorValue,
  }) async {
    final idx = _cookbooks.indexWhere((c) => c.id == id);
    if (idx == -1) return;
    final current = _cookbooks[idx];
    final nextName = (name?.trim().isNotEmpty ?? false) ? name!.trim() : current.name;
    _cookbooks[idx] = current.copyWith(
      name: nextName,
      description: description != null ? description.trim() : current.description,
      accentColorValue: accentColorValue ?? current.accentColorValue,
    );
    notifyListeners();
    await _persistAll();
  }

  /// Deletes a cookbook. Keeps at least one cookbook in the library.
  /// If [moveRecipesToId] is supplied, recipes move there; otherwise they are removed.
  Future<bool> deleteCookbook(String id, {String? moveRecipesToId}) async {
    if (_cookbooks.length <= 1) return false;
    final exists = _cookbooks.any((c) => c.id == id);
    if (!exists) return false;

    if (moveRecipesToId != null &&
        moveRecipesToId != id &&
        cookbookById(moveRecipesToId) != null) {
      _recipes = _recipes
          .map((r) => r.cookbookId == id ? r.copyWith(cookbookId: moveRecipesToId) : r)
          .toList();
    } else {
      final removedRecipeIds =
          _recipes.where((r) => r.cookbookId == id).map((r) => r.id).toSet();
      _recipes.removeWhere((r) => r.cookbookId == id);
      _mealPlan.removeWhere((m) => removedRecipeIds.contains(m.recipeId));
    }

    _cookbooks.removeWhere((c) => c.id == id);
    if (_activeCookbookId == id) {
      _activeCookbookId = kAllCookbooksId;
    }
    notifyListeners();
    await _persistAll();
    return true;
  }

  Future<void> moveRecipeToCookbook(String recipeId, String targetCookbookId) async {
    if (cookbookById(targetCookbookId) == null) return;
    final idx = _recipes.indexWhere((r) => r.id == recipeId);
    if (idx == -1) return;
    _recipes[idx] = _recipes[idx].copyWith(cookbookId: targetCookbookId);
    notifyListeners();
    await _persistAll();
  }

  Future<Recipe?> duplicateRecipeToCookbook(String recipeId, String targetCookbookId) async {
    if (cookbookById(targetCookbookId) == null) return null;
    final original = findById(recipeId);
    if (original == null) return null;
    final copy = original.copyWith(
      id: _makeId('rec'),
      cookbookId: targetCookbookId,
      createdAt: DateTime.now(),
    );
    _recipes.insert(0, copy);
    notifyListeners();
    await _persistAll();
    return copy;
  }

  // --- Filters ---
  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void toggleDietary(String tag) {
    if (_selectedDietary.contains(tag)) {
      _selectedDietary.remove(tag);
    } else {
      _selectedDietary.add(tag);
    }
    notifyListeners();
  }

  void toggleOccasion(String tag) {
    if (_selectedOccasions.contains(tag)) {
      _selectedOccasions.remove(tag);
    } else {
      _selectedOccasions.add(tag);
    }
    notifyListeners();
  }

  void toggleFavoritesOnly() {
    _favoritesOnly = !_favoritesOnly;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _selectedCategory = 'All';
    _selectedDietary.clear();
    _selectedOccasions.clear();
    _favoritesOnly = false;
    notifyListeners();
  }

  // --- Recipe CRUD ---
  Future<void> toggleFavorite(String recipeId) async {
    final idx = _recipes.indexWhere((r) => r.id == recipeId);
    if (idx == -1) return;
    _recipes[idx] = _recipes[idx].copyWith(isFavorite: !_recipes[idx].isFavorite);
    notifyListeners();
    await _persistAll();
  }

  Future<Recipe> saveRecipe(Recipe recipe) async {
    final idx = _recipes.indexWhere((r) => r.id == recipe.id);
    final saved = recipe.id.isEmpty ? recipe.copyWith(id: _makeId('rec')) : recipe;
    if (idx == -1) {
      _recipes.insert(0, saved);
    } else {
      _recipes[idx] = saved;
    }
    notifyListeners();
    await _persistAll();
    return saved;
  }

  Future<void> deleteRecipe(String recipeId) async {
    _recipes.removeWhere((r) => r.id == recipeId);
    _mealPlan.removeWhere((m) => m.recipeId == recipeId);
    notifyListeners();
    await _persistAll();
  }

  Future<void> addComment({
    required String recipeId,
    required String author,
    required String text,
    required int rating,
  }) async {
    final idx = _recipes.indexWhere((r) => r.id == recipeId);
    if (idx == -1) return;
    final comment = FamilyComment(
      id: _makeId('c'),
      author: author.trim().isEmpty ? 'Family Member' : author.trim(),
      text: text.trim(),
      rating: rating.clamp(1, 5),
      createdAt: DateTime.now(),
    );
    final updated = [comment, ..._recipes[idx].comments];
    _recipes[idx] = _recipes[idx].copyWith(comments: updated);
    notifyListeners();
    await _persistAll();
  }

  Future<void> addVariation({
    required String recipeId,
    required String author,
    required String label,
    required String note,
  }) async {
    final idx = _recipes.indexWhere((r) => r.id == recipeId);
    if (idx == -1) return;
    final variation = VariationNote(
      id: _makeId('v'),
      author: author.trim().isEmpty ? 'Family Member' : author.trim(),
      label: label.trim().isEmpty ? 'Family Twist' : label.trim(),
      note: note.trim(),
      createdAt: DateTime.now(),
    );
    final updated = [variation, ..._recipes[idx].variations];
    _recipes[idx] = _recipes[idx].copyWith(variations: updated);
    notifyListeners();
    await _persistAll();
  }

  // --- Meal Planner ---
  List<MealPlanEntry> entriesForDay(int dayIndex) {
    final order = {for (var i = 0; i < kMealSlots.length; i++) kMealSlots[i]: i};
    final list = _mealPlan.where((m) => m.dayIndex == dayIndex).toList();
    list.sort((a, b) => (order[a.slot] ?? 9).compareTo(order[b.slot] ?? 9));
    return list;
  }

  Future<void> addMealPlanEntry({
    required int dayIndex,
    required String slot,
    required String recipeId,
    required int servings,
  }) async {
    final entry = MealPlanEntry(
      id: _makeId('mp'),
      dayIndex: dayIndex.clamp(0, 6),
      slot: slot,
      recipeId: recipeId,
      servings: servings.clamp(1, 100),
    );
    _mealPlan.add(entry);
    notifyListeners();
    await _persistAll();
  }

  Future<void> updateMealPlanServings(String entryId, int servings) async {
    final idx = _mealPlan.indexWhere((m) => m.id == entryId);
    if (idx == -1) return;
    _mealPlan[idx] = _mealPlan[idx].copyWith(servings: servings.clamp(1, 100));
    notifyListeners();
    await _persistAll();
  }

  Future<void> removeMealPlanEntry(String entryId) async {
    _mealPlan.removeWhere((m) => m.id == entryId);
    notifyListeners();
    await _persistAll();
  }

  Future<void> clearMealPlan() async {
    _mealPlan.clear();
    notifyListeners();
    await _persistAll();
  }

  // --- Grocery List ---
  /// Merges ingredients from a recipe (scaled to [servings]) into the grocery list.
  Future<int> addIngredientsToGroceries(
    Recipe recipe, {
    int? servings,
    Set<String>? onlyIngredientIds,
  }) async {
    final targetServings = servings ?? recipe.baseServings;
    final scale = targetServings / recipe.baseServings;
    int added = 0;

    for (final ing in recipe.ingredients) {
      if (onlyIngredientIds != null && !onlyIngredientIds.contains(ing.id)) {
        continue;
      }
      _mergeGroceryItem(
        name: ing.name,
        quantity: ing.quantity != null ? ing.quantity! * scale : null,
        unit: ing.unit,
        aisle: ing.aisle,
        sourceTitle: recipe.title,
      );
      added++;
    }

    notifyListeners();
    await _persistAll();
    return added;
  }

  /// Generates/merges groceries for every recipe in the current weekly meal plan.
  Future<int> generateGroceriesFromMealPlan() async {
    int count = 0;
    for (final entry in _mealPlan) {
      final recipe = findById(entry.recipeId);
      if (recipe == null) continue;
      final scale = entry.servings / recipe.baseServings;
      for (final ing in recipe.ingredients) {
        if (ing.optional) continue;
        _mergeGroceryItem(
          name: ing.name,
          quantity: ing.quantity != null ? ing.quantity! * scale : null,
          unit: ing.unit,
          aisle: ing.aisle,
          sourceTitle: recipe.title,
        );
        count++;
      }
    }
    notifyListeners();
    await _persistAll();
    return count;
  }

  void _mergeGroceryItem({
    required String name,
    double? quantity,
    required String unit,
    required String aisle,
    required String sourceTitle,
  }) {
    final normName = name.trim().toLowerCase();
    final normUnit = unit.trim().toLowerCase();
    final existingIdx = _groceries.indexWhere(
      (g) =>
          g.name.trim().toLowerCase() == normName &&
          g.unit.trim().toLowerCase() == normUnit,
    );

    if (existingIdx != -1) {
      final existing = _groceries[existingIdx];
      final combinedQty = (existing.quantity != null && quantity != null)
          ? existing.quantity! + quantity
          : (existing.quantity ?? quantity);
      final sources = existing.sources.contains(sourceTitle)
          ? existing.sources
          : [...existing.sources, sourceTitle];
      _groceries[existingIdx] = existing.copyWith(
        quantity: combinedQty,
        checked: false,
        sources: sources,
      );
    } else {
      _groceries.add(
        GroceryItem(
          id: _makeId('g'),
          name: name.trim(),
          quantity: quantity,
          unit: unit.trim(),
          aisle: kGroceryAisles.contains(aisle) ? aisle : 'Other',
          sources: sourceTitle.isNotEmpty ? [sourceTitle] : const [],
        ),
      );
    }
  }

  Future<void> addCustomGroceryItem({
    required String name,
    String aisle = 'Other',
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    _groceries.insert(
      0,
      GroceryItem(
        id: _makeId('g'),
        name: trimmed,
        aisle: kGroceryAisles.contains(aisle) ? aisle : 'Other',
        sources: const ['Added manually'],
      ),
    );
    notifyListeners();
    await _persistAll();
  }

  Future<void> toggleGroceryItem(String id) async {
    final idx = _groceries.indexWhere((g) => g.id == id);
    if (idx == -1) return;
    _groceries[idx] = _groceries[idx].copyWith(checked: !_groceries[idx].checked);
    notifyListeners();
    await _persistAll();
  }

  Future<void> removeGroceryItem(String id) async {
    _groceries.removeWhere((g) => g.id == id);
    notifyListeners();
    await _persistAll();
  }

  Future<void> clearCheckedGroceries() async {
    _groceries.removeWhere((g) => g.checked);
    notifyListeners();
    await _persistAll();
  }

  String groceriesToShareText() {
    if (_groceries.isEmpty) return 'Your Kin grocery list is empty.';
    final b = StringBuffer();
    b.writeln('Kin — $_familyName Grocery List');
    b.writeln();
    for (final aisle in kGroceryAisles) {
      final items = _groceries.where((g) => g.aisle == aisle).toList();
      if (items.isEmpty) continue;
      b.writeln(aisle.toUpperCase());
      for (final item in items) {
        b.writeln('${item.checked ? '[x]' : '[ ]'} ${item.displayText}');
      }
      b.writeln();
    }
    return b.toString().trim();
  }

  // --- Export / Import ---
  String exportCookbookJson({String? cookbookId}) {
    if (cookbookId != null) {
      final cb = cookbookById(cookbookId);
      final subset = _recipes.where((r) => r.cookbookId == cookbookId).toList();
      final payload = {
        'app': 'kin',
        'version': 2,
        'familyName': _familyName,
        'exportedAt': DateTime.now().toIso8601String(),
        if (cb != null) 'cookbooks': [cb.toJson()],
        'recipes': subset.map((r) => r.toJson()).toList(),
      };
      return const JsonEncoder.withIndent('  ').convert(payload);
    }

    final payload = {
      'app': 'kin',
      'version': 2,
      'familyName': _familyName,
      'exportedAt': DateTime.now().toIso8601String(),
      'cookbooks': _cookbooks.map((c) => c.toJson()).toList(),
      'recipes': _recipes.map((r) => r.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Imports a multi-cookbook export, single cookbook JSON, single recipe JSON, or shareable link.
  Future<int> importFromText(String raw) async {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 0;

    // 1. Try multi-cookbook or full cookbook JSON
    if (trimmed.startsWith('{')) {
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map<String, dynamic> && decoded['recipes'] is List) {
          final cookbookIdMap = <String, String>{};
          if (decoded['cookbooks'] is List) {
            final incomingBooks = (decoded['cookbooks'] as List)
                .whereType<Map<String, dynamic>>()
                .map(Cookbook.fromJson)
                .toList();
            for (final book in incomingBooks) {
              final existing = cookbookById(book.id);
              if (existing != null) {
                cookbookIdMap[book.id] = existing.id;
              } else {
                final freshId = book.id.isEmpty ? _makeId('cb') : book.id;
                _cookbooks.add(book.copyWith(id: freshId));
                cookbookIdMap[book.id] = freshId;
              }
            }
          }

          final list = (decoded['recipes'] as List)
              .whereType<Map<String, dynamic>>()
              .map(Recipe.fromJson)
              .toList();
          int imported = 0;
          final fallbackBookId = defaultTargetCookbookId;
          for (final recipe in list) {
            final mappedBookId = cookbookIdMap[recipe.cookbookId] ??
                (cookbookById(recipe.cookbookId) != null
                    ? recipe.cookbookId
                    : fallbackBookId);
            final fresh = recipe.copyWith(
              id: recipe.id.isEmpty || findById(recipe.id) != null
                  ? _makeId('imp')
                  : recipe.id,
              cookbookId: mappedBookId,
            );
            _recipes.insert(0, fresh);
            imported++;
          }
          if (imported > 0) {
            notifyListeners();
            await _persistAll();
          }
          return imported;
        }
      } catch (_) {}
    }

    // 2. Try single recipe JSON or shareable URL/token
    final single = Recipe.tryDecodeSharedPayload(trimmed);
    if (single != null) {
      final exists = _recipes.any((r) => r.id == single.id);
      final targetBookId = defaultTargetCookbookId;
      final toInsert = single.copyWith(
        id: exists || single.id.isEmpty ? _makeId('imp') : single.id,
        cookbookId: targetBookId,
      );
      _recipes.insert(0, toInsert);
      notifyListeners();
      await _persistAll();
      return 1;
    }

    return 0;
  }

  Future<void> restoreSampleCookbook() async {
    _cookbooks = buildSeedCookbooks();
    _activeCookbookId = kAllCookbooksId;
    _recipes = buildSeedRecipes();
    _mealPlan = buildSeedMealPlan();
    _groceries = buildSeedGroceries();
    notifyListeners();
    await _persistAll();
  }
}
