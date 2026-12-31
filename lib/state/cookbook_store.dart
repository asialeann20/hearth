import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/recipe.dart';
import '../services/recipe_import_service.dart';
import '../theme/hearth_theme.dart';

enum JoinCookbookStatus { joined, alreadyMember, notFound, empty }

class JoinCookbookResult {
  const JoinCookbookResult({required this.status, this.cookbook});

  final JoinCookbookStatus status;
  final Cookbook? cookbook;
}

/// Multi-user, invite-code-scoped cookbook store.
///
/// When [useCloud] is `true`, cookbooks, recipes (under
/// `cookbooks/{bookId}/recipes`), invite codes (`invites/{code}`), and private
/// per-user meal plans/groceries (`users/{uid}`) sync in real time with Cloud
/// Firestore. When `false` (default for unit tests), data stays in
/// `SharedPreferences`.
class CookbookStore extends ChangeNotifier {
  CookbookStore({this.useCloud = false, FirebaseFirestore? firestore})
      : _firestoreOverride = firestore;

  final bool useCloud;
  final FirebaseFirestore? _firestoreOverride;

  FirebaseFirestore get _db => _firestoreOverride ?? FirebaseFirestore.instance;

  static const _cookbooksKey = 'kin_cookbooks_v2';
  static const _recipesKey = 'kin_recipes_v2';
  static const _activeCookbookPrefix = 'kin_active_cookbook_v2_';
  static const _mealPlanPrefix = 'kin_meal_plan_v2_';
  static const _groceriesPrefix = 'kin_groceries_v2_';
  static const _familyNamePrefix = 'kin_family_name_v2_';
  static const _themePalettePrefix = 'kin_theme_palette_v1_';
  static const _customizationPrefix = 'kin_customization_v1_';

  String _currentUserId = '';
  String _familyName = 'My Kitchen';
  String _themePaletteId = 'terracotta';
  String _paperStyleId = 'linen';
  String _fontStyleId = 'heirloom';
  String _cornerStyleId = 'rounded';
  String _cookbookLayout = 'cards';

  // Local cache / in-memory store.
  List<Cookbook> _allCookbooks = [];
  List<Recipe> _allRecipes = [];
  final Map<String, List<Recipe>> _cloudRecipesByBook = {};

  // Firestore listeners.
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _booksSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _userSub;
  final Map<String, StreamSubscription<QuerySnapshot<Map<String, dynamic>>>> _recipeSubs = {};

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
  String get themePaletteId => _themePaletteId;
  String get paperStyleId => _paperStyleId;
  String get fontStyleId => _fontStyleId;
  String get cornerStyleId => _cornerStyleId;
  String get cookbookLayout => _cookbookLayout;

  KinThemeConfig get themeConfig => KinThemeConfig(
        paletteId: _themePaletteId,
        paperId: _paperStyleId,
        fontId: _fontStyleId,
        cornerId: _cornerStyleId,
        layoutMode: _cookbookLayout,
      );

  Future<void> setThemePalette(String paletteId) async {
    if (_themePaletteId == paletteId) return;
    _themePaletteId = paletteId;
    notifyListeners();
    await _persistUserPrivate();
  }

  Future<void> setPaperStyle(String paperId) async {
    if (_paperStyleId == paperId) return;
    _paperStyleId = paperId;
    notifyListeners();
    await _persistUserPrivate();
  }

  Future<void> setFontStyle(String fontId) async {
    if (_fontStyleId == fontId) return;
    _fontStyleId = fontId;
    notifyListeners();
    await _persistUserPrivate();
  }

  Future<void> setCornerStyle(String cornerId) async {
    if (_cornerStyleId == cornerId) return;
    _cornerStyleId = cornerId;
    notifyListeners();
    await _persistUserPrivate();
  }

  Future<void> setCookbookLayout(String layout) async {
    if (_cookbookLayout == layout) return;
    _cookbookLayout = layout;
    notifyListeners();
    await _persistUserPrivate();
  }

  Future<void> resetCustomization() async {
    _themePaletteId = 'terracotta';
    _paperStyleId = 'linen';
    _fontStyleId = 'heirloom';
    _cornerStyleId = 'rounded';
    _cookbookLayout = 'cards';
    notifyListeners();
    await _persistUserPrivate();
  }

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

