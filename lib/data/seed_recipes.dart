import '../models/recipe.dart';

List<Cookbook> buildSeedCookbooks() {
  return [
    Cookbook(
      id: kDefaultCookbookId,
      name: 'Our Family Table',
      description: 'Sunday dinners, comforting soups, and weeknight heirlooms.',
      accentColorValue: 0xFFB54D32,
      createdAt: DateTime(2025, 8, 1),
    ),
    Cookbook(
      id: kHolidayBakingCookbookId,
      name: 'Holiday Baking & Sweets',
      description: 'Braided breads, warm cobblers, and passed-down desserts.',
      accentColorValue: 0xFFC08D3B,
      createdAt: DateTime(2025, 8, 10),
    ),
  ];
}

List<Recipe> buildSeedRecipes() {
  return [
    Recipe(
      id: 'rec-sunday-gravy',
      title: "Nonna Rosa's Sunday Gravy",
      subtitle: 'Slow-simmered San Marzano ragù with tender pork & beef meatballs',
      contributor: 'Nonna Rosa Bellini',
      relationship: 'Grandmother',
      originYear: 1962,
      category: 'Mains',
      occasionTags: const ['Sunday Dinner', 'Holidays', 'Comfort Food'],
      dietaryTags: const ['Nut-Free'],
      prepMinutes: 35,
      cookMinutes: 165,
      baseServings: 6,
      imageAsset: 'assets/images/sunday_gravy.jpg',
      isFavorite: true,
      story:
          'Every Sunday at 8 a.m. in Providence, the screen door would rattle and the whole block smelled like garlic and crushed basil. Nonna never measured the wine—she poured "just enough to keep the pot company."',
      ingredients: const [
        Ingredient(id: 'sg-1', name: 'San Marzano whole tomatoes', quantity: 2, unit: 'cans', aisle: 'Pantry', notes: '28 oz each, crushed by hand'),
        Ingredient(id: 'sg-2', name: 'ground beef chuck', quantity: 1, unit: 'lb', aisle: 'Meat & Seafood'),
        Ingredient(id: 'sg-3', name: 'ground pork shoulder', quantity: 0.5, unit: 'lb', aisle: 'Meat & Seafood'),
        Ingredient(id: 'sg-4', name: 'yellow onion', quantity: 1, unit: 'large', aisle: 'Produce', notes: 'finely diced'),
        Ingredient(id: 'sg-5', name: 'garlic cloves', quantity: 6, unit: 'cloves', aisle: 'Produce', notes: 'thinly sliced'),
        Ingredient(id: 'sg-6', name: 'tomato paste', quantity: 3, unit: 'tbsp', aisle: 'Pantry'),
        Ingredient(id: 'sg-7', name: 'dry red wine', quantity: 0.75, unit: 'cup', aisle: 'Pantry'),
        Ingredient(id: 'sg-8', name: 'stale Italian bread', quantity: 1.5, unit: 'cups', aisle: 'Bakery', notes: 'soaked in milk'),
        Ingredient(id: 'sg-9', name: 'whole milk', quantity: 0.5, unit: 'cup', aisle: 'Dairy & Eggs'),
        Ingredient(id: 'sg-10', name: 'eggs', quantity: 2, unit: 'large', aisle: 'Dairy & Eggs'),
        Ingredient(id: 'sg-11', name: 'Parmigiano-Reggiano', quantity: 0.75, unit: 'cup', aisle: 'Dairy & Eggs', notes: 'finely grated, plus extra for serving'),
        Ingredient(id: 'sg-12', name: 'fresh basil leaves', quantity: 1, unit: 'bunch', aisle: 'Produce', notes: 'torn'),
        Ingredient(id: 'sg-13', name: 'extra-virgin olive oil', quantity: 3, unit: 'tbsp', aisle: 'Spices & Oils'),
      ],
      steps: const [
        RecipeStep(
          id: 'sg-s1',
          title: 'Mix the meatballs',
          instruction:
              'Squeeze excess milk from the soaked bread and gently fold it with beef, pork, eggs, Parmigiano, half the basil, 1½ tsp kosher salt, and black pepper. Roll lightly into 1½-inch balls without compacting.',
          tip: 'Cold hands and a light touch keep the meatballs tender after hours in the pot.',
        ),
        RecipeStep(
          id: 'sg-s2',
          title: 'Sear until golden',
          instruction:
              'Heat olive oil in a heavy Dutch oven over medium-high heat. Brown the meatballs in two uncrowded batches for about 3 minutes per side, then transfer to a warm plate.',
          timerMinutes: 6,
        ),
        RecipeStep(
          id: 'sg-s3',
          title: 'Build the soffritto',
          instruction:
              'Lower heat to medium. Sauté diced onion in the drippings until glossy and sweet, about 8 minutes. Stir in sliced garlic and tomato paste, cooking until the paste darkens to brick red.',
          timerMinutes: 10,
        ),
        RecipeStep(
          id: 'sg-s4',
          title: 'Deglaze and crush tomatoes',
          instruction:
              'Pour in the red wine and scrape up every browned bit from the bottom. Let it reduce by half, then add hand-crushed San Marzano tomatoes and rinse each can with ¼ cup warm water.',
          timerMinutes: 5,
        ),
        RecipeStep(
          id: 'sg-s5',
          title: 'Low and slow simmer',
          instruction:
              'Nestle the meatballs back into the pot with torn basil stems. Bring to the gentlest bubble, crack the lid slightly, and simmer over very low heat for 2½ hours, stirring once every 30 minutes.',
          timerMinutes: 150,
          tip: 'If the sauce tightens too fast, add a splash of hot water rather than turning up the heat.',
        ),
        RecipeStep(
          id: 'sg-s6',
          title: 'Finish with basil & cheese',
          instruction:
              'Remove from heat, fold in remaining torn basil leaves, and let rest 10 minutes before ladling over rigatoni with shaved Parmigiano and crusty bread.',
          timerMinutes: 10,
        ),
      ],
      comments: [
        FamilyComment(
          id: 'sg-c1',
          author: 'Uncle Marco',
          text: 'Made this for Easter with two pounds of rigatoni and there wasn’t a spoonful left for Monday.',
          rating: 5,
          createdAt: DateTime(2026, 4, 6),
        ),
        FamilyComment(
          id: 'sg-c2',
          author: 'Elena',
          text: 'Browning the tomato paste until it turns dark rust is the real secret.',
          rating: 5,
          createdAt: DateTime(2026, 9, 14),
        ),
      ],
      variations: [
        VariationNote(
          id: 'sg-v1',
          author: 'Aunt Sofia',
          label: 'Sunday Braciole Add-In',
          note: 'Drop a Parmigiano rind and 2 sweet Italian sausages into the pot during the first 90 minutes of simmering.',
          createdAt: DateTime(2026, 1, 19),
        ),
      ],
      createdAt: DateTime(2025, 11, 12),
    ),
    Recipe(
      id: 'rec-cinnamon-babka',
      cookbookId: kHolidayBakingCookbookId,
      title: 'Braided Cinnamon Chocolate Babka',
      subtitle: 'Swirled brioche loaf glazed in orange-blossom simple syrup',
      contributor: 'Bubbe Miriam',
      relationship: 'Great-Aunt',
      originYear: 1978,
      category: 'Baking',
      occasionTags: const ['Holidays', 'Weekend Morning', 'Birthdays'],
      dietaryTags: const ['Vegetarian'],
      prepMinutes: 45,
      cookMinutes: 40,
      baseServings: 10,
      imageAsset: 'assets/images/cinnamon_babka.jpg',
      isFavorite: true,
      story:
          'Written in faint blue ink on the back of a 1978 bakery receipt. Bubbe always baked two loaves at once—"one to slice warm with coffee, and one to give away before it’s gone."',
      ingredients: const [
        Ingredient(id: 'cb-1', name: 'all-purpose flour', quantity: 3.5, unit: 'cups', aisle: 'Pantry'),
        Ingredient(id: 'cb-2', name: 'instant dry yeast', quantity: 2.25, unit: 'tsp', aisle: 'Pantry'),
        Ingredient(id: 'cb-3', name: 'granulated sugar', quantity: 0.5, unit: 'cup', aisle: 'Pantry', notes: 'plus ¼ cup for syrup'),
        Ingredient(id: 'cb-4', name: 'whole milk', quantity: 0.75, unit: 'cup', aisle: 'Dairy & Eggs', notes: 'lukewarm'),
        Ingredient(id: 'cb-5', name: 'unsalted butter', quantity: 10, unit: 'tbsp', aisle: 'Dairy & Eggs', notes: 'softened, divided'),
        Ingredient(id: 'cb-6', name: 'eggs', quantity: 2, unit: 'large', aisle: 'Dairy & Eggs', notes: 'room temperature'),
        Ingredient(id: 'cb-7', name: 'dark chocolate', quantity: 6, unit: 'oz', aisle: 'Pantry', notes: 'finely chopped'),
        Ingredient(id: 'cb-8', name: 'Dutch-process cocoa', quantity: 0.333, unit: 'cup', aisle: 'Pantry'),
        Ingredient(id: 'cb-9', name: 'ground cinnamon', quantity: 2, unit: 'tbsp', aisle: 'Spices & Oils'),
        Ingredient(id: 'cb-10', name: 'brown sugar', quantity: 0.5, unit: 'cup', aisle: 'Pantry', notes: 'packed'),
        Ingredient(id: 'cb-11', name: 'orange zest', quantity: 1, unit: 'tbsp', aisle: 'Produce'),
      ],
      steps: const [
        RecipeStep(
          id: 'cb-s1',
          title: 'Mix and chill the dough',
          instruction:
              'Whisk flour, yeast, sugar, and ¾ tsp salt. Add milk, eggs, and orange zest, mixing until shaggy. Knead in 6 tbsp softened butter one piece at a time until smooth and silky, about 8 minutes. Cover and chill overnight (or 2 hours minimum).',
          timerMinutes: 8,
          tip: 'Cold dough rolls out effortlessly and keeps crisp swirls when braided.',
        ),
        RecipeStep(
          id: 'cb-s2',
          title: 'Stir the swirled filling',
          instruction:
              'Melt chopped chocolate with the remaining 4 tbsp butter over gentle heat. Whisk in cocoa, brown sugar, cinnamon, and a pinch of salt until spreadable like thick frosting.',
        ),
        RecipeStep(
          id: 'cb-s3',
          title: 'Roll, slice, and braid',
          instruction:
              'Roll chilled dough into a 12×16-inch rectangle. Spread filling to the edges, roll tightly from the long side into a log, then slice lengthwise down the center to expose the layers. Twist the two strands cut-side up and tuck into a parchment-lined 9×5 loaf pan.',
        ),
        RecipeStep(
          id: 'cb-s4',
          title: 'Proof until puffy',
          instruction:
              'Cover loosely with a damp linen towel and let rise in a warm spot until visibly pillowy and filling the corners of the pan, about 60 to 75 minutes.',
          timerMinutes: 60,
        ),
        RecipeStep(
          id: 'cb-s5',
          title: 'Bake & brush with syrup',
          instruction:
              'Bake at 350°F for 38–42 minutes until deeply golden brown and an instant-read thermometer hits 190°F. Brush immediately with warm sugar syrup simmered from ¼ cup sugar and ¼ cup water.',
          timerMinutes: 40,
        ),
      ],
      comments: [
        FamilyComment(
          id: 'cb-c1',
          author: 'Hannah',
          text: 'The extra cinnamon with orange zest makes the whole house smell like December.',
          rating: 5,
          createdAt: DateTime(2026, 11, 28),
        ),
      ],
      variations: [
        VariationNote(
          id: 'cb-v1',
          author: 'David',
          label: 'Espresso Kick',
          note: 'Dissolve 1 tsp instant espresso powder into the melted chocolate filling.',
          createdAt: DateTime(2026, 2, 10),
        ),
      ],
      createdAt: DateTime(2025, 10, 4),
    ),
    Recipe(
      id: 'rec-lemon-chicken',
      title: 'Skillet Lemon Rosemary Chicken',
      subtitle: 'Crisp cast-iron thighs with charred lemon & roasted whole garlic',
      contributor: 'Mom (Claire)',
      relationship: 'Mother',
      originYear: 1994,
      category: 'Mains',
      occasionTags: const ['Weeknight', 'Comfort Food', 'Dinner Party'],
      dietaryTags: const ['Gluten-Free', 'Dairy-Free', 'Nut-Free'],
      prepMinutes: 15,
      cookMinutes: 35,
      baseServings: 4,
      imageAsset: 'assets/images/lemon_rosemary_chicken.jpg',
      isFavorite: false,
      story:
          'Our Tuesday night savior during soccer season. One cast-iron pan, five minutes of prep, and everyone fought over the caramelized lemon halves and spreadable roasted garlic cloves.',
      ingredients: const [
        Ingredient(id: 'lc-1', name: 'bone-in chicken thighs', quantity: 4, unit: 'pieces', aisle: 'Meat & Seafood', notes: 'skin-on, patted dry'),
        Ingredient(id: 'lc-2', name: 'Meyer lemons', quantity: 2, unit: 'whole', aisle: 'Produce', notes: 'halved crosswise'),
        Ingredient(id: 'lc-3', name: 'whole garlic bulb', quantity: 1, unit: 'head', aisle: 'Produce', notes: 'sliced in half crosswise'),
        Ingredient(id: 'lc-4', name: 'fresh rosemary sprigs', quantity: 4, unit: 'sprigs', aisle: 'Produce'),
        Ingredient(id: 'lc-5', name: 'chicken broth', quantity: 0.75, unit: 'cup', aisle: 'Pantry'),
        Ingredient(id: 'lc-6', name: 'extra-virgin olive oil', quantity: 2, unit: 'tbsp', aisle: 'Spices & Oils'),
        Ingredient(id: 'lc-7', name: 'black peppercorns', quantity: 1, unit: 'tsp', aisle: 'Spices & Oils', notes: 'lightly cracked'),
      ],
      steps: const [
        RecipeStep(
          id: 'lc-s1',
          title: 'Season & preheat oven',
          instruction:
              'Preheat oven to 425°F. Pat chicken thighs completely dry with paper towels and season generously with kosher salt and cracked peppercorns.',
        ),
        RecipeStep(
          id: 'lc-s2',
          title: 'Crisp skin side down',
          instruction:
              'Place chicken skin-side down in a 12-inch cast-iron skillet with olive oil over medium heat. Cook undisturbed until the skin turns deep amber and releases easily, 10–12 minutes.',
          timerMinutes: 11,
          tip: 'Don’t peek early—crispy skin lets go naturally when it’s ready.',
        ),
        RecipeStep(
          id: 'lc-s3',
          title: 'Char the lemons & garlic',
          instruction:
              'Flip chicken skin-side up. Tuck lemon halves and the halved garlic bulb cut-side down into the skillet alongside rosemary sprigs. Sear 3 minutes until caramelized.',
          timerMinutes: 3,
        ),
        RecipeStep(
          id: 'lc-s4',
          title: 'Roast to finish',
          instruction:
              'Pour chicken broth around the edges (never over the crisp skin) and transfer skillet to the oven. Roast 22 minutes until juices run clear and internal temp reaches 175°F.',
          timerMinutes: 22,
        ),
      ],
      comments: [
        FamilyComment(
          id: 'lc-c1',
          author: 'Sam',
          text: 'Squeeze the roasted garlic straight onto warm sourdough to soak up the pan juices.',
          rating: 5,
          createdAt: DateTime(2026, 8, 22),
        ),
      ],
      variations: [
        VariationNote(
          id: 'lc-v1',
          author: 'Claire',
          label: 'One-Pan Potatoes',
          note: 'Scatter 1 lb halved baby Yukon Gold potatoes under the chicken before roasting.',
          createdAt: DateTime(2026, 3, 2),
        ),
      ],
      createdAt: DateTime(2025, 12, 1),
    ),
    Recipe(
      id: 'rec-dumpling-soup',
      title: "Popo's Ginger Dumpling Soup",
      subtitle: 'Pleated pork & chive dumplings in golden scallion broth',
      contributor: 'Popo Lin',
      relationship: 'Grandmother',
      originYear: 1971,
      category: 'Soups',
      occasionTags: const ['Lunar New Year', 'Rainy Day', 'Comfort Food'],
      dietaryTags: const ['Dairy-Free'],
      prepMinutes: 50,
      cookMinutes: 15,
      baseServings: 4,
      imageAsset: 'assets/images/dumpling_soup.jpg',
      isFavorite: true,
      story:
          'We always folded dumplings around the dining table with flour dusting every sleeve. Popo tucked one extra-plump dumpling in the pot for good luck, and whoever found it got to skip washing dishes.',
      ingredients: const [
        Ingredient(id: 'ds-1', name: 'ground pork', quantity: 0.75, unit: 'lb', aisle: 'Meat & Seafood'),
        Ingredient(id: 'ds-2', name: 'garlic chives', quantity: 1, unit: 'bunch', aisle: 'Produce', notes: 'finely minced'),
        Ingredient(id: 'ds-3', name: 'fresh ginger', quantity: 3, unit: 'tbsp', aisle: 'Produce', notes: 'grated & julienned'),
        Ingredient(id: 'ds-4', name: 'round dumpling wrappers', quantity: 30, unit: 'wrappers', aisle: 'Bakery'),
        Ingredient(id: 'ds-5', name: 'low-sodium chicken broth', quantity: 6, unit: 'cups', aisle: 'Pantry'),
        Ingredient(id: 'ds-6', name: 'baby bok choy', quantity: 4, unit: 'heads', aisle: 'Produce', notes: 'halved'),
        Ingredient(id: 'ds-7', name: 'scallions', quantity: 4, unit: 'stalks', aisle: 'Produce', notes: 'thinly sliced'),
        Ingredient(id: 'ds-8', name: 'soy sauce', quantity: 2, unit: 'tbsp', aisle: 'Pantry'),
        Ingredient(id: 'ds-9', name: 'toasted sesame oil', quantity: 1, unit: 'tbsp', aisle: 'Spices & Oils'),
        Ingredient(id: 'ds-10', name: 'chili crisp or oil', quantity: 1, unit: 'tsp', aisle: 'Spices & Oils', optional: true),
      ],
      steps: const [
        RecipeStep(
          id: 'ds-s1',
          title: 'Season the filling',
          instruction:
              'Mix pork, minced chives, half the ginger, 1 tbsp soy sauce, sesame oil, and a pinch of white pepper in one direction until glossy and cohesive.',
        ),
        RecipeStep(
          id: 'ds-s2',
          title: 'Fold the dumplings',
          instruction:
              'Spoon 1 heaping tsp filling onto each wrapper. Dab half the rim with water, fold into a half-moon, and pleat 5 small folds to seal tightly.',
          tip: 'Keep unused wrappers under a slightly damp towel so the edges stay pliable.',
        ),
        RecipeStep(
          id: 'ds-s3',
          title: 'Steep the golden broth',
          instruction:
              'Bring chicken broth, remaining julienned ginger, 1 tbsp soy sauce, and white scallion bottoms to a gentle simmer for 8 minutes to perfume the broth.',
          timerMinutes: 8,
        ),
        RecipeStep(
          id: 'ds-s4',
          title: 'Simmer dumplings & bok choy',
          instruction:
              'Slide dumplings into the simmering broth and stir gently once so none stick. Cook until they float and turn translucent, about 5 minutes, adding halved bok choy during the last 2 minutes.',
          timerMinutes: 5,
        ),
        RecipeStep(
          id: 'ds-s5',
          title: 'Ladle & garnish',
          instruction:
              'Divide dumplings and greens into warm ceramic bowls, ladle fragrant broth over top, and finish with green scallions and a few drops of toasted chili oil.',
        ),
      ],
      comments: [
        FamilyComment(
          id: 'ds-c1',
          author: 'Maya',
          text: 'Double the batch and freeze half on a parchment sheet pan for rainy weeknights!',
          rating: 5,
          createdAt: DateTime(2026, 2, 18),
        ),
      ],
      variations: [
        VariationNote(
          id: 'ds-v1',
          author: 'Aunt Mei',
          label: 'Mushroom & Tofu Filling',
          note: 'Swap pork for finely diced shiitake mushrooms and pressed extra-firm tofu for a vegetarian Lunar New Year bowl.',
          createdAt: DateTime(2026, 2, 15),
        ),
      ],
      createdAt: DateTime(2025, 9, 20),
    ),
    Recipe(
      id: 'rec-peach-cobbler',
      cookbookId: kHolidayBakingCookbookId,
      title: 'Sweet Georgia Peach Cobbler',
      subtitle: 'Caramelized orchard peaches under golden buttermilk biscuits',
      contributor: 'Grandma Evelyn',
      relationship: 'Grandmother',
      originYear: 1958,
      category: 'Desserts',
      occasionTags: const ['Summer Gathering', 'Birthdays', 'Sunday Dinner'],
      dietaryTags: const ['Vegetarian', 'Nut-Free'],
      prepMinutes: 25,
      cookMinutes: 45,
      baseServings: 8,
      imageAsset: 'assets/images/peach_cobbler.jpg',
      isFavorite: false,
      story:
          'Picked warm from the roadside stand off Highway 41 every July. Grandma insisted the biscuits stay slightly craggy so the edges turn crisp and sugary in the oven.',
      ingredients: const [
        Ingredient(id: 'pc-1', name: 'ripe yellow peaches', quantity: 6, unit: 'cups', aisle: 'Produce', notes: 'sliced'),
        Ingredient(id: 'pc-2', name: 'brown sugar', quantity: 0.5, unit: 'cup', aisle: 'Pantry'),
        Ingredient(id: 'pc-3', name: 'lemon juice', quantity: 1.5, unit: 'tbsp', aisle: 'Produce'),
        Ingredient(id: 'pc-4', name: 'cornstarch', quantity: 2, unit: 'tbsp', aisle: 'Pantry'),
        Ingredient(id: 'pc-5', name: 'ground nutmeg', quantity: 0.25, unit: 'tsp', aisle: 'Spices & Oils'),
        Ingredient(id: 'pc-6', name: 'all-purpose flour', quantity: 1.5, unit: 'cups', aisle: 'Pantry'),
        Ingredient(id: 'pc-7', name: 'baking powder', quantity: 1.5, unit: 'tsp', aisle: 'Pantry'),
        Ingredient(id: 'pc-8', name: 'cold unsalted butter', quantity: 6, unit: 'tbsp', aisle: 'Dairy & Eggs', notes: 'cubed'),
        Ingredient(id: 'pc-9', name: 'buttermilk', quantity: 0.667, unit: 'cup', aisle: 'Dairy & Eggs'),
        Ingredient(id: 'pc-10', name: 'vanilla extract', quantity: 1, unit: 'tsp', aisle: 'Pantry'),
      ],
      steps: const [
        RecipeStep(
          id: 'pc-s1',
          title: 'Macerate the peaches',
          instruction:
              'Toss sliced peaches with brown sugar, lemon juice, cornstarch, vanilla, nutmeg, and a pinch of salt. Spoon into a buttered 9×13 stoneware baking dish.',
        ),
        RecipeStep(
          id: 'pc-s2',
          title: 'Cut in the cold butter',
          instruction:
              'Whisk flour, baking powder, 3 tbsp sugar, and ½ tsp salt. Work in cubed cold butter with your fingertips until pea-sized flakes remain.',
          tip: 'Visible butter flakes melt into tender, flaky biscuit layers.',
        ),
        RecipeStep(
          id: 'pc-s3',
          title: 'Drop the biscuits',
          instruction:
              'Stir in buttermilk just until moistened. Drop generous spoonfuls over the peaches leaving small gaps so the golden syrup can bubble through.',
        ),
        RecipeStep(
          id: 'pc-s4',
          title: 'Bake until bubbling',
          instruction:
              'Sprinkle tops with coarse sugar and bake at 375°F for 42–45 minutes until the biscuits are deeply golden and the peach juices bubble thickly in the center.',
          timerMinutes: 45,
        ),
      ],
      comments: [
        FamilyComment(
          id: 'pc-c1',
          author: 'Caleb',
          text: 'Mandatory scoop of vanilla bean ice cream while the dish is still warm.',
          rating: 5,
          createdAt: DateTime(2026, 7, 19),
        ),
      ],
      variations: [
        VariationNote(
          id: 'pc-v1',
          author: 'Evelyn',
          label: 'Bourbon & Cardamom',
          note: 'Add a splash of bourbon and ¼ tsp cardamom to the peaches for late-summer dinner parties.',
          createdAt: DateTime(2026, 7, 25),
        ),
      ],
      createdAt: DateTime(2025, 8, 14),
    ),
    Recipe(
      id: 'rec-miso-eggplant',
      title: 'Miso-Glazed Roasted Eggplant',
      subtitle: 'Silky crosshatched eggplant brushed with sweet amber miso',
      contributor: 'Auntie Nora',
      relationship: 'Aunt',
      originYear: 2012,
      category: 'Sides',
      occasionTags: const ['Weeknight', 'Dinner Party'],
      dietaryTags: const ['Vegan', 'Gluten-Free', 'Dairy-Free', 'Nut-Free'],
      prepMinutes: 10,
      cookMinutes: 28,
      baseServings: 4,
      imageAsset: 'assets/images/miso_eggplant.jpg',
      isFavorite: false,
      story:
          'Brought to our first Thanksgiving after Nora returned from Kyoto. It takes ten minutes to whisk the glaze and always earns the loudest silence at the table.',
      ingredients: const [
        Ingredient(id: 'me-1', name: 'Japanese eggplants', quantity: 4, unit: 'medium', aisle: 'Produce', notes: 'halved lengthwise'),
        Ingredient(id: 'me-2', name: 'white miso paste', quantity: 3, unit: 'tbsp', aisle: 'Pantry'),
        Ingredient(id: 'me-3', name: 'mirin', quantity: 2, unit: 'tbsp', aisle: 'Pantry'),
        Ingredient(id: 'me-4', name: 'pure maple syrup', quantity: 1.5, unit: 'tbsp', aisle: 'Pantry'),
        Ingredient(id: 'me-5', name: 'toasted sesame oil', quantity: 2, unit: 'tbsp', aisle: 'Spices & Oils'),
        Ingredient(id: 'me-6', name: 'toasted sesame seeds', quantity: 1, unit: 'tbsp', aisle: 'Spices & Oils'),
        Ingredient(id: 'me-7', name: 'scallions', quantity: 2, unit: 'stalks', aisle: 'Produce', notes: 'finely sliced'),
      ],
      steps: const [
        RecipeStep(
          id: 'me-s1',
          title: 'Score & salt',
          instruction:
              'Score the cut side of each eggplant half in a ½-inch diamond crosshatch without slicing through the purple skin. Brush generously with sesame oil and sprinkle lightly with salt.',
        ),
        RecipeStep(
          id: 'me-s2',
          title: 'Roast until tender',
          instruction:
              'Roast cut-side up at 400°F for 22 minutes until the flesh yields effortlessly to the tip of a paring knife.',
          timerMinutes: 22,
        ),
        RecipeStep(
          id: 'me-s3',
          title: 'Glaze & broil',
          instruction:
              'Whisk white miso, mirin, and maple syrup until glossy. Spoon generously over the roasted halves and broil on high for 4–5 minutes until bubbly and lightly charred at the corners.',
          timerMinutes: 5,
          tip: 'Stay right by the oven door during the last minute—miso caramelizes fast!',
        ),
        RecipeStep(
          id: 'me-s4',
          title: 'Finish & serve',
          instruction:
              'Arrange on a warm platter and shower with toasted sesame seeds and finely sliced green scallions.',
        ),
      ],
      comments: [
        FamilyComment(
          id: 'me-c1',
          author: 'Tessa',
          text: 'Paired this with steamed jasmine rice and crispy tofu—instant weeknight favorite.',
          rating: 5,
          createdAt: DateTime(2026, 10, 3),
        ),
      ],
      variations: [],
      createdAt: DateTime(2025, 10, 29),
    ),
  ];
}

