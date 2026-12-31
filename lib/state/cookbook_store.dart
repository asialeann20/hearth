import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/recipe.dart';

enum JoinCookbookStatus { joined, alreadyMember, notFound, empty }

class JoinCookbookResult {
  const JoinCookbookResult({required this.status, this.cookbook});

  final JoinCookbookStatus status;
  final Cookbook? cookbook;
}

/// Multi-user, invite-code-scoped cookbook store.
///
/// Every new account begins completely empty (no pre-filled sample recipes or
/// cookbooks). Users only see cookbooks they own or have joined via an invite
/// code, and each account gets its own isolated meal plan and grocery list.
class CookbookStore extends ChangeNotifier {
  static const _cookbooksKey = 'kin_cookbooks_v2';
  static const _recipesKey = 'kin_recipes_v2';
  static const _activeCookbookPrefix = 'kin_active_cookbook_v2_';
  static const _mealPlanPrefix = 'kin_meal_plan_v2_';
  static const _groceriesPrefix = 'kin_groceries_v2_';
  static const _familyNamePrefix = 'kin_family_name_v2_';

  String _currentUserId = '';
  String _familyName = 'My Kitchen';

  // Shared repository backing all accounts on this device (until cloud sync is wired).
  List<Cookbook> _allCookbooks = [];
  List<Recipe> _allRecipes = [];

  // Per-user private state.
  String _activeCookbookId = kAllCookbooksId;
  List<MealPlanEntry> _mealPlan = [];
  List<GroceryItem> _groceries = [];
  bool _isLoaded = false;

  // Filters for the Cookbook screen
  String _searchQuery = '';
  String _selectedCategory = 'All';
  final Set<String> _selectedDietary = {};
  final Set<String> _selectedOccasions = {};
  bool _favoritesOnly = false;

  bool get isLoaded => _isLoaded;
  String get currentUserId => _currentUserId;
  String get familyName => _familyName;

  /// Cookbooks visible to the currently signed-in user.
  List<Cookbook> get cookbooks {
    if (_currentUserId.isEmpty) return const [];
    return List.unmodifiable(
      _allCookbooks.where((c) => c.isAccessibleBy(_currentUserId)),
    );
  }

  Set<String> get _accessibleCookbookIds => cookbooks.map((c) => c.id).toSet();

  String get activeCookbookId => _activeCookbookId;

  Cookbook? get activeCookbook =>
      _activeCookbookId == kAllCookbooksId ? null : cookbookById(_activeCookbookId);

  String get activeCookbookLabel => activeCookbook?.name ?? 'All Cookbooks';

  /// Default cookbook ID assigned when adding a brand new recipe.
  String get defaultTargetCookbookId {
    final active = activeCookbook;
    if (active != null) return active.id;
    final accessible = cookbooks;
    return accessible.isNotEmpty ? accessible.first.id : '';
  }