  Future<void> _cancelCloudSubscriptions() async {
    await _booksSub?.cancel();
    _booksSub = null;
    await _userSub?.cancel();
    _userSub = null;
    for (final sub in _recipeSubs.values) {
      await sub.cancel();
    }
    _recipeSubs.clear();
    _cloudRecipesByBook.clear();
  }

  void _rebuildRecipesFromCloud() {
    final merged = <Recipe>[];
    for (final list in _cloudRecipesByBook.values) {
      merged.addAll(list);
    }
    merged.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _allRecipes = merged;
  }

  void _syncRecipeListeners(Set<String> activeIds) {
    // Cancel listeners for cookbooks the user no longer belongs to.
    final toRemove = _recipeSubs.keys.where((id) => !activeIds.contains(id)).toList();
    for (final id in toRemove) {
      _recipeSubs.remove(id)?.cancel();
      _cloudRecipesByBook.remove(id);
    }

    // Subscribe to any newly visible cookbooks.
    for (final bookId in activeIds) {
      if (_recipeSubs.containsKey(bookId)) continue;
      _recipeSubs[bookId] = _db
          .collection('cookbooks')
          .doc(bookId)
          .collection('recipes')
          .snapshots()
          .listen((snap) {
        _cloudRecipesByBook[bookId] = snap.docs
            .map((d) => Recipe.fromJson({...d.data(), 'id': d.id, 'cookbookId': bookId}))
            .toList();
        _rebuildRecipesFromCloud();
        notifyListeners();
      }, onError: (_) {
        // Ignore transient permission churn while leaving/deleting a book.
      });
    }
  }

  /// Loads shared cookbooks/recipes plus per-user private state for [userId].
  /// New users always start completely empty.
  Future<void> load({String userId = '', String? defaultKitchenName}) async {
    await _cancelCloudSubscriptions();
    _currentUserId = userId;
    _searchQuery = '';
    _selectedCategory = 'All';
    _selectedDietary.clear();
    _selectedOccasions.clear();
    _favoritesOnly = false;
    _allCookbooks = [];
    _allRecipes = [];
    _mealPlan = [];
    _groceries = [];
    _activeCookbookId = kAllCookbooksId;
    _themePaletteId = 'terracotta';
    _paperStyleId = 'linen';
    _fontStyleId = 'heirloom';
    _cornerStyleId = 'rounded';
    _cookbookLayout = 'cards';

    final fallbackKitchen = (defaultKitchenName?.trim().isNotEmpty ?? false)
        ? "${defaultKitchenName!.trim()}'s Kitchen"
        : 'My Kitchen';
    _familyName = fallbackKitchen;

    if (useCloud && _currentUserId.isNotEmpty) {
      await _loadFromFirestore(fallbackKitchen);
      _isLoaded = true;
      notifyListeners();
      return;
    }

    await _loadFromLocalPrefs(fallbackKitchen);
    _isLoaded = true;
    notifyListeners();
  }

  Future<void> _loadFromFirestore(String fallbackKitchen) async {
    try {
      final userRef = _db.collection('users').doc(_currentUserId);
      final userDoc = await userRef.get();
      if (userDoc.exists && userDoc.data() != null) {
        _applyUserDoc(userDoc.data()!, fallbackKitchen);
      } else {
        await userRef.set({
          'familyName': fallbackKitchen,
          'themePaletteId': _themePaletteId,
          'paperStyleId': _paperStyleId,
          'fontStyleId': _fontStyleId,
          'cornerStyleId': _cornerStyleId,
          'cookbookLayout': _cookbookLayout,
          'activeCookbookId': kAllCookbooksId,
          'mealPlan': const [],
          'groceries': const [],
          'updatedAt': DateTime.now().toIso8601String(),
        });
      }

      _userSub = userRef.snapshots().listen((snap) {
        if (snap.exists && snap.data() != null) {
          _applyUserDoc(snap.data()!, fallbackKitchen);
          notifyListeners();
        }
      }, onError: (_) {});

      final booksQuery = _db
          .collection('cookbooks')
          .where('memberIds', arrayContains: _currentUserId);

      final initialBooks = await booksQuery.get();
      _allCookbooks = initialBooks.docs
          .map((d) => Cookbook.fromJson({...d.data(), 'id': d.id}))
          .toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

      final bookIds = _allCookbooks.map((c) => c.id).toSet();
      if (_activeCookbookId != kAllCookbooksId && !bookIds.contains(_activeCookbookId)) {
        _activeCookbookId = kAllCookbooksId;
      }

      // Fetch initial recipes for every accessible cookbook before dismissing splash.
      for (final bookId in bookIds) {
        final rSnap = await _db
            .collection('cookbooks')
            .doc(bookId)
            .collection('recipes')
            .get();
        _cloudRecipesByBook[bookId] = rSnap.docs
            .map((d) => Recipe.fromJson({...d.data(), 'id': d.id, 'cookbookId': bookId}))
            .toList();
      }
      _rebuildRecipesFromCloud();
      _syncRecipeListeners(bookIds);

      _booksSub = booksQuery.snapshots().listen((snap) {
        _allCookbooks = snap.docs
            .map((d) => Cookbook.fromJson({...d.data(), 'id': d.id}))
            .toList()
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
        final ids = _allCookbooks.map((c) => c.id).toSet();
        if (_activeCookbookId != kAllCookbooksId && !ids.contains(_activeCookbookId)) {
          _activeCookbookId = kAllCookbooksId;
        }
        _syncRecipeListeners(ids);
        _rebuildRecipesFromCloud();
        notifyListeners();
      }, onError: (_) {});
    } catch (_) {
      // If Firestore rules aren't pasted yet, start blank without crashing.
      _allCookbooks = [];
      _allRecipes = [];
    }
  }

