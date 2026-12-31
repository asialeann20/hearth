import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/recipe.dart';

/// Structured recipe fields extracted from a web page, social oEmbed, or pasted text.
class ImportedRecipeData {
  const ImportedRecipeData({
    this.title = '',
    this.contributor = '',
    this.imageAsset = '',
    this.sourceUrl = '',
    this.platform = '',
    this.prepMinutes = 0,
    this.cookMinutes = 0,
    this.baseServings = 4,
    this.story = '',
    this.ingredients = const [],
    this.steps = const [],
    this.message = '',
    this.fetchedMetadata = false,
  });

  final String title;
  final String contributor;
  final String imageAsset;
  final String sourceUrl;
  final String platform;
  final int prepMinutes;
  final int cookMinutes;
  final int baseServings;
  final String story;
  final List<Ingredient> ingredients;
  final List<RecipeStep> steps;
  final String message;
  final bool fetchedMetadata;

  bool get hasRecipeDetails => ingredients.isNotEmpty || steps.isNotEmpty;
}

/// 100% free, zero-API-key recipe importer:
/// - TikTok & YouTube public oEmbed (title/caption, creator, thumbnail photo)
/// - Schema.org JSON-LD recipe extraction from food blogs & recipe websites
/// - Open Graph fallback (`og:title`, `og:description`, `og:image`)
/// - Smart caption / voice-dictation parser for splitting pasted text into
///   structured [Ingredient] and [RecipeStep] items (with auto-detected timers)
abstract final class RecipeImportService {
  static final http.Client _defaultClient = http.Client();

  static const _headers = {
    'User-Agent':
        'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148',
    'Accept': 'text/html,application/json;q=0.9,*/*;q=0.8',
  };

  /// Fetches metadata and (when available) full structured ingredients/steps
  /// from a TikTok, YouTube, or recipe website URL.
  static Future<ImportedRecipeData> fetchFromUrl(
    String rawInput, {
    http.Client? client,
  }) async {
    final httpClient = client ?? _defaultClient;
    final url = Recipe.extractFirstUrl(rawInput);
    if (url.isEmpty) {
      return const ImportedRecipeData(
        message: 'Paste a valid link starting with http:// or https://',
      );
    }

    final platform = Recipe.detectSourcePlatform(url);
    final lower = url.toLowerCase();

    // 1. TikTok public oEmbed (returns exact caption/title + creator + thumbnail!)
    if (lower.contains('tiktok.com')) {
      try {
        final oembedUrl = Uri.parse(
          'https://www.tiktok.com/oembed?url=${Uri.encodeComponent(url)}',
        );
        final res = await httpClient
            .get(oembedUrl, headers: kIsWeb ? null : _headers)
            .timeout(const Duration(seconds: 8));
        if (res.statusCode == 200) {
          final json = jsonDecode(res.body);
          if (json is Map<String, dynamic>) {
            final rawTitle = _decodeHtmlEntities(json['title']?.toString() ?? '').trim();
            final author = json['author_name']?.toString().trim() ?? '';
            final thumb = json['thumbnail_url']?.toString().trim() ?? '';

            // Parse the caption in case ingredients/steps are written right in it!
            final parsed = parseRecipeText(rawTitle);
            final cleanTitle = _cleanSocialTitle(rawTitle);
            final foundDetails = parsed.hasRecipeDetails;

            return ImportedRecipeData(
              title: cleanTitle.isNotEmpty ? cleanTitle : 'TikTok Recipe to Try',
              contributor: author.isNotEmpty ? '@$author' : 'TikTok',
              imageAsset: thumb,
              sourceUrl: url,
              platform: platform,
              prepMinutes: parsed.prepMinutes,
              cookMinutes: parsed.cookMinutes,
              baseServings: parsed.baseServings,
              story: rawTitle.length > cleanTitle.length ? rawTitle : '',
              ingredients: parsed.ingredients,
              steps: parsed.steps,
              fetchedMetadata: true,
              message: foundDetails
                  ? 'Grabbed photo, title, ${parsed.ingredients.length} ingredients & ${parsed.steps.length} steps from TikTok!'
                  : 'Got title & photo from TikTok! Paste the video caption (or tap the keyboard mic 🎤) below to pull out ingredients & steps.',
            );
          }
        }
      } catch (_) {}
      return ImportedRecipeData(
        sourceUrl: url,
        platform: platform,
        contributor: 'TikTok',
        message:
            'TikTok blocked auto-reading this link. Paste the video caption (or tap the mic 🎤) below and Kin will sort the ingredients & steps!',
      );
    }

    // 2. YouTube public oEmbed (title + channel + thumbnail)
    if (lower.contains('youtube.com') || lower.contains('youtu.be')) {
      try {
        final oembedUrl = Uri.parse(
          'https://www.youtube.com/oembed?url=${Uri.encodeComponent(url)}&format=json',
        );
        final res = await httpClient
            .get(oembedUrl, headers: kIsWeb ? null : _headers)
            .timeout(const Duration(seconds: 8));
        if (res.statusCode == 200) {
          final json = jsonDecode(res.body);
          if (json is Map<String, dynamic>) {
            final title = _decodeHtmlEntities(json['title']?.toString() ?? '').trim();
            final author = json['author_name']?.toString().trim() ?? 'YouTube';
            final thumb = json['thumbnail_url']?.toString().trim() ?? '';
            return ImportedRecipeData(
              title: title,
              contributor: author,
              imageAsset: thumb,
              sourceUrl: url,
              platform: platform,
              fetchedMetadata: true,
              message:
                  'Got title & thumbnail from YouTube! Paste the video description below to auto-extract ingredients & steps.',
            );
          }
        }
      } catch (_) {}
    }

    // 3. Regular recipe websites & food blogs (Schema.org JSON-LD + Open Graph)
    try {
      final res = await httpClient
          .get(Uri.parse(url), headers: kIsWeb ? null : _headers)
          .timeout(const Duration(seconds: 9));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final html = res.body;
        final fromJsonLd = parseRecipeFromHtml(html, sourceUrl: url, platform: platform);
        if (fromJsonLd != null) return fromJsonLd;
      }
    } catch (_) {}

