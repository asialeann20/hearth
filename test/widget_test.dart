import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hearth/data/seed_recipes.dart';
import 'package:hearth/main.dart';
import 'package:hearth/models/recipe.dart';
import 'package:hearth/services/auth_service.dart';
import 'package:hearth/services/recipe_import_service.dart';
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
      expect(link, contains('https://asialeann20.github.io/hearth/#recipe='));
      final decoded = Recipe.tryDecodeSharedPayload(link);
      expect(decoded, isNotNull);
      expect(decoded!.title, recipe.title);
      expect(decoded.contributor, recipe.contributor);
      expect(decoded.ingredients.length, recipe.ingredients.length);
    });

    test('extractInviteCode handles raw code and full invite URL', () {
      expect(CookbookStore.extractInviteCode(' kin-4f92-8b1c '), 'KIN-4F92-8B1C');
      expect(
        CookbookStore.extractInviteCode('https://asialeann20.github.io/hearth/#invite=KIN-ABCD-2345'),
        'KIN-ABCD-2345',
      );
    });
  });

  group('LocalAuthService', () {
    test('signs up, validates credentials, signs out, and signs back in', () async {
      final auth = LocalAuthService();
      await auth.load();
      expect(auth.currentUser, isNull);

      final dupCheck = await auth.signUpWithEmail(
        displayName: 'Asia',
        email: 'asia@example.com',
        password: 'password123',
      );
      expect(dupCheck.success, isTrue);
      expect(auth.currentUser!.displayName, 'Asia');

      final duplicate = await auth.signUpWithEmail(
        displayName: 'Other',
        email: 'ASIA@example.com',
        password: 'password123',
      );
      expect(duplicate.success, isFalse);

      await auth.signOut();
      expect(auth.currentUser, isNull);

      final wrongPw = await auth.signInWithEmail(
        email: 'asia@example.com',
        password: 'wrong',
      );
      expect(wrongPw.success, isFalse);

      final ok = await auth.signInWithEmail(
        email: 'asia@example.com',
        password: 'password123',
      );
      expect(ok.success, isTrue);
      expect(ok.user!.email, 'asia@example.com');
    });
  });

  group('CookbookStore blank start, isolation & invite codes', () {
    test('brand new users start completely blank', () async {
      final store = CookbookStore();
      await store.load(userId: 'user-a', defaultKitchenName: 'Asia');
      expect(store.cookbooks, isEmpty);
      expect(store.allRecipes, isEmpty);
      expect(store.mealPlan, isEmpty);
      expect(store.groceries, isEmpty);
    });

    test('isolates cookbooks per user until joined via invite code', () async {
      final storeA = CookbookStore();
      await storeA.load(userId: 'user-a', defaultKitchenName: 'Asia');
      final book = await storeA.createCookbook(
        name: 'Sunday Family Book',
        description: 'Our classics',
      );
      expect(book.inviteCode, startsWith('KIN-'));
      final sample = buildSeedRecipes().first.copyWith(id: '', cookbookId: book.id);
      await storeA.saveRecipe(sample);
      expect(storeA.allRecipes.length, 1);

      // User B signs in and starts completely empty
      final storeB = CookbookStore();
      await storeB.load(userId: 'user-b', defaultKitchenName: 'Maya');
      expect(storeB.cookbooks, isEmpty);
      expect(storeB.allRecipes, isEmpty);

      // Wrong code fails cleanly
      final badJoin = await storeB.joinCookbookByInviteCode('KIN-0000-0000');
      expect(badJoin.status, JoinCookbookStatus.notFound);
      expect(storeB.cookbooks, isEmpty);

      // Valid invite link joins User B to User A's cookbook
      final goodJoin = await storeB.joinCookbookByInviteCode(book.inviteLink);
      expect(goodJoin.status, JoinCookbookStatus.joined);
      expect(storeB.cookbooks.length, 1);
      expect(storeB.allRecipes.length, 1);
      expect(storeB.allRecipes.first.title, sample.title);

      // Regenerating invalidates the old code
      final oldCode = book.inviteCode;
      final newCode = await storeA.regenerateInviteCode(book.id);
      expect(newCode, isNotNull);
      expect(newCode, isNot(oldCode));

      final storeC = CookbookStore();
      await storeC.load(userId: 'user-c', defaultKitchenName: 'Leo');
      expect((await storeC.joinCookbookByInviteCode(oldCode)).status, JoinCookbookStatus.notFound);

      // Leaving removes User B without deleting User A's cookbook
      final left = await storeB.leaveCookbook(book.id);
      expect(left, isTrue);
      expect(storeB.cookbooks, isEmpty);

      await storeA.load(userId: 'user-a');
      expect(storeA.cookbooks.length, 1);
      expect(storeA.allRecipes.length, 1);
    });

    test('supports comments, variations, grocery merging, and JSON export/import', () async {
      final store = CookbookStore();
      await store.load(userId: 'user-a', defaultKitchenName: 'Asia');
      final book = await store.createCookbook(name: 'Home Cooked');
      final saved = await store.saveRecipe(
        buildSeedRecipes().first.copyWith(id: '', cookbookId: book.id),
      );

      await store.addComment(
        recipeId: saved.id,
        author: 'Leo',
        text: 'Best Sunday dinner!',
        rating: 5,
      );
      await store.addVariation(
        recipeId: saved.id,
        author: 'Mia',
        label: 'Extra Basil',
        note: 'Add fresh basil right at the end.',
      );
      expect(store.findById(saved.id)!.comments.length, 3);
      expect(store.findById(saved.id)!.variations.length, 2);

      final added = await store.addIngredientsToGroceries(saved, servings: 6);
      expect(added, greaterThan(0));
      final beforeCount = store.groceries.length;
      await store.addIngredientsToGroceries(saved, servings: 6);
      expect(store.groceries.length, beforeCount); // merged instead of duplicated

      final json = store.exportCookbookJson();
      final imported = await store.importFromText(json);
      expect(imported, 1);
      expect(store.allRecipes.length, 2);
    });
  });

  testWidgets('Kin shows AuthScreen first and opens to a blank welcome state after sign-up',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const HearthApp());
    await tester.pumpAndSettle();

    expect(find.text('Continue with Apple'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);

    await tester.tap(find.text('Create Account').first);
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Your Name'), 'Asia');
    await tester.enterText(find.widgetWithText(TextField, 'Email'), 'asia@kin.test');
    await tester.enterText(find.widgetWithText(TextField, 'Password'), 'secret123');
    await tester.tap(find.widgetWithText(FilledButton, 'Create Account'));
    await tester.pumpAndSettle();

    expect(find.text('Create Your First Cookbook'), findsOneWidget);
    expect(find.text('Join with Invite Code'), findsOneWidget);
    expect(find.text("Nonna Rosa's Sunday Gravy"), findsNothing);
  });

  test('extractInviteCode supports Universal Links (?invite=) and kinrecipe:// scheme', () {
    expect(
      CookbookStore.extractInviteCode(
        'https://asialeann20.github.io/hearth/?invite=KIN-ABCD-1234',
      ),
      'KIN-ABCD-1234',
    );
    expect(
      CookbookStore.extractInviteCode('kinrecipe://invite/KIN-WXYZ-5678'),
      'KIN-WXYZ-5678',
    );
    expect(CookbookStore.extractInviteCode('file:///'), '');
    expect(CookbookStore.extractInviteCode('https://asialeann20.github.io/hearth/'), '');
  });

  test('CookbookStore persists user theme palette and LocalAuthService supports deleteAccount', () async {
    SharedPreferences.setMockInitialValues({});
    final auth = LocalAuthService();
    await auth.load();
    final created = await auth.signUpWithEmail(
      displayName: 'Asia',
      email: 'asia@kin.test',
      password: 'password123',
    );
    expect(created.success, isTrue);

    final store = CookbookStore();
    await store.load(userId: created.user!.id);
    expect(store.themePaletteId, 'terracotta');

    await store.setThemePalette('night_sky');
    expect(store.themePaletteId, 'night_sky');

    final reloaded = CookbookStore();
    await reloaded.load(userId: created.user!.id);
    expect(reloaded.themePaletteId, 'night_sky');

    final deleted = await auth.deleteAccount();
    expect(deleted.success, isTrue);
    expect(auth.currentUser, isNull);
  });

  testWidgets('Kin renders cleanly across iPhone Duo outer and inner sizes', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    // Outer 5.4" display (466 x 678 pt)
    tester.view.physicalSize = const Size(466, 678);
    await tester.pumpWidget(const HearthApp());
    await tester.pumpAndSettle();
    expect(find.text('Continue with Apple'), findsOneWidget);

    // Inner 7.6" unfolded portrait (669 x 951 pt)
    tester.view.physicalSize = const Size(669, 951);
    await tester.pumpAndSettle();
    expect(find.text('Continue with Google'), findsOneWidget);

    // Inner 7.6" unfolded landscape (951 x 669 pt)
    tester.view.physicalSize = const Size(951, 669);
    await tester.pumpAndSettle();
    expect(find.text('Create Account'), findsOneWidget);
  });

  test('saveRecipeLink extracts TikTok/FB URLs and auto-creates Have To Try It cookbook', () async {
    SharedPreferences.setMockInitialValues({});
    final store = CookbookStore();
    await store.load(userId: 'u-link-test');
    expect(store.cookbooks, isEmpty);

    final tiktok = await store.saveRecipeLink(
      rawInput: 'Garlic Butter Noodles https://vm.tiktok.com/ZM12345/ so good!',
      title: 'Garlic Butter Noodles',
    );
    expect(tiktok, isNotNull);
    expect(tiktok!.sourceUrl, 'https://vm.tiktok.com/ZM12345/');
    expect(tiktok.sourceLabel, 'TikTok');
    expect(store.cookbooks.length, 1);
    expect(store.cookbooks.first.name, 'Have To Try It');

    final fb = await store.saveRecipeLink(
      rawInput: 'https://www.facebook.com/share/v/abc123/',
    );
    expect(fb, isNotNull);
    expect(fb!.sourceLabel, 'Facebook');
    expect(store.cookbooks.length, 1); // reuses existing "Have To Try It"
    expect(store.allRecipes.length, 2);
  });

  test('CookbookStore persists paper, font, corner, and layout customization and resets cleanly',
      () async {
    SharedPreferences.setMockInitialValues({});
    final store = CookbookStore();
    await store.load(userId: 'u-style-test');

    expect(store.paperStyleId, 'linen');
    expect(store.fontStyleId, 'heirloom');
    expect(store.cornerStyleId, 'rounded');
    expect(store.cookbookLayout, 'cards');

    await store.setThemePalette('amalfi');
    await store.setPaperStyle('midnight');
    await store.setFontStyle('handwritten');
    await store.setCornerStyle('plush');
    await store.setCookbookLayout('list');

    final reloaded = CookbookStore();
    await reloaded.load(userId: 'u-style-test');
    expect(reloaded.themePaletteId, 'amalfi');
    expect(reloaded.paperStyleId, 'midnight');
    expect(reloaded.fontStyleId, 'handwritten');
    expect(reloaded.cornerStyleId, 'plush');
    expect(reloaded.cookbookLayout, 'list');

    await reloaded.resetCustomization();
    expect(reloaded.themePaletteId, 'terracotta');
    expect(reloaded.paperStyleId, 'linen');
    expect(reloaded.fontStyleId, 'heirloom');
    expect(reloaded.cornerStyleId, 'rounded');
    expect(reloaded.cookbookLayout, 'cards');
  });

  testWidgets('Family tab is separated from Settings & Style studio', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(951, 669);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final auth = LocalAuthService();
    await auth.load();
    await auth.signUpWithEmail(
      displayName: 'Asia',
      email: 'asia@kin.test',
      password: 'password123',
    );
    final store = CookbookStore();
    await store.load(userId: auth.currentUser!.id, defaultKitchenName: 'Asia');

    await tester.pumpWidget(HearthApp(authService: auth, store: store));
    await tester.pumpAndSettle();

    // Open Family tab: no App Colors / Sign Out / Delete Account clutter there
    await tester.tap(find.text('Family'));
    await tester.pumpAndSettle();
    expect(find.text('FAMILY CIRCLE'), findsOneWidget);
    expect(find.text('App Colors'), findsNothing);
    expect(find.text('Sign Out'), findsNothing);

    // Tap Settings & Style button -> opens Kitchen Studio
    await tester.tap(find.byTooltip('Settings & Style').last);
    await tester.pumpAndSettle();
    expect(find.text('Kitchen Studio'), findsOneWidget);
    expect(find.text('Color Palette'), findsOneWidget);
    expect(find.text('Paper & Mood'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Midnight'), 200);
    await tester.tap(find.text('Midnight'));
    await tester.pumpAndSettle();
    expect(store.paperStyleId, 'midnight');

    await tester.scrollUntilVisible(find.text('Font Style'), 200);
    expect(find.text('Font Style'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Cards & Layout'), 200);
    expect(find.text('Cards & Layout'), findsOneWidget);
  });

  group('RecipeImportService (free importer)', () {
    test('parseIngredientLine handles unicode fractions, mixed fractions, notes, and aisles', () {
      final garlic = RecipeImportService.parseIngredientLine('3 cloves garlic, minced');
      expect(garlic.quantity, 3);
      expect(garlic.unit, 'cloves');
      expect(garlic.name, 'garlic');
      expect(garlic.notes, 'minced');
      expect(garlic.aisle, 'Produce');

      final flour = RecipeImportService.parseIngredientLine('1 1/2 cups butter, softened');
      expect(flour.quantity, closeTo(1.5, 0.01));
      expect(flour.unit, 'cups');
      expect(flour.aisle, 'Dairy & Eggs');

      final half = RecipeImportService.parseIngredientLine('½ tsp paprika (optional)');
      expect(half.quantity, closeTo(0.5, 0.01));
      expect(half.unit, 'tsp');
      expect(half.optional, isTrue);
      expect(half.aisle, 'Spices & Oils');
    });

    test('parseRecipeText extracts title, times, servings, ingredients, and timed steps from TikTok caption', () {
      const caption = '''
Creamy Garlic Butter Noodles #tiktokfood #dinner
Serves 4 • Prep 10 min • Cook 15 min

Ingredients:
- 8 oz spaghetti
- 4 tbsp butter
- 4 cloves garlic, minced
- 1/2 cup parmesan cheese

Instructions:
1. Boil pasta in salted water for 9 minutes until al dente.
2. Melt butter and sauté garlic until fragrant.
3. Toss pasta with parmesan and serve warm.
''';
      final parsed = RecipeImportService.parseRecipeText(caption);
      expect(parsed.title, 'Creamy Garlic Butter Noodles');
      expect(parsed.baseServings, 4);
      expect(parsed.prepMinutes, 10);
      expect(parsed.cookMinutes, 15);
      expect(parsed.ingredients.length, 4);
      expect(parsed.steps.length, 3);
      expect(parsed.steps.first.timerMinutes, 9);
    });

    test('parseRecipeFromHtml extracts Schema.org JSON-LD Recipe accurately', () {
      const html = '''
<html><head>
<script type="application/ld+json">
{
  "@context": "https://schema.org",
  "@graph": [
    {
      "@type": "Recipe",
      "name": "One-Pan Lemon Chicken",
      "author": {"@type": "Person", "name": "Chef Maya"},
      "image": ["https://example.com/chicken.jpg"],
      "prepTime": "PT15M",
      "cookTime": "PT1H5M",
      "recipeYield": "6 servings",
      "recipeIngredient": ["2 lb chicken thighs", "1 lemon, sliced"],
      "recipeInstructions": [
        {"@type": "HowToStep", "text": "Season chicken and bake for 40 minutes."}
      ]
    }
  ]
}
</script>
</head></html>
''';
      final data = RecipeImportService.parseRecipeFromHtml(
        html,
        sourceUrl: 'https://example.com/lemon-chicken',
        platform: 'Web',
      );
      expect(data, isNotNull);
      expect(data!.title, 'One-Pan Lemon Chicken');
      expect(data.contributor, 'Chef Maya');
      expect(data.imageAsset, 'https://example.com/chicken.jpg');
      expect(data.prepMinutes, 15);
      expect(data.cookMinutes, 65);
      expect(data.baseServings, 6);
      expect(data.ingredients.length, 2);
      expect(data.steps.length, 1);
      expect(data.steps.first.timerMinutes, 40);
    });

    test('parseInlineRecipeCaption splits real single-line TikTok Rotel Dip caption & tips', () {
      const desc =
          'Classic Beef Rotel Dip 🌶️ 🫑 Rotel dip is one of those things you should expect to see at just about any kind of party or gathering! SO easy to make but 100% a crowd pleaser! Enjoy!  Full Ingredient List:  1 lb ground beef  1 lb hot Italian sausage  8 oz cream cheese  1 cup shredded colby jack cheese  1 lb velveeta cheese  2 10 oz rotel tomato cans  1/2-1 cup evaporated milk  1/2 medium onion diced  1/2 red and green bell pepper diced  1-2 jalapeños diced (seeds removed)  1-2 tsp garlic powder 1-2 tsp onion powder 1-2 tsp black pepper 1-2 tsp smoked paprika  1-2 tsp salt  Recipe tips:  If the dip starts to get too thick add a little more milk to thin the dip out!  #rotel #dip #eatwitzo';
      final parsed = RecipeImportService.parseInlineRecipeCaption(desc);
      expect(parsed.title, 'Classic Beef Rotel Dip');
      expect(parsed.ingredients.length, greaterThanOrEqualTo(14));
      expect(parsed.ingredients.first.name, 'ground beef');
      expect(parsed.ingredients.first.unit, 'lb');
      expect(parsed.story, contains('add a little more milk'));
    });

    test('parseWebVtt extracts clean spoken transcript without timestamps', () {
      const vtt = '''
WEBVTT

00:00:00.000 --> 00:00:01.380
Let's make something out of nothing.

00:00:01.381 --> 00:00:03.981
Today we have a classic Rotel dip.
''';
      expect(
        RecipeImportService.parseWebVtt(vtt),
        "Let's make something out of nothing. Today we have a classic Rotel dip.",
      );
    });
  });
}