List<MealPlanEntry> buildSeedMealPlan() {
  return [
    MealPlanEntry(
      id: 'mp-1',
      dayIndex: 0, // Mon
      slot: 'Dinner',
      recipeId: 'rec-lemon-chicken',
      servings: 4,
    ),
    MealPlanEntry(
      id: 'mp-2',
      dayIndex: 2, // Wed
      slot: 'Dinner',
      recipeId: 'rec-miso-eggplant',
      servings: 4,
    ),
    MealPlanEntry(
      id: 'mp-3',
      dayIndex: 4, // Fri
      slot: 'Dinner',
      recipeId: 'rec-dumpling-soup',
      servings: 4,
    ),
    MealPlanEntry(
      id: 'mp-4',
      dayIndex: 5, // Sat
      slot: 'Breakfast',
      recipeId: 'rec-cinnamon-babka',
      servings: 8,
    ),
    MealPlanEntry(
      id: 'mp-5',
      dayIndex: 6, // Sun
      slot: 'Dinner',
      recipeId: 'rec-sunday-gravy',
      servings: 6,
    ),
    MealPlanEntry(
      id: 'mp-6',
      dayIndex: 6, // Sun
      slot: 'Dessert',
      recipeId: 'rec-peach-cobbler',
      servings: 8,
    ),
  ];
}