    return ImportedRecipeData(
      sourceUrl: url,
      platform: platform,
      contributor: platform,
      message: kIsWeb
          ? 'This site blocks direct reading in the browser. Paste the recipe text below and Kin will organize it — or try the iPhone app!'
          : 'Could not auto-read that page. Paste the caption or recipe text below and Kin will pull out ingredients & steps!',
    );
  }

  /// Extracts a Recipe from raw HTML using Schema.org `application/ld+json`
  /// first, then Open Graph meta tags as a graceful fallback.
  static ImportedRecipeData? parseRecipeFromHtml(
    String html, {
    required String sourceUrl,
    required String platform,
  }) {
    final scriptRegex = RegExp(
      r'''<script[^>]*type=["']application/ld\+json["'][^>]*>([\s\S]*?)</script>''',
      caseSensitive: false,
    );

    for (final match in scriptRegex.allMatches(html)) {
      final rawJson = match.group(1)?.trim() ?? '';
      if (rawJson.isEmpty) continue;
      try {
        final decoded = jsonDecode(rawJson);
        final recipeMap = _findRecipeNode(decoded);
        if (recipeMap != null) {
          return _buildFromJsonLd(recipeMap, sourceUrl: sourceUrl, platform: platform);
        }
      } catch (_) {
        // Keep checking other script tags on the page.
      }
    }

    // Fallback: Open Graph tags
    final ogTitle = _metaContent(html, 'og:title') ?? _htmlTitle(html);
    final ogDesc = _metaContent(html, 'og:description') ?? _metaContent(html, 'description');
    final ogImage = _metaContent(html, 'og:image') ?? '';

    if ((ogTitle?.isNotEmpty ?? false) || ogImage.isNotEmpty) {
      final parsedDesc = ogDesc != null && ogDesc.isNotEmpty ? parseRecipeText(ogDesc) : null;
      return ImportedRecipeData(
        title: _decodeHtmlEntities(ogTitle ?? '').trim(),
        imageAsset: ogImage,
        sourceUrl: sourceUrl,
        platform: platform,
        contributor: platform,
        story: _decodeHtmlEntities(ogDesc ?? '').trim(),
        ingredients: parsedDesc?.ingredients ?? const [],
        steps: parsedDesc?.steps ?? const [],
        fetchedMetadata: true,
        message: (parsedDesc?.hasRecipeDetails ?? false)
            ? 'Imported ${parsedDesc!.ingredients.length} ingredients & ${parsedDesc.steps.length} steps!'
            : 'Got title & photo from $platform! Paste ingredients below to fill in the card.',
      );
    }

    return null;
  }

  static Map<String, dynamic>? _findRecipeNode(dynamic node) {
    if (node is Map<String, dynamic>) {
      final type = node['@type'];
      if (type is String && type.toLowerCase() == 'recipe') return node;
      if (type is List && type.any((t) => t.toString().toLowerCase() == 'recipe')) {
        return node;
      }
      final graph = node['@graph'];
      if (graph != null) return _findRecipeNode(graph);
    } else if (node is List) {
      for (final item in node) {
        final found = _findRecipeNode(item);
        if (found != null) return found;
      }
    }
    return null;
  }

  static ImportedRecipeData _buildFromJsonLd(
    Map<String, dynamic> map, {
    required String sourceUrl,
    required String platform,
  }) {
    final title = _decodeHtmlEntities(map['name']?.toString() ?? '').trim();
    final desc = _decodeHtmlEntities(map['description']?.toString() ?? '').trim();
    final image = _extractJsonLdImage(map['image']);
    final author = _extractJsonLdAuthor(map['author']) ?? platform;
    final prep = parseIsoDuration(map['prepTime']?.toString() ?? '');
    var cook = parseIsoDuration(map['cookTime']?.toString() ?? '');
    final total = parseIsoDuration(map['totalTime']?.toString() ?? '');
    if (cook == 0 && total > prep) cook = total - prep;
    final servings = _extractServings(map['recipeYield']);

    final rawIngredients = map['recipeIngredient'];
    final ingredients = <Ingredient>[];
    if (rawIngredients is List) {
      for (var i = 0; i < rawIngredients.length; i++) {
        final line = _decodeHtmlEntities(rawIngredients[i].toString()).trim();
        if (line.isNotEmpty) {
          ingredients.add(parseIngredientLine(line, id: 'imp-ing-$i'));
        }
      }
    }

    final steps = _extractJsonLdSteps(map['recipeInstructions']);

    return ImportedRecipeData(
      title: title,
      contributor: author,
      imageAsset: image,
      sourceUrl: sourceUrl,
      platform: platform,
      prepMinutes: prep,
      cookMinutes: cook,
      baseServings: servings,
      story: desc,
      ingredients: ingredients,
      steps: steps,
      fetchedMetadata: true,
      message:
          'Imported ${ingredients.length} ingredient${ingredients.length == 1 ? '' : 's'} & ${steps.length} step${steps.length == 1 ? '' : 's'} from $platform!',
    );
  }

  static String _extractJsonLdImage(dynamic img) {
    if (img is String) return img.trim();
    if (img is Map<String, dynamic>) {
      return (img['url'] ?? img['contentUrl'] ?? '').toString().trim();
    }
    if (img is List && img.isNotEmpty) {
      return _extractJsonLdImage(img.first);
    }
    return '';
  }

  static String? _extractJsonLdAuthor(dynamic author) {
    if (author is String && author.trim().isNotEmpty) return author.trim();
    if (author is Map<String, dynamic>) {
      final name = author['name']?.toString().trim();
      if (name != null && name.isNotEmpty) return name;
    }
    if (author is List && author.isNotEmpty) return _extractJsonLdAuthor(author.first);
    return null;
  }

  static List<RecipeStep> _extractJsonLdSteps(dynamic raw) {
    final out = <RecipeStep>[];
    void addText(String text) {
      final clean = _stripHtml(text).trim();
      if (clean.isEmpty) return;
      out.add(
        RecipeStep(
          id: 'imp-step-${out.length}',
          instruction: clean,
          timerMinutes: _detectTimerMinutes(clean),
        ),
      );
    }

    void walk(dynamic node) {
      if (node is String) {
        // Sometimes sites put multiple lines in a single string.
        for (final part in node.split(RegExp(r'\r?\n+'))) {
          addText(part);
        }
      } else if (node is Map<String, dynamic>) {
        if (node['itemListElement'] != null) {
          walk(node['itemListElement']);
        } else {
          final text = (node['text'] ?? node['name'] ?? '').toString();
          addText(text);
        }
      } else if (node is List) {
        for (final item in node) {
          walk(item);
        }
      }
    }

    walk(raw);
    return out;
  }

  static int _extractServings(dynamic yieldVal) {
    if (yieldVal == null) return 4;
    final raw = yieldVal is List
        ? (yieldVal.isNotEmpty ? yieldVal.first.toString() : '')
        : yieldVal.toString();
    final match = RegExp(r'\d+').firstMatch(raw);
    if (match == null) return 4;
    final n = int.tryParse(match.group(0)!) ?? 4;
    return n.clamp(1, 48);
  }

  /// Parses ISO 8601 durations like `PT1H25M`, `PT30M`, `P0DT0H15M`.
  static int parseIsoDuration(String raw) {
    if (raw.isEmpty) return 0;
    final m = RegExp(
      r'P(?:\d+Y)?(?:\d+M)?(?:(\d+)D)?T?(?:(\d+)H)?(?:(\d+)M)?',
      caseSensitive: false,
    ).firstMatch(raw.trim());
    if (m == null) return 0;
    final days = int.tryParse(m.group(1) ?? '') ?? 0;
    final hours = int.tryParse(m.group(2) ?? '') ?? 0;
    final mins = int.tryParse(m.group(3) ?? '') ?? 0;
    return days * 1440 + hours * 60 + mins;
  }

  /// Smartly parses any pasted caption, notes, or voice-dictated recipe text
  /// into structured ingredients, steps, times, and servings.
  static ImportedRecipeData parseRecipeText(String rawText) {
    final cleanedLines = rawText
        .replaceAll('\r', '')
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        // Drop pure hashtag lines common on TikTok/IG.
        .where((l) => !RegExp(r'^(#\S+\s*)+$').hasMatch(l))
        .toList();

    if (cleanedLines.isEmpty) return const ImportedRecipeData();

    int prep = 0;
    int cook = 0;
    int servings = 4;
    String section = 'none'; // 'none' | 'ingredients' | 'steps'
    String title = '';
    final ingredients = <Ingredient>[];
    final steps = <RecipeStep>[];

    final ingHeader = RegExp(
      r'^(ingredients?|what you(?:\x27|’)ll need|what you need|shopping list)\s*:?$',
      caseSensitive: false,
    );
    final stepHeader = RegExp(
      r'^(directions?|instructions?|steps?|method|preparation|how to make(?: it)?)\s*:?$',
      caseSensitive: false,
    );

    for (final rawLine in cleanedLines) {
      // Inline hashtags trimmed off the end
      final line = rawLine.replaceAll(RegExp(r'(\s+#[A-Za-z0-9_]+)+\s*$'), '').trim();
      if (line.isEmpty) continue;

      if (ingHeader.hasMatch(line)) {
        section = 'ingredients';
        continue;
      }
      if (stepHeader.hasMatch(line)) {
        section = 'steps';
        continue;
      }

      // Inline time / servings hints
      final prepMatch = RegExp(r'prep(?:\s*time)?\s*[:\-]?\s*(\d+)\s*min', caseSensitive: false)
          .firstMatch(line);
      if (prepMatch != null) prep = int.tryParse(prepMatch.group(1)!) ?? prep;
      final cookMatch = RegExp(r'cook(?:\s*time)?\s*[:\-]?\s*(\d+)\s*min', caseSensitive: false)
          .firstMatch(line);
      if (cookMatch != null) cook = int.tryParse(cookMatch.group(1)!) ?? cook;
      final serveMatch = RegExp(r'(?:serves?|yield|servings?)\s*[:\-]?\s*(\d+)', caseSensitive: false)
          .firstMatch(line);
      if (serveMatch != null) {
        servings = (int.tryParse(serveMatch.group(1)!) ?? 4).clamp(1, 48);
      }

      // Skip pure metadata summary lines (e.g. "Serves 4 • Prep 10 min • Cook 15 min").
      if (section == 'none' && (prepMatch != null || cookMatch != null || serveMatch != null)) {
        final leftoverMeta = line
            .replaceAll(RegExp(r'\b(prep|cook|total)(?:\s*time)?\s*[:\-]?\s*\d+\s*(?:min|mins|minutes|hr|hrs|hours)?', caseSensitive: false), '')
            .replaceAll(RegExp(r'\b(serves?|yield|servings?)\s*[:\-]?\s*\d+', caseSensitive: false), '')
            .replaceAll(RegExp(r'[•·|,\-–—/\s]+'), '');
        if (leftoverMeta.isEmpty) continue;
      }

      final isBullet = RegExp(r'^([•\-*–—]|☐|☑|✓)\s+').hasMatch(line);
      final isNumbered = RegExp(r'^\d+[.)]\s+').hasMatch(line);
      final stripped = line
          .replaceFirst(RegExp(r'^([•\-*–—]|☐|☑|✓)\s+'), '')
          .replaceFirst(RegExp(r'^\d+[.)]\s+'), '')
          .trim();

      if (section == 'ingredients') {
        if (isNumbered && stripped.length > 48) {
          section = 'steps';
          steps.add(
            RecipeStep(
              id: 'txt-step-${steps.length}',
              instruction: stripped,
              timerMinutes: _detectTimerMinutes(stripped),
            ),
          );
        } else {
          ingredients.add(parseIngredientLine(stripped, id: 'txt-ing-${ingredients.length}'));
        }
        continue;
      }

      if (section == 'steps') {
        if (stripped.length >= 4) {
          steps.add(
            RecipeStep(
              id: 'txt-step-${steps.length}',
              instruction: stripped,
              timerMinutes: _detectTimerMinutes(stripped),
            ),
          );
        }
        continue;
      }

      // Auto-detect when there are no explicit headers!
      if (isNumbered && stripped.length > 20) {
        steps.add(
          RecipeStep(
            id: 'txt-step-${steps.length}',
            instruction: stripped,
            timerMinutes: _detectTimerMinutes(stripped),
          ),
        );
      } else if (isBullet || _looksLikeIngredientLine(stripped)) {
        ingredients.add(parseIngredientLine(stripped, id: 'txt-ing-${ingredients.length}'));
      } else if (title.isEmpty && stripped.length <= 72 && !stripped.contains('. ')) {
        title = stripped;
      } else if (stripped.length >= 25) {
        steps.add(
          RecipeStep(
            id: 'txt-step-${steps.length}',
            instruction: stripped,
            timerMinutes: _detectTimerMinutes(stripped),
          ),
        );
      }
    }

    return ImportedRecipeData(
      title: title,
      prepMinutes: prep,
      cookMinutes: cook,
      baseServings: servings,
      ingredients: ingredients,
      steps: steps,
      message: (ingredients.isNotEmpty || steps.isNotEmpty)
          ? 'Found ${ingredients.length} ingredient${ingredients.length == 1 ? '' : 's'} & ${steps.length} step${steps.length == 1 ? '' : 's'}!'
          : '',
    );
  }

  static const _unitAliases = {
    'cup': 'cup',
    'cups': 'cups',
    'c': 'cup',
    'tbsp': 'tbsp',
    'tablespoon': 'tbsp',
    'tablespoons': 'tbsp',
    'tbs': 'tbsp',
    'tsp': 'tsp',
    'teaspoon': 'tsp',
    'teaspoons': 'tsp',
    'oz': 'oz',
    'ounce': 'oz',
    'ounces': 'oz',
    'lb': 'lb',
    'lbs': 'lb',
    'pound': 'lb',
    'pounds': 'lb',
    'g': 'g',
    'gram': 'g',
    'grams': 'g',
    'kg': 'kg',
    'ml': 'ml',
    'clove': 'clove',
    'cloves': 'cloves',
    'can': 'can',
    'cans': 'cans',
    'jar': 'jar',
    'pkg': 'pkg',
    'package': 'pkg',
    'packet': 'packet',
    'pinch': 'pinch',
    'dash': 'dash',
    'slice': 'slice',
    'slices': 'slices',
    'bunch': 'bunch',
    'sprig': 'sprig',
    'sprigs': 'sprigs',
    'stick': 'stick',
    'sticks': 'sticks',
    'head': 'head',
    'stalk': 'stalk',
    'stalks': 'stalks',
  };

  static const _unicodeFractions = {
    '⅛': 0.125,
    '¼': 0.25,
    '⅓': 0.333,
    '½': 0.5,
    '⅔': 0.667,
    '¾': 0.75,
    '⅞': 0.875,
  };

  static bool _looksLikeIngredientLine(String line) {
    if (line.length > 78) return false;
    final startsWithQty = RegExp(r'^(\d|[⅛¼⅓½⅔¾⅞])').hasMatch(line);
    if (!startsWithQty) return false;
    final lower = line.toLowerCase();
    // Avoid mistaking "20 minutes later..." or step sentences for ingredients.
    if (RegExp(r'^\d+\s*(min|minute|minutes|hour|hours|hr|hrs|sec)\b').hasMatch(lower)) {
      return false;
    }
    return true;
  }

  /// Parses a single human-readable ingredient string into a structured [Ingredient].
  static Ingredient parseIngredientLine(String rawLine, {String id = 'ing'}) {
    var text = rawLine.trim().replaceFirst(RegExp(r'^([•\-*–—]|☐|☑|✓)\s+'), '');
    final optional = RegExp(r'\(optional\)|\boptional\b', caseSensitive: false).hasMatch(text);
    text = text.replaceAll(RegExp(r'\s*\(?optional\)?\s*', caseSensitive: false), ' ').trim();

    double? qty;
    String unit = '';
    String notes = '';

    // Match leading number: "1 1/2", "1½", "3/4", "1.5", "2"
    final qtyMatch = RegExp(
      r'^(\d+\s+\d+/\d+|\d+[⅛¼⅓½⅔¾⅞]|\d+/\d+|\d+(?:\.\d+)?|[⅛¼⅓½⅔¾⅞])\s*(?:[-–]\s*\d+(?:\.\d+)?\s*)?',
    ).firstMatch(text);
    if (qtyMatch != null) {
      qty = _parseQuantityToken(qtyMatch.group(1)!);
      text = text.substring(qtyMatch.end).trim();
    }

    // Match unit token
    final unitMatch = RegExp(r'^([A-Za-z]+)\.?\s+(.*)$').firstMatch(text);
    if (unitMatch != null) {
      final candidate = unitMatch.group(1)!.toLowerCase();
      if (_unitAliases.containsKey(candidate)) {
        unit = _unitAliases[candidate]!;
        text = unitMatch.group(2)!.trim();
      }
    }

    // Split trailing comma notes (e.g., "garlic, minced")
    final commaIdx = text.indexOf(',');
    if (commaIdx > 1 && commaIdx < text.length - 2) {
      notes = text.substring(commaIdx + 1).trim();
      text = text.substring(0, commaIdx).trim();
    }

    final name = text.isNotEmpty ? text : rawLine.trim();
    return Ingredient(
      id: id,
      name: name,
      quantity: qty,
      unit: unit,
      aisle: guessAisle(name),
      notes: notes,
      optional: optional,
    );
  }

  static double? _parseQuantityToken(String raw) {
    final s = raw.trim();
    if (_unicodeFractions.containsKey(s)) return _unicodeFractions[s];

    // Mixed unicode: "1½"
    final mixedUni = RegExp(r'^(\d+)([⅛¼⅓½⅔¾⅞])$').firstMatch(s);
    if (mixedUni != null) {
      return (double.tryParse(mixedUni.group(1)!) ?? 0) +
          (_unicodeFractions[mixedUni.group(2)!] ?? 0);
    }

    // Mixed slash: "1 1/2"
    final mixedSlash = RegExp(r'^(\d+)\s+(\d+)/(\d+)$').firstMatch(s);
    if (mixedSlash != null) {
      final whole = double.tryParse(mixedSlash.group(1)!) ?? 0;
      final num = double.tryParse(mixedSlash.group(2)!) ?? 0;
      final den = double.tryParse(mixedSlash.group(3)!) ?? 1;
      return den == 0 ? whole : whole + (num / den);
    }

    // Simple slash: "3/4"
    final slash = RegExp(r'^(\d+)/(\d+)$').firstMatch(s);
    if (slash != null) {
      final num = double.tryParse(slash.group(1)!) ?? 0;
      final den = double.tryParse(slash.group(2)!) ?? 1;
      return den == 0 ? null : num / den;
    }

    return double.tryParse(s);
  }

  static String guessAisle(String name) {
    final n = name.toLowerCase();
    if (RegExp(r'\b(chicken|beef|pork|steak|bacon|sausage|turkey|salmon|shrimp|fish|tuna|lamb)\b')
        .hasMatch(n)) {
      return 'Meat & Seafood';
    }
    if (RegExp(r'\b(milk|cream|butter|cheese|parmesan|mozzarella|cheddar|yogurt|egg|eggs|ricotta|sour cream)\b')
        .hasMatch(n)) {
      return 'Dairy & Eggs';
    }
    if (RegExp(r'\b(garlic|onion|lemon|lime|tomato|basil|parsley|cilantro|pepper|spinach|kale|carrot|celery|potato|avocado|scallion|ginger|mushroom|broccoli|zucchini|herbs?|apple|peach|berry|berries|lettuce)\b')
        .hasMatch(n)) {
      return 'Produce';
    }
    if (RegExp(r'\b(salt|paprika|cumin|oregano|thyme|rosemary|cinnamon|nutmeg|chili|cayenne|turmeric|olive oil|sesame oil|oil|vinegar|soy sauce|peppercorn|red pepper flakes)\b')
        .hasMatch(n)) {
      return 'Spices & Oils';
    }
    if (RegExp(r'\b(bread|bun|buns|roll|rolls|tortilla|baguette|sourdough|pita|croissant)\b')
        .hasMatch(n)) {
      return 'Bakery';
    }
    return 'Pantry';
  }

  static int? _detectTimerMinutes(String stepText) {
    final hrMatch = RegExp(r'(\d+)\s*(?:hour|hours|hr|hrs)\b', caseSensitive: false)
        .firstMatch(stepText);
    final minMatch = RegExp(r'(\d+)\s*(?:minute|minutes|min|mins)\b', caseSensitive: false)
        .firstMatch(stepText);
    int total = 0;
    if (hrMatch != null) total += (int.tryParse(hrMatch.group(1)!) ?? 0) * 60;
    if (minMatch != null) total += int.tryParse(minMatch.group(1)!) ?? 0;
    return total > 0 && total <= 720 ? total : null;
  }

  static String _cleanSocialTitle(String raw) {
    final noTags = raw.replaceAll(RegExp(r'#[A-Za-z0-9_]+'), '').replaceAll(RegExp(r'\s+'), ' ').trim();
    if (noTags.length <= 72) return noTags;
    final firstLine = raw.split('\n').first.replaceAll(RegExp(r'#[A-Za-z0-9_]+'), '').trim();
    if (firstLine.isNotEmpty && firstLine.length <= 72) return firstLine;
    return '${noTags.substring(0, 69).trim()}…';
  }

  static String? _metaContent(String html, String property) {
    final r1 = RegExp(
      '<meta[^>]+(?:property|name)=["\']$property["\'][^>]+content=["\']([^"\']+)["\']',
      caseSensitive: false,
    ).firstMatch(html);
    if (r1 != null) return r1.group(1);
    final r2 = RegExp(
      '<meta[^>]+content=["\']([^"\']+)["\'][^>]+(?:property|name)=["\']$property["\']',
      caseSensitive: false,
    ).firstMatch(html);
    return r2?.group(1);
  }

  static String? _htmlTitle(String html) {
    final m = RegExp(r'<title[^>]*>([\s\S]*?)</title>', caseSensitive: false).firstMatch(html);
    return m?.group(1)?.trim();
  }

  static String _stripHtml(String input) =>
      _decodeHtmlEntities(input.replaceAll(RegExp(r'<[^>]+>'), ' '))
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();

  static String _decodeHtmlEntities(String input) {
    return input
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&#x27;', "'")
        .replaceAll('&frac12;', '½')
        .replaceAll('&frac14;', '¼')
        .replaceAll('&frac34;', '¾');
  }
}