  /// Recipes belonging to cookbooks the current user owns or has joined.
  List<Recipe> get allRecipes {
    final allowed = _accessibleCookbookIds;
    if (allowed.isEmpty) return const [];
    return List.unmodifiable(
      _allRecipes.where((r) => allowed.contains(r.cookbookId)),
    );
  }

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
    final allowed = _accessibleCookbookIds;
    if (!allowed.contains(id)) return null;
    for (final c in _allCookbooks) {
      if (c.id == id) return c;
    }
    return null;
  }

  List<Recipe> recipesInCookbook(String cookbookId) {
    if (!_accessibleCookbookIds.contains(cookbookId)) return const [];
    return _allRecipes.where((r) => r.cookbookId == cookbookId).toList();
  }

  int recipeCountForCookbook(String cookbookId) {
    if (!_accessibleCookbookIds.contains(cookbookId)) return 0;
    return _allRecipes.where((r) => r.cookbookId == cookbookId).length;
  }

  List<Recipe> get _scopedRecipes {
    final accessible = allRecipes;
    if (_activeCookbookId == kAllCookbooksId) return accessible;
    return accessible.where((r) => r.cookbookId == _activeCookbookId).toList();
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
    for (final r in allRecipes) {
      map.putIfAbsent(r.contributor, () => []).add(r);
    }
    return map;
  }

  int get uncheckedGroceryCount => _groceries.where((g) => !g.checked).length;

  Recipe? findById(String id) {
    final allowed = _accessibleCookbookIds;
    for (final r in _allRecipes) {
      if (r.id == id && allowed.contains(r.cookbookId)) return r;
    }
    return null;
  }

  String _makeId(String prefix) =>
      '$prefix-${DateTime.now().microsecondsSinceEpoch}-${_allCookbooks.length + _allRecipes.length + _groceries.length + _mealPlan.length}';

  /// Loads shared cookbooks/recipes plus per-user private state for [userId].
  /// New users always start completely empty.
  Future<void> load({String userId = '', String? defaultKitchenName}) async {
    _currentUserId = userId;
    _searchQuery = '';
    _selectedCategory = 'All';
    _selectedDietary.clear();
    _selectedOccasions.clear();
    _favoritesOnly = false;

    try {
      final prefs = await SharedPreferences.getInstance();

      final cookbooksJson = prefs.getString(_cookbooksKey);
      if (cookbooksJson != null && cookbooksJson.isNotEmpty) {
        final decoded = jsonDecode(cookbooksJson);
        if (decoded is List) {
          _allCookbooks = decoded
              .whereType<Map<String, dynamic>>()
              .map(Cookbook.fromJson)
              .toList();
        }
      } else {
        _allCookbooks = [];
      }

      final recipesJson = prefs.getString(_recipesKey);
      if (recipesJson != null && recipesJson.isNotEmpty) {
        final decoded = jsonDecode(recipesJson);
        if (decoded is List) {
          _allRecipes = decoded
              .whereType<Map<String, dynamic>>()
              .map(Recipe.fromJson)
              .toList();
        }
      } else {
        _allRecipes = [];
      }

      if (_currentUserId.isNotEmpty) {
        _familyName = prefs.getString('$_familyNamePrefix$_currentUserId') ??
            ((defaultKitchenName?.trim().isNotEmpty ?? false)
                ? "${defaultKitchenName!.trim()}'s Kitchen"
                : 'My Kitchen');

        final allowed = _accessibleCookbookIds;
        final storedActive = prefs.getString('$_activeCookbookPrefix$_currentUserId');
        if (storedActive == kAllCookbooksId ||
            (storedActive != null && allowed.contains(storedActive))) {
          _activeCookbookId = storedActive!;
        } else {
          _activeCookbookId = kAllCookbooksId;
        }

        final planJson = prefs.getString('$_mealPlanPrefix$_currentUserId');
        if (planJson != null && planJson.isNotEmpty) {
          final decoded = jsonDecode(planJson);
          if (decoded is List) {
            _mealPlan = decoded
                .whereType<Map<String, dynamic>>()
                .map(MealPlanEntry.fromJson)
                .toList();
          } else {
            _mealPlan = [];
          }
        } else {
          _mealPlan = [];
        }

        final grocJson = prefs.getString('$_groceriesPrefix$_currentUserId');
        if (grocJson != null && grocJson.isNotEmpty) {
          final decoded = jsonDecode(grocJson);
          if (decoded is List) {
            _groceries = decoded
                .whereType<Map<String, dynamic>>()
                .map(GroceryItem.fromJson)
                .toList();
          } else {
            _groceries = [];
          }
        } else {
          _groceries = [];
        }
      } else {
        _activeCookbookId = kAllCookbooksId;
        _mealPlan = [];
        _groceries = [];
      }
    } catch (_) {
      _allCookbooks = [];
      _allRecipes = [];
      _activeCookbookId = kAllCookbooksId;
      _mealPlan = [];
      _groceries = [];
    }

    _isLoaded = true;
    notifyListeners();
  }

  /// Clears in-memory user-scoped view when signing out (does not erase saved data).
  void clearActiveSession() {
    _currentUserId = '';
    _activeCookbookId = kAllCookbooksId;
    _mealPlan = [];
    _groceries = [];
    _searchQuery = '';
    _selectedCategory = 'All';
    _selectedDietary.clear();
    _selectedOccasions.clear();
    _favoritesOnly = false;
    notifyListeners();
  }

  Future<void> _persistAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _cookbooksKey,
      jsonEncode(_allCookbooks.map((c) => c.toJson()).toList()),
    );
    await prefs.setString(
      _recipesKey,
      jsonEncode(_allRecipes.map((r) => r.toJson()).toList()),
    );
    if (_currentUserId.isNotEmpty) {
      await prefs.setString('$_familyNamePrefix$_currentUserId', _familyName);
      await prefs.setString('$_activeCookbookPrefix$_currentUserId', _activeCookbookId);
      await prefs.setString(
        '$_mealPlanPrefix$_currentUserId',
        jsonEncode(_mealPlan.map((m) => m.toJson()).toList()),
      );
      await prefs.setString(
        '$_groceriesPrefix$_currentUserId',
        jsonEncode(_groceries.map((g) => g.toJson()).toList()),
      );
    }
  }

  String _generateUniqueInviteCode() {
    var code = generateInviteCode();
    while (_allCookbooks.any((c) => normalizeInviteCode(c.inviteCode) == code)) {
      code = generateInviteCode();
    }
    return code;
  }

  /// Extracts a normalized invite code from either raw text (`KIN-XXXX-XXXX`)
  /// or an invite URL (`https://asialeann20.github.io/hearth/#invite=KIN-XXXX-XXXX`).
  static String extractInviteCode(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final idx = trimmed.indexOf('#invite=');
    if (idx != -1) {
      return normalizeInviteCode(
        trimmed.substring(idx + '#invite='.length).split('&').first,
      );
    }
    final qIdx = trimmed.indexOf('invite=');
    if (qIdx != -1) {
      return normalizeInviteCode(
        trimmed.substring(qIdx + 'invite='.length).split('&').first,
      );
    }
    return normalizeInviteCode(trimmed);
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
      ownerId: _currentUserId,
      memberIds: _currentUserId.isNotEmpty ? [_currentUserId] : const [],
      inviteCode: _generateUniqueInviteCode(),
      createdAt: DateTime.now(),
    );
    _allCookbooks.add(created);
    if (cookbooks.length == 1) {
      _activeCookbookId = created.id;
    }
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
    final idx = _allCookbooks.indexWhere((c) => c.id == id);
    if (idx == -1 || !_accessibleCookbookIds.contains(id)) return;
    final current = _allCookbooks[idx];
    final nextName = (name?.trim().isNotEmpty ?? false) ? name!.trim() : current.name;
    _allCookbooks[idx] = current.copyWith(
      name: nextName,
      description: description != null ? description.trim() : current.description,
      accentColorValue: accentColorValue ?? current.accentColorValue,
    );
    notifyListeners();
    await _persistAll();
  }

  Future<String?> regenerateInviteCode(String cookbookId) async {
    final idx = _allCookbooks.indexWhere((c) => c.id == cookbookId);
    if (idx == -1 || !_accessibleCookbookIds.contains(cookbookId)) return null;
    final freshCode = _generateUniqueInviteCode();
    _allCookbooks[idx] = _allCookbooks[idx].copyWith(inviteCode: freshCode);
    notifyListeners();
    await _persistAll();
    return freshCode;
  }

  /// Joins a shared cookbook using an invite code or `#invite=...` URL.
  Future<JoinCookbookResult> joinCookbookByInviteCode(String rawInput) async {
    final code = extractInviteCode(rawInput);
    if (code.isEmpty) {
      return const JoinCookbookResult(status: JoinCookbookStatus.empty);
    }

    final idx = _allCookbooks.indexWhere(
      (c) => normalizeInviteCode(c.inviteCode) == code,
    );
    if (idx == -1) {
      return const JoinCookbookResult(status: JoinCookbookStatus.notFound);
    }

    final book = _allCookbooks[idx];
    if (book.isAccessibleBy(_currentUserId)) {
      _activeCookbookId = book.id;
      notifyListeners();
      await _persistAll();
      return JoinCookbookResult(
        status: JoinCookbookStatus.alreadyMember,
        cookbook: book,
      );
    }

    final updatedMembers = [...book.memberIds, _currentUserId];
    final updated = book.copyWith(memberIds: updatedMembers);
    _allCookbooks[idx] = updated;
    _activeCookbookId = updated.id;
    notifyListeners();
    await _persistAll();
    return JoinCookbookResult(status: JoinCookbookStatus.joined, cookbook: updated);
  }

  /// Leaves a shared cookbook without deleting it for the owner or other members.
  Future<bool> leaveCookbook(String cookbookId) async {
    final idx = _allCookbooks.indexWhere((c) => c.id == cookbookId);
    if (idx == -1) return false;
    final book = _allCookbooks[idx];
    if (book.isOwnedBy(_currentUserId)) return false;

    final remaining = book.memberIds.where((id) => id != _currentUserId).toList();
    _allCookbooks[idx] = book.copyWith(memberIds: remaining);
    if (_activeCookbookId == cookbookId) {
      _activeCookbookId = kAllCookbooksId;
    }
    final removedRecipeIds =
        _allRecipes.where((r) => r.cookbookId == cookbookId).map((r) => r.id).toSet();
    _mealPlan.removeWhere((m) => removedRecipeIds.contains(m.recipeId));
    notifyListeners();
    await _persistAll();
    return true;
  }

  /// Deletes a cookbook owned by the current user.
  /// If [moveRecipesToId] is supplied, recipes move there; otherwise they are removed.
  Future<bool> deleteCookbook(String id, {String? moveRecipesToId}) async {
    final idx = _allCookbooks.indexWhere((c) => c.id == id);
    if (idx == -1 || !_accessibleCookbookIds.contains(id)) return false;

    if (moveRecipesToId != null &&
        moveRecipesToId != id &&
        cookbookById(moveRecipesToId) != null) {
      _allRecipes = _allRecipes
          .map((r) => r.cookbookId == id ? r.copyWith(cookbookId: moveRecipesToId) : r)
          .toList();
    } else {
      final removedRecipeIds =
          _allRecipes.where((r) => r.cookbookId == id).map((r) => r.id).toSet();
      _allRecipes.removeWhere((r) => r.cookbookId == id);
      _mealPlan.removeWhere((m) => removedRecipeIds.contains(m.recipeId));
    }

    _allCookbooks.removeAt(idx);
    if (_activeCookbookId == id) {
      _activeCookbookId = kAllCookbooksId;
    }
    notifyListeners();
    await _persistAll();
    return true;
  }

  Future<void> moveRecipeToCookbook(String recipeId, String targetCookbookId) async {
    if (cookbookById(targetCookbookId) == null) return;
    final idx = _allRecipes.indexWhere((r) => r.id == recipeId);
    if (idx == -1) return;
    _allRecipes[idx] = _allRecipes[idx].copyWith(cookbookId: targetCookbookId);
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
    _allRecipes.insert(0, copy);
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
    final idx = _allRecipes.indexWhere((r) => r.id == recipeId);
    if (idx == -1 || !_accessibleCookbookIds.contains(_allRecipes[idx].cookbookId)) return;
    _allRecipes[idx] = _allRecipes[idx].copyWith(isFavorite: !_allRecipes[idx].isFavorite);
    notifyListeners();
    await _persistAll();
  }

  Future<Recipe> saveRecipe(Recipe recipe) async {
    String targetCookbookId = recipe.cookbookId;
    if (targetCookbookId.isEmpty || !_accessibleCookbookIds.contains(targetCookbookId)) {
      if (cookbooks.isEmpty) {
        final created = await createCookbook(
          name: _familyName,
          description: 'Home-cooked family recipes.',
        );
        targetCookbookId = created.id;
      } else {
        targetCookbookId = defaultTargetCookbookId;
      }
    }

    final idx = _allRecipes.indexWhere((r) => r.id == recipe.id);
    final saved = recipe.copyWith(
      id: recipe.id.isEmpty ? _makeId('rec') : recipe.id,
      cookbookId: targetCookbookId,
    );
    if (idx == -1) {
      _allRecipes.insert(0, saved);
    } else {
      _allRecipes[idx] = saved;
    }
    notifyListeners();
    await _persistAll();
    return saved;
  }

  Future<void> deleteRecipe(String recipeId) async {
    _allRecipes.removeWhere((r) => r.id == recipeId);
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
    final idx = _allRecipes.indexWhere((r) => r.id == recipeId);
    if (idx == -1) return;
    final comment = FamilyComment(
      id: _makeId('c'),
      author: author.trim().isEmpty ? 'Family Member' : author.trim(),
      text: text.trim(),
      rating: rating.clamp(1, 5),
      createdAt: DateTime.now(),
    );
    final updated = [comment, ..._allRecipes[idx].comments];
    _allRecipes[idx] = _allRecipes[idx].copyWith(comments: updated);
    notifyListeners();
    await _persistAll();
  }

  Future<void> addVariation({
    required String recipeId,
    required String author,
    required String label,
    required String note,
  }) async {
    final idx = _allRecipes.indexWhere((r) => r.id == recipeId);
    if (idx == -1) return;
    final variation = VariationNote(
      id: _makeId('v'),
      author: author.trim().isEmpty ? 'Family Member' : author.trim(),
      label: label.trim().isEmpty ? 'Family Twist' : label.trim(),
      note: note.trim(),
      createdAt: DateTime.now(),
    );
    final updated = [variation, ..._allRecipes[idx].variations];
    _allRecipes[idx] = _allRecipes[idx].copyWith(variations: updated);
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
      final subset = recipesInCookbook(cookbookId);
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
      'cookbooks': cookbooks.map((c) => c.toJson()).toList(),
      'recipes': allRecipes.map((r) => r.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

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
              final existingMine = cookbookById(book.id);
              if (existingMine != null) {
                cookbookIdMap[book.id] = existingMine.id;
              } else {
                final fresh = book.copyWith(
                  id: _makeId('cb'),
                  ownerId: _currentUserId,
                  memberIds: _currentUserId.isNotEmpty ? [_currentUserId] : const [],
                  inviteCode: _generateUniqueInviteCode(),
                );
                _allCookbooks.add(fresh);
                cookbookIdMap[book.id] = fresh.id;
              }
            }
          }

          if (cookbooks.isEmpty) {
            await createCookbook(
              name: decoded['familyName']?.toString() ?? _familyName,
              description: 'Imported family recipes.',
            );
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
            _allRecipes.insert(0, fresh);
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
      String targetBookId = defaultTargetCookbookId;
      if (targetBookId.isEmpty) {
        final created = await createCookbook(name: _familyName);
        targetBookId = created.id;
      }
      final exists = _allRecipes.any((r) => r.id == single.id);
      final toInsert = single.copyWith(
        id: exists || single.id.isEmpty ? _makeId('imp') : single.id,
        cookbookId: targetBookId,
      );
      _allRecipes.insert(0, toInsert);
      notifyListeners();
      await _persistAll();
      return 1;
    }

    return 0;
  }
}
