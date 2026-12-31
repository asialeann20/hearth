import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hearth/data/seed_recipes.dart';
import 'package:hearth/main.dart';
import 'package:hearth/models/recipe.dart';
import 'package:hearth/state/cookbook_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Recipe formatting & sharing', () {
    test('formatQuantity produces readable kitchen fractions', () {
      expect(formatQuantity(1.5), '1½');
      expect(formatQuantity(0.25), '¼');
      expect(formatQuantity(0.667), '⅔');
      expect(formatQuantity(2.0), '2');
      expect(formatQuantity(null), '');
    });

    test('shareable link round-trips a recipe cleanly', () {
      final recipe = buildSeedRecipes().first;
      final link = recipe.toShareLink();
      expect(link, contains('#recipe='));
      final decoded = Recipe.tryDecodeSharedPayload(link);
      expect(decoded, isNotNull);
      expect(decoded!.title, recipe.title);
      expect(decoded.contributor, recipe.contributor);
      expect(decoded.ingredients.length, recipe.ingredients.length);
    });
  });

  group('CookbookStore', () {
    test('loads seed data, filters by category and diet, and merges groceries', () async {
      final store = CookbookStore();
      await store.load();
      expect(store.allRecipes.length, 6);

      store.setCategory('Desserts');
      expect(store.filteredRecipes.length, 1);
      expect(store.filteredRecipes.first.title, contains('Peach Cobbler'));

      store.clearFilters();
      store.toggleDietary('Vegan');
      expect(store.filteredRecipes.length, 1);
      expect(store.filteredRecipes.first.title, contains('Miso-Glazed'));

      store.clearFilters();
      final chicken = store.allRecipes.firstWhere((r) => r.id == 'rec-lemon-chicken');
      final beforeCount = store.groceries.length;
      await store.addIngredientsToGroceries(chicken, servings: 8);
      // Should merge Meyer lemons & chicken thighs rather than duplicating them
      final lemons = store.groceries.where((g) => g.name.toLowerCase() == 'meyer lemons').toList();
      expect(lemons.length, 1);
      expect(lemons.first.quantity, greaterThan(2));
      expect(store.groceries.length, greaterThanOrEqualTo(beforeCount));
    });

    test('adds family comments and variations and persists them', () async {
      final store = CookbookStore();
      await store.load();
      await store.addComment(
        recipeId: 'rec-sunday-gravy',
        author: 'Leo',
        text: 'Best Sunday dinner all year!',
        rating: 5,
      );
      await store.addVariation(
        recipeId: 'rec-sunday-gravy',
        author: 'Mia',
        label: 'Spicy Calabrian Kick',
        note: 'Stir in 1 tsp Calabrian chili paste with the garlic.',
      );

      final reloaded = CookbookStore();
      await reloaded.load();
      final gravy = reloaded.findById('rec-sunday-gravy')!;
      expect(gravy.comments.any((c) => c.author == 'Leo'), isTrue);
      expect(gravy.variations.any((v) => v.label == 'Spicy Calabrian Kick'), isTrue);
    });

    test('exports and imports cookbook JSON', () async {
      final store = CookbookStore();
      await store.load();
      final json = store.exportCookbookJson();
      final count = await store.importFromText(json);
      expect(count, 6);
      expect(store.allRecipes.length, 12);
    });

    test('supports creating, switching, moving, copying, and deleting cookbooks', () async {
      final store = CookbookStore();
      await store.load();
      expect(store.cookbooks.length, 2);

      // Filter by Holiday Baking & Sweets
      await store.setActiveCookbook(kHolidayBakingCookbookId);
      expect(store.filteredRecipes.length, 2);

      // Create a third cookbook
      final grilling = await store.createCookbook(
        name: 'Summer Grilling',
        description: 'Backyard favorites',
        accentColorValue: 0xFF566B54,
      );
      expect(store.cookbooks.length, 3);

      // Move a recipe into it and copy another
      await store.moveRecipeToCookbook('rec-lemon-chicken', grilling.id);
      await store.duplicateRecipeToCookbook('rec-peach-cobbler', grilling.id);
      await store.setActiveCookbook(grilling.id);
      expect(store.filteredRecipes.length, 2);

      // Export just Summer Grilling
      final singleJson = store.exportCookbookJson(cookbookId: grilling.id);
      expect(singleJson, contains('Summer Grilling'));
      expect(singleJson, contains('Skillet Lemon Rosemary Chicken'));

      // Delete Summer Grilling while moving its recipes to default cookbook
      final defaultBefore = store.recipeCountForCookbook(kDefaultCookbookId);
      final deleted = await store.deleteCookbook(
        grilling.id,
        moveRecipesToId: kDefaultCookbookId,
      );
      expect(deleted, isTrue);
      expect(store.cookbooks.length, 2);
      expect(store.recipeCountForCookbook(kDefaultCookbookId), defaultBefore + 2);
      expect(store.activeCookbookId, kAllCookbooksId);
    });

    test('prevents deleting the last remaining cookbook', () async {
      final store = CookbookStore();
      await store.load();
      await store.deleteCookbook(kHolidayBakingCookbookId, moveRecipesToId: kDefaultCookbookId);
      expect(store.cookbooks.length, 1);
      final deletedLast = await store.deleteCookbook(kDefaultCookbookId);
      expect(deletedLast, isFalse);
      expect(store.cookbooks.length, 1);
    });
  });

  testWidgets('HearthApp renders Cookbook and navigates tabs', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const HearthApp());
    await tester.pumpAndSettle();

    expect(find.text('Family Cookbook'), findsOneWidget);
    expect(find.text("Nonna Rosa's Sunday Gravy"), findsWidgets);
    expect(find.text('All (6)'), findsOneWidget);

    await tester.tap(find.text('Planner'));
    await tester.pumpAndSettle();
    expect(find.text('Weekly Meal Plan'), findsOneWidget);

    await tester.tap(find.text('Groceries'));
    await tester.pumpAndSettle();
    expect(find.text('Grocery List'), findsOneWidget);

    await tester.tap(find.text('Family'));
    await tester.pumpAndSettle();
    expect(find.text('My Cookbooks'), findsOneWidget);
    expect(find.text('Family Cooks'), findsOneWidget);
  });
}