  void _applyUserDoc(Map<String, dynamic> data, String fallbackKitchen) {
    final name = data['familyName']?.toString().trim() ?? '';
    _familyName = name.isNotEmpty ? name : fallbackKitchen;
    final palette = data['themePaletteId']?.toString().trim() ?? '';
    if (palette.isNotEmpty) _themePaletteId = palette;
    final paper = data['paperStyleId']?.toString().trim() ?? '';
    if (paper.isNotEmpty) _paperStyleId = paper;
    final font = data['fontStyleId']?.toString().trim() ?? '';
    if (font.isNotEmpty) _fontStyleId = font;
    final corner = data['cornerStyleId']?.toString().trim() ?? '';
    if (corner.isNotEmpty) _cornerStyleId = corner;
    final layout = data['cookbookLayout']?.toString().trim() ?? '';
    if (layout.isNotEmpty) _cookbookLayout = layout;
    final active = data['activeCookbookId']?.toString() ?? kAllCookbooksId;
    _activeCookbookId = active;
    _mealPlan = (data['mealPlan'] as List?)
            ?.whereType<Map<String, dynamic>>()
            .map(MealPlanEntry.fromJson)
            .toList() ??
        [];
    _groceries = (data['groceries'] as List?)
            ?.whereType<Map<String, dynamic>>()
            .map(GroceryItem.fromJson)
            .toList() ??
        [];
  }

  Future<void> _loadFromLocalPrefs(String fallbackKitchen) async {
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
      }

