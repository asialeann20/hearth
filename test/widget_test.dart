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
  });

  testWidgets('HearthApp renders Cookbook and navigates tabs', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const HearthApp());
    await tester.pumpAndSettle();

    expect(find.text('Family Cookbook'), findsOneWidget);
    expect(find.text("Nonna Rosa's Sunday Gravy"), findsWidgets);

    await tester.tap(find.text('Planner'));
    await tester.pumpAndSettle();
    expect(find.text('Weekly Meal Plan'), findsOneWidget);

    await tester.tap(find.text('Groceries'));
    await tester.pumpAndSettle();
    expect(find.text('Grocery List'), findsOneWidget);

    await tester.tap(find.text('Family'));
    await tester.pumpAndSettle();
    expect(find.text('Family Cooks'), findsOneWidget);
  });
}