List<GroceryItem> buildSeedGroceries() {
  return [
    GroceryItem(
      id: 'g-1',
      name: 'San Marzano whole tomatoes',
      quantity: 2,
      unit: 'cans',
      aisle: 'Pantry',
      sources: ["Nonna Rosa's Sunday Gravy"],
    ),
    GroceryItem(
      id: 'g-2',
      name: 'fresh basil leaves',
      quantity: 1,
      unit: 'bunch',
      aisle: 'Produce',
      sources: ["Nonna Rosa's Sunday Gravy"],
    ),
    GroceryItem(
      id: 'g-3',
      name: 'Meyer lemons',
      quantity: 2,
      unit: 'whole',
      aisle: 'Produce',
      sources: ['Skillet Lemon Rosemary Chicken'],
    ),
    GroceryItem(
      id: 'g-4',
      name: 'Japanese eggplants',
      quantity: 4,
      unit: 'medium',
      aisle: 'Produce',
      sources: ['Miso-Glazed Roasted Eggplant'],
    ),
    GroceryItem(
      id: 'g-5',
      name: 'bone-in chicken thighs',
      quantity: 4,
      unit: 'pieces',
      aisle: 'Meat & Seafood',
      sources: ['Skillet Lemon Rosemary Chicken'],
    ),
    GroceryItem(
      id: 'g-6',
      name: 'Parmigiano-Reggiano',
      quantity: 0.75,
      unit: 'cup',
      aisle: 'Dairy & Eggs',
      checked: true,
      sources: ["Nonna Rosa's Sunday Gravy"],
    ),
  ];
}