      if (_currentUserId.isNotEmpty) {
        _familyName = prefs.getString('$_familyNamePrefix$_currentUserId') ?? fallbackKitchen;
        _themePaletteId = prefs.getString('$_themePalettePrefix$_currentUserId') ?? 'terracotta';
        final customJson = prefs.getString('$_customizationPrefix$_currentUserId');
        if (customJson != null && customJson.isNotEmpty) {
          final decoded = jsonDecode(customJson);
          if (decoded is Map<String, dynamic>) {
            final p = decoded['paperStyleId']?.toString().trim() ?? '';
            final f = decoded['fontStyleId']?.toString().trim() ?? '';
            final c = decoded['cornerStyleId']?.toString().trim() ?? '';
            final l = decoded['cookbookLayout']?.toString().trim() ?? '';
            if (p.isNotEmpty) _paperStyleId = p;
            if (f.isNotEmpty) _fontStyleId = f;
            if (c.isNotEmpty) _cornerStyleId = c;
            if (l.isNotEmpty) _cookbookLayout = l;
          }
        }
        final allowed = _accessibleCookbookIds;
        final storedActive = prefs.getString('$_activeCookbookPrefix$_currentUserId');
        if (storedActive == kAllCookbooksId ||
            (storedActive != null && allowed.contains(storedActive))) {
          _activeCookbookId = storedActive!;
        }

        final planJson = prefs.getString('$_mealPlanPrefix$_currentUserId');
        if (planJson != null && planJson.isNotEmpty) {
          final decoded = jsonDecode(planJson);
          if (decoded is List) {
            _mealPlan = decoded
                .whereType<Map<String, dynamic>>()
                .map(MealPlanEntry.fromJson)
                .toList();
          }
        }

        final grocJson = prefs.getString('$_groceriesPrefix$_currentUserId');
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
      _allCookbooks = [];
      _allRecipes = [];
      _mealPlan = [];
      _groceries = [];
    }
  }

  /// Clears in-memory user-scoped view when signing out (does not erase saved data).
  Future<void> clearActiveSession() async {
    await _cancelCloudSubscriptions();
    _currentUserId = '';
    _allCookbooks = [];
    _allRecipes = [];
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

  Future<void> _persistUserPrivate() async {
    if (useCloud && _currentUserId.isNotEmpty) {
      try {
        await _db.collection('users').doc(_currentUserId).set({
          'familyName': _familyName,
          'themePaletteId': _themePaletteId,
          'paperStyleId': _paperStyleId,
          'fontStyleId': _fontStyleId,
          'cornerStyleId': _cornerStyleId,
          'cookbookLayout': _cookbookLayout,
          'activeCookbookId': _activeCookbookId,
          'mealPlan': _mealPlan.map((m) => m.toJson()).toList(),
          'groceries': _groceries.map((g) => g.toJson()).toList(),
          'updatedAt': DateTime.now().toIso8601String(),
        });
      } catch (_) {}
      return;
    }
    await _persistLocalAll();
  }

  Future<void> _persistLocalAll() async {
    if (useCloud) return;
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
      await prefs.setString('$_themePalettePrefix$_currentUserId', _themePaletteId);
      await prefs.setString(
        '$_customizationPrefix$_currentUserId',
        jsonEncode({
          'paperStyleId': _paperStyleId,
          'fontStyleId': _fontStyleId,
          'cornerStyleId': _cornerStyleId,
          'cookbookLayout': _cookbookLayout,
        }),
      );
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

  static String extractInviteCode(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final idx = trimmed.indexOf('#invite=');
    if (idx != -1) {
      return normalizeInviteCode(
        trimmed.substring(idx + '#invite='.length).split('&').first,
      );
    }
    final schemeIdx = trimmed.toLowerCase().indexOf('kinrecipe://invite/');
    if (schemeIdx != -1) {
      return normalizeInviteCode(
        trimmed.substring(schemeIdx + 'kinrecipe://invite/'.length).split('?').first.split('#').first,
      );
    }
    final qIdx = trimmed.indexOf('invite=');
    if (qIdx != -1) {
      return normalizeInviteCode(
        trimmed.substring(qIdx + 'invite='.length).split('&').first,
      );
    }
    // Never treat a bare URL (like file:/// on iOS) as a raw invite code.
    if (trimmed.contains('://') || trimmed.startsWith('file:')) {
      return '';
    }
    return normalizeInviteCode(trimmed);
  }

  // --- Cookbooks management ---
  Future<void> setFamilyName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    _familyName = trimmed;
    notifyListeners();
    await _persistUserPrivate();
  }

  Future<void> setActiveCookbook(String cookbookId) async {
    if (cookbookId != kAllCookbooksId && cookbookById(cookbookId) == null) return;
    _activeCookbookId = cookbookId;
    notifyListeners();
    await _persistUserPrivate();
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

    if (useCloud && _currentUserId.isNotEmpty) {
      final batch = _db.batch();
      batch.set(_db.collection('cookbooks').doc(created.id), created.toJson());
      batch.set(_db.collection('invites').doc(created.inviteCode), {
        'cookbookId': created.id,
        'ownerId': _currentUserId,
        'name': created.name,
        'createdAt': created.createdAt.toIso8601String(),
      });
      await batch.commit();
      _allCookbooks.add(created);
      if (cookbooks.length == 1) _activeCookbookId = created.id;
      _syncRecipeListeners(_accessibleCookbookIds);
      notifyListeners();
      await _persistUserPrivate();
      return created;
    }

    _allCookbooks.add(created);
    if (cookbooks.length == 1) _activeCookbookId = created.id;
    notifyListeners();
    await _persistLocalAll();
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
    final updated = current.copyWith(
      name: nextName,
      description: description != null ? description.trim() : current.description,
      accentColorValue: accentColorValue ?? current.accentColorValue,
    );
    _allCookbooks[idx] = updated;
    notifyListeners();

    if (useCloud && _currentUserId.isNotEmpty) {
      await _db.collection('cookbooks').doc(id).update({
        'name': updated.name,
        'description': updated.description,
        'accentColorValue': updated.accentColorValue,
      });
      return;
    }
    await _persistLocalAll();
  }

  Future<String?> regenerateInviteCode(String cookbookId) async {
    final idx = _allCookbooks.indexWhere((c) => c.id == cookbookId);
    if (idx == -1 || !_accessibleCookbookIds.contains(cookbookId)) return null;
    final current = _allCookbooks[idx];
    final freshCode = _generateUniqueInviteCode();
    _allCookbooks[idx] = current.copyWith(inviteCode: freshCode);
    notifyListeners();

    if (useCloud && _currentUserId.isNotEmpty) {
      final batch = _db.batch();
      if (current.inviteCode.isNotEmpty) {
        batch.delete(_db.collection('invites').doc(current.inviteCode));
      }
      batch.set(_db.collection('invites').doc(freshCode), {
        'cookbookId': cookbookId,
        'ownerId': current.ownerId,
        'name': current.name,
        'createdAt': DateTime.now().toIso8601String(),
      });
      batch.update(_db.collection('cookbooks').doc(cookbookId), {
        'inviteCode': freshCode,
      });
      await batch.commit();
      return freshCode;
    }

    await _persistLocalAll();
    return freshCode;
  }

  Future<JoinCookbookResult> joinCookbookByInviteCode(String rawInput) async {
    final code = extractInviteCode(rawInput);
    if (code.isEmpty) {
      return const JoinCookbookResult(status: JoinCookbookStatus.empty);
    }

    if (useCloud && _currentUserId.isNotEmpty) {
      try {
        final inviteSnap = await _db.collection('invites').doc(code).get();
        if (!inviteSnap.exists || inviteSnap.data() == null) {
          return const JoinCookbookResult(status: JoinCookbookStatus.notFound);
        }
        final bookId = inviteSnap.data()!['cookbookId']?.toString() ?? '';
        if (bookId.isEmpty) {
          return const JoinCookbookResult(status: JoinCookbookStatus.notFound);
        }

        final existing = cookbookById(bookId);
        if (existing != null) {
          _activeCookbookId = existing.id;
          notifyListeners();
          await _persistUserPrivate();
          return JoinCookbookResult(
            status: JoinCookbookStatus.alreadyMember,
            cookbook: existing,
          );
        }

        final bookRef = _db.collection('cookbooks').doc(bookId);
        await bookRef.update({
          'memberIds': FieldValue.arrayUnion([_currentUserId]),
          'joinCode': code,
        });

        final bookSnap = await bookRef.get();
        if (!bookSnap.exists || bookSnap.data() == null) {
          return const JoinCookbookResult(status: JoinCookbookStatus.notFound);
        }
        final joined = Cookbook.fromJson({...bookSnap.data()!, 'id': bookSnap.id});
        _allCookbooks.removeWhere((c) => c.id == joined.id);
        _allCookbooks.add(joined);
        _activeCookbookId = joined.id;
        _syncRecipeListeners(_accessibleCookbookIds);
        notifyListeners();
        await _persistUserPrivate();
        return JoinCookbookResult(status: JoinCookbookStatus.joined, cookbook: joined);
      } catch (_) {
        return const JoinCookbookResult(status: JoinCookbookStatus.notFound);
      }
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
      await _persistLocalAll();
      return JoinCookbookResult(
        status: JoinCookbookStatus.alreadyMember,
        cookbook: book,
      );
    }

    final updated = book.copyWith(memberIds: [...book.memberIds, _currentUserId]);
    _allCookbooks[idx] = updated;
    _activeCookbookId = updated.id;
    notifyListeners();
    await _persistLocalAll();
    return JoinCookbookResult(status: JoinCookbookStatus.joined, cookbook: updated);
  }

  Future<bool> leaveCookbook(String cookbookId) async {
    final idx = _allCookbooks.indexWhere((c) => c.id == cookbookId);
    if (idx == -1) return false;
    final book = _allCookbooks[idx];
    if (book.isOwnedBy(_currentUserId)) return false;

    final remaining = book.memberIds.where((id) => id != _currentUserId).toList();
    final removedRecipeIds =
        _allRecipes.where((r) => r.cookbookId == cookbookId).map((r) => r.id).toSet();
    _mealPlan.removeWhere((m) => removedRecipeIds.contains(m.recipeId));
    if (_activeCookbookId == cookbookId) _activeCookbookId = kAllCookbooksId;

    if (useCloud && _currentUserId.isNotEmpty) {
      await _db.collection('cookbooks').doc(cookbookId).update({
        'memberIds': FieldValue.arrayRemove([_currentUserId]),
      });
      _allCookbooks.removeAt(idx);
      _syncRecipeListeners(_accessibleCookbookIds);
      _rebuildRecipesFromCloud();
      notifyListeners();
      await _persistUserPrivate();
      return true;
    }

    _allCookbooks[idx] = book.copyWith(memberIds: remaining);
    notifyListeners();
    await _persistLocalAll();
    return true;
  }

  Future<bool> deleteCookbook(String id, {String? moveRecipesToId}) async {
    final idx = _allCookbooks.indexWhere((c) => c.id == id);
    if (idx == -1 || !_accessibleCookbookIds.contains(id)) return false;
    final book = _allCookbooks[idx];

    if (useCloud && _currentUserId.isNotEmpty) {
      final recipesToHandle = _allRecipes.where((r) => r.cookbookId == id).toList();
      final batch = _db.batch();
      for (final r in recipesToHandle) {
        final oldRef = _db.collection('cookbooks').doc(id).collection('recipes').doc(r.id);
        if (moveRecipesToId != null &&
            moveRecipesToId != id &&
            cookbookById(moveRecipesToId) != null) {
          final moved = r.copyWith(cookbookId: moveRecipesToId);
          batch.set(
            _db.collection('cookbooks').doc(moveRecipesToId).collection('recipes').doc(r.id),
            moved.toJson(),
          );
        }
        batch.delete(oldRef);
      }
      if (book.inviteCode.isNotEmpty) {
        batch.delete(_db.collection('invites').doc(book.inviteCode));
      }
      batch.delete(_db.collection('cookbooks').doc(id));
      await batch.commit();

      if (moveRecipesToId == null || moveRecipesToId == id) {
        final removedIds = recipesToHandle.map((r) => r.id).toSet();
        _mealPlan.removeWhere((m) => removedIds.contains(m.recipeId));
      }
      _allCookbooks.removeAt(idx);
      if (_activeCookbookId == id) _activeCookbookId = kAllCookbooksId;
      _syncRecipeListeners(_accessibleCookbookIds);
      _rebuildRecipesFromCloud();
      notifyListeners();
      await _persistUserPrivate();
      return true;
    }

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
    if (_activeCookbookId == id) _activeCookbookId = kAllCookbooksId;
    notifyListeners();
    await _persistLocalAll();
    return true;
  }

  Future<void> moveRecipeToCookbook(String recipeId, String targetCookbookId) async {
    if (cookbookById(targetCookbookId) == null) return;
    final idx = _allRecipes.indexWhere((r) => r.id == recipeId);
    if (idx == -1) return;
    final old = _allRecipes[idx];
    if (old.cookbookId == targetCookbookId) return;
    final moved = old.copyWith(cookbookId: targetCookbookId);
    _allRecipes[idx] = moved;
    notifyListeners();

    if (useCloud && _currentUserId.isNotEmpty) {
      final batch = _db.batch();
      batch.set(
        _db.collection('cookbooks').doc(targetCookbookId).collection('recipes').doc(moved.id),
        moved.toJson(),
      );
      batch.delete(
        _db.collection('cookbooks').doc(old.cookbookId).collection('recipes').doc(old.id),
      );
      await batch.commit();
      return;
    }
    await _persistLocalAll();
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

    if (useCloud && _currentUserId.isNotEmpty) {
      await _db
          .collection('cookbooks')
          .doc(targetCookbookId)
          .collection('recipes')
          .doc(copy.id)
          .set(copy.toJson());
      return copy;
    }
    await _persistLocalAll();
    return copy;
  }

  static const String kHaveToTryCookbookName = 'Have To Try It';

  /// Finds the user's "Have To Try It" cookbook or creates it automatically.
  Future<Cookbook> ensureHaveToTryCookbook() async {
    for (final c in cookbooks) {
      if (c.name.trim().toLowerCase() == kHaveToTryCookbookName.toLowerCase()) {
        return c;
      }
    }
    return createCookbook(
      name: kHaveToTryCookbookName,
      description: 'Saved recipe links from TikTok, Facebook, Instagram & the web',
      accentColorValue: 0xFFC08D3B,
    );
  }

  /// Saves a food recipe link (TikTok, Facebook, Instagram, YouTube, or blog)
  /// directly into the chosen cookbook (defaulting to "Have To Try It").
  ///
  /// When [ingredients], [steps], and [imageAsset] are omitted and [autoFetch]
  /// is `true`, Kin attempts a free oEmbed / Schema.org fetch automatically.
  Future<Recipe?> saveRecipeLink({
    required String rawInput,
    String? title,
    String? note,
    String? cookbookId,
    String? category,
    String? contributor,
    String? imageAsset,
    int? prepMinutes,
    int? cookMinutes,
    int? baseServings,
    List<Ingredient>? ingredients,
    List<RecipeStep>? steps,
    bool autoFetch = false,
  }) async {
    final url = Recipe.extractFirstUrl(rawInput);
    if (url.isEmpty) return null;

    ImportedRecipeData? fetched;
    if (autoFetch && (ingredients == null || ingredients.isEmpty) && (imageAsset?.isEmpty ?? true)) {
      try {
        fetched = await RecipeImportService.fetchFromUrl(url);
      } catch (_) {}
    }

    Cookbook targetBook;
    final requested = cookbookId != null ? cookbookById(cookbookId) : null;
    if (requested != null) {
      targetBook = requested;
    } else {
      targetBook = await ensureHaveToTryCookbook();
    }

    final platform = Recipe.detectSourcePlatform(url);
    final leftoverText = rawInput.replaceAll(url, '').replaceAll(RegExp(r'\s+'), ' ').trim();
    final chosenTitle = (title?.trim().isNotEmpty ?? false)
        ? title!.trim()
        : (fetched?.title.trim().isNotEmpty ?? false)
            ? fetched!.title.trim()
            : (leftoverText.isNotEmpty && leftoverText.length <= 72
                ? leftoverText
                : '$platform Recipe to Try');

    final finalIngredients =
        (ingredients != null && ingredients.isNotEmpty) ? ingredients : (fetched?.ingredients ?? const []);
    final finalSteps =
        (steps != null && steps.isNotEmpty) ? steps : (fetched?.steps ?? const []);
    final finalContributor = (contributor?.trim().isNotEmpty ?? false)
        ? contributor!.trim()
        : (fetched?.contributor.trim().isNotEmpty ?? false)
            ? fetched!.contributor.trim()
            : platform;
    final finalImage = (imageAsset?.trim().isNotEmpty ?? false)
        ? imageAsset!.trim()
        : (fetched?.imageAsset.trim() ?? '');
    final finalStory = (note?.trim().isNotEmpty ?? false)
        ? note!.trim()
        : (fetched?.story.trim().isNotEmpty ?? false)
            ? fetched!.story.trim()
            : (leftoverText.isNotEmpty && leftoverText != chosenTitle ? leftoverText : '');

    final recipe = Recipe(
      id: '',
      cookbookId: targetBook.id,
      title: chosenTitle,
      subtitle: 'Saved from $platform',
      contributor: finalContributor,
      category: category ?? 'Mains',
      prepMinutes: prepMinutes ?? fetched?.prepMinutes ?? 0,
      cookMinutes: cookMinutes ?? fetched?.cookMinutes ?? 0,
      baseServings: baseServings ?? fetched?.baseServings ?? 4,
      story: finalStory,
      imageAsset: finalImage,
      sourceUrl: url,
      occasionTags: const ['To Try'],
      ingredients: finalIngredients,
      steps: finalSteps,
      createdAt: DateTime.now(),
    );

    final saved = await saveRecipe(recipe);
    _activeCookbookId = targetBook.id;
    notifyListeners();
    return saved;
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
  Future<void> _saveRecipeToBackend(Recipe recipe, {String? previousCookbookId}) async {
    if (useCloud && _currentUserId.isNotEmpty) {
      if (previousCookbookId != null && previousCookbookId != recipe.cookbookId) {
        final batch = _db.batch();
        batch.set(
          _db.collection('cookbooks').doc(recipe.cookbookId).collection('recipes').doc(recipe.id),
          recipe.toJson(),
        );
        batch.delete(
          _db.collection('cookbooks').doc(previousCookbookId).collection('recipes').doc(recipe.id),
        );
        await batch.commit();
      } else {
        await _db
            .collection('cookbooks')
            .doc(recipe.cookbookId)
            .collection('recipes')
            .doc(recipe.id)
            .set(recipe.toJson());
      }
      return;
    }
    await _persistLocalAll();
  }

  Future<void> toggleFavorite(String recipeId) async {
    final idx = _allRecipes.indexWhere((r) => r.id == recipeId);
    if (idx == -1 || !_accessibleCookbookIds.contains(_allRecipes[idx].cookbookId)) return;
    final updated = _allRecipes[idx].copyWith(isFavorite: !_allRecipes[idx].isFavorite);
    _allRecipes[idx] = updated;
    notifyListeners();
    await _saveRecipeToBackend(updated);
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
    final prevCookbookId = idx != -1 ? _allRecipes[idx].cookbookId : null;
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
    await _saveRecipeToBackend(saved, previousCookbookId: prevCookbookId);
    return saved;
  }

  Future<void> deleteRecipe(String recipeId) async {
    final idx = _allRecipes.indexWhere((r) => r.id == recipeId);
    if (idx == -1) return;
    final removed = _allRecipes.removeAt(idx);
    _mealPlan.removeWhere((m) => m.recipeId == recipeId);
    notifyListeners();

    if (useCloud && _currentUserId.isNotEmpty) {
      await _db
          .collection('cookbooks')
          .doc(removed.cookbookId)
          .collection('recipes')
          .doc(removed.id)
          .delete();
      await _persistUserPrivate();
      return;
    }
    await _persistLocalAll();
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
    final updated = _allRecipes[idx].copyWith(comments: [comment, ..._allRecipes[idx].comments]);
    _allRecipes[idx] = updated;
    notifyListeners();
    await _saveRecipeToBackend(updated);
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
    final updated =
        _allRecipes[idx].copyWith(variations: [variation, ..._allRecipes[idx].variations]);
    _allRecipes[idx] = updated;
    notifyListeners();
    await _saveRecipeToBackend(updated);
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
    await _persistUserPrivate();
  }

  Future<void> updateMealPlanServings(String entryId, int servings) async {
    final idx = _mealPlan.indexWhere((m) => m.id == entryId);
    if (idx == -1) return;
    _mealPlan[idx] = _mealPlan[idx].copyWith(servings: servings.clamp(1, 100));
    notifyListeners();
    await _persistUserPrivate();
  }

  Future<void> removeMealPlanEntry(String entryId) async {
    _mealPlan.removeWhere((m) => m.id == entryId);
    notifyListeners();
    await _persistUserPrivate();
  }

  Future<void> clearMealPlan() async {
    _mealPlan.clear();
    notifyListeners();
    await _persistUserPrivate();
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
    await _persistUserPrivate();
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
    await _persistUserPrivate();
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
    await _persistUserPrivate();
  }

  Future<void> toggleGroceryItem(String id) async {
    final idx = _groceries.indexWhere((g) => g.id == id);
    if (idx == -1) return;
    _groceries[idx] = _groceries[idx].copyWith(checked: !_groceries[idx].checked);
    notifyListeners();
    await _persistUserPrivate();
  }

  Future<void> removeGroceryItem(String id) async {
    _groceries.removeWhere((g) => g.id == id);
    notifyListeners();
    await _persistUserPrivate();
  }

  Future<void> clearCheckedGroceries() async {
    _groceries.removeWhere((g) => g.checked);
    notifyListeners();
    await _persistUserPrivate();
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
                final created = await createCookbook(
                  name: book.name,
                  description: book.description,
                  accentColorValue: book.accentColorValue,
                );
                cookbookIdMap[book.id] = created.id;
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
            await saveRecipe(
              recipe.copyWith(
                id: recipe.id.isEmpty || findById(recipe.id) != null
                    ? _makeId('imp')
                    : recipe.id,
                cookbookId: mappedBookId,
              ),
            );
            imported++;
          }
          return imported;
        }
      } catch (_) {}
    }

    final single = Recipe.tryDecodeSharedPayload(trimmed);
    if (single != null) {
      String targetBookId = defaultTargetCookbookId;
      if (targetBookId.isEmpty) {
        final created = await createCookbook(name: _familyName);
        targetBookId = created.id;
      }
      final exists = _allRecipes.any((r) => r.id == single.id);
      await saveRecipe(
        single.copyWith(
          id: exists || single.id.isEmpty ? _makeId('imp') : single.id,
          cookbookId: targetBookId,
        ),
      );
      return 1;
    }

    return 0;
  }

  @override
  void dispose() {
    _cancelCloudSubscriptions();
    super.dispose();
  }
}
