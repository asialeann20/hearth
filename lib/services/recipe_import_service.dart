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

    // 1. TikTok full page JSON (__UNIVERSAL_DATA_FOR_REHYDRATION__) + free WebVTT
    //    spoken audio transcript! (Falls back to public oEmbed if blocked.)
    if (lower.contains('tiktok.com')) {
      final tikTokData = await _fetchTikTokFull(httpClient, url);
      if (tikTokData != null) return tikTokData;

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
            if (rawTitle.isNotEmpty || thumb.isNotEmpty) {
              final parsed = parseRecipeText(rawTitle);
              final cleanTitle = _cleanSocialTitle(rawTitle);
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
                message: parsed.hasRecipeDetails
                    ? 'Grabbed photo, title, ${parsed.ingredients.length} ingredients & ${parsed.steps.length} steps from TikTok!'
                    : 'Got title & photo from TikTok! Paste the video caption (or tap the mic 🎤) below to pull out ingredients & steps.',
              );
            }
          }
        }
      } catch (_) {}
      return ImportedRecipeData(
        sourceUrl: url,
        platform: platform,
        contributor: 'TikTok',
        message: kIsWeb
            ? 'TikTok blocks direct reading in web browsers. Try this link in the iPhone app, or paste the caption below!'
            : 'TikTok blocked auto-reading this link. Paste the video caption (or tap the mic 🎤) below and Kin will sort the ingredients & steps!',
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

  static const _desktopHeaders = {
    'User-Agent':
        'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36',
    'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
    'Accept-Language': 'en-US,en;q=0.9',
  };

  /// Fetches full TikTok video data (caption, inline ingredients, creator, cover
  /// photo, and free ASR WebVTT spoken-audio transcript). Returns null if blocked.
  static Future<ImportedRecipeData?> _fetchTikTokFull(
    http.Client httpClient,
    String url,
  ) async {
    if (kIsWeb) return null; // Browser CORS blocks direct TikTok HTML fetches.
    try {
      final res = await httpClient
          .get(Uri.parse(url), headers: _desktopHeaders)
          .timeout(const Duration(seconds: 12));
      if (res.statusCode < 200 || res.statusCode >= 300) return null;

      final parsedPair = parseTikTokHtml(res.body, sourceUrl: url);
      if (parsedPair == null) return null;

      var data = parsedPair.data;
      final vttUrl = parsedPair.vttUrl;

      // Download free TikTok auto-captions (spoken audio transcript!) if available.
      String transcript = '';
      if (vttUrl.isNotEmpty) {
        try {
          final vttRes = await httpClient
              .get(Uri.parse(vttUrl), headers: _desktopHeaders)
              .timeout(const Duration(seconds: 8));
          if (vttRes.statusCode >= 200 && vttRes.statusCode < 300) {
            transcript = parseWebVtt(vttRes.body);
          }
        } catch (_) {}
      }

      if (transcript.isNotEmpty) {
        final audioSteps = _transcriptToSteps(transcript);
        final finalSteps = data.steps.isNotEmpty ? data.steps : audioSteps;
        final finalStory = data.story.isNotEmpty
            ? data.story
            : (data.ingredients.isEmpty ? transcript : '');

        data = ImportedRecipeData(
          title: data.title,
          contributor: data.contributor,
          imageAsset: data.imageAsset,
          sourceUrl: data.sourceUrl,
          platform: data.platform,
          prepMinutes: data.prepMinutes,
          cookMinutes: data.cookMinutes,
          baseServings: data.baseServings,
          story: finalStory,
          ingredients: data.ingredients,
          steps: finalSteps,
          fetchedMetadata: true,
          message: data.ingredients.isNotEmpty
              ? 'Grabbed photo, ${data.ingredients.length} ingredients & ${finalSteps.length} steps from TikTok (caption + audio)!'
              : 'Got photo, title & spoken audio transcript from TikTok (${finalSteps.length} steps)!',
        );
      }

      return data;
    } catch (_) {
      return null;
    }
  }

  /// Parses TikTok's `__UNIVERSAL_DATA_FOR_REHYDRATION__` script block.
  static ({ImportedRecipeData data, String vttUrl})? parseTikTokHtml(
    String html, {
    required String sourceUrl,
  }) {
    final m = RegExp(
      r'<script[^>]*id="__UNIVERSAL_DATA_FOR_REHYDRATION__"[^>]*>([\s\S]*?)</script>',
      caseSensitive: false,
    ).firstMatch(html);
    if (m == null) return null;

    try {
      final root = jsonDecode(m.group(1) ?? '');
      if (root is! Map<String, dynamic>) return null;
      final scope = root['__DEFAULT_SCOPE__'];
      if (scope is! Map<String, dynamic>) return null;
      final detail = scope['webapp.video-detail'];
      if (detail is! Map<String, dynamic>) return null;
      final item = detail['itemInfo']?['itemStruct'];
      if (item is! Map<String, dynamic>) return null;

      final desc = _decodeHtmlEntities(item['desc']?.toString() ?? '').trim();
      final authorMap = item['author'] as Map<String, dynamic>?;
      final uniqueId = authorMap?['uniqueId']?.toString().trim() ?? '';
      final nickname = authorMap?['nickname']?.toString().trim() ?? '';
      final contributor = uniqueId.isNotEmpty
          ? '@$uniqueId'
          : (nickname.isNotEmpty ? nickname : 'TikTok');

      final videoMap = item['video'] as Map<String, dynamic>?;
      final cover = (videoMap?['cover'] ?? videoMap?['originCover'] ?? '').toString().trim();

      String vttUrl = '';
      final subs = videoMap?['subtitleInfos'];
      if (subs is List) {
        for (final s in subs) {
          if (s is Map<String, dynamic>) {
            final lang = s['LanguageCodeName']?.toString().toLowerCase() ?? '';
            final format = s['Format']?.toString().toLowerCase() ?? '';
            final u = s['Url']?.toString().trim() ?? '';
            if (u.isNotEmpty && format.contains('vtt')) {
              if (lang.contains('eng')) {
                vttUrl = u;
                break;
              }
              if (vttUrl.isEmpty) vttUrl = u;
            }
          }
        }
      }

      if (desc.isEmpty && cover.isEmpty) return null;

      // Try inline single-line TikTok caption parser first (handles "Full Ingredient List: 1 lb ..."),
      // then fall back to multi-line parseRecipeText.
      final parsedInline = parseInlineRecipeCaption(desc);
      final parsedLines = parseRecipeText(desc);
      final best = parsedInline.ingredients.length >= parsedLines.ingredients.length
          ? parsedInline
          : parsedLines;

      final title = best.title.isNotEmpty
          ? best.title
          : _cleanSocialTitle(desc);

      final data = ImportedRecipeData(
        title: title.isNotEmpty ? title : 'TikTok Recipe to Try',
        contributor: contributor,
        imageAsset: cover,
        sourceUrl: sourceUrl,
        platform: 'TikTok',
        prepMinutes: best.prepMinutes,
        cookMinutes: best.cookMinutes,
        baseServings: best.baseServings,
        story: best.story,
        ingredients: best.ingredients,
        steps: best.steps,
        fetchedMetadata: true,
        message: best.hasRecipeDetails
            ? 'Grabbed photo, ${best.ingredients.length} ingredients & ${best.steps.length} steps from TikTok!'
            : 'Got title & photo from TikTok! Paste the video caption or check the spoken transcript below.',
      );

      return (data: data, vttUrl: vttUrl);
    } catch (_) {
      return null;
    }
  }

  /// Splits single-line social captions (very common on TikTok/IG where newlines
  /// get collapsed to spaces!) such as:
  /// `Classic Beef Rotel Dip ... Full Ingredient List: 1 lb beef 8 oz cream cheese ... Recipe tips: ...`
  static ImportedRecipeData parseInlineRecipeCaption(String raw) {
    final normalized = raw
        .replaceAll('\r', ' ')
        .replaceAll('\n', ' ')
        .replaceAll(RegExp(r'#[A-Za-z0-9_]+'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (normalized.isEmpty) return const ImportedRecipeData();

    // Extract title from beginning (before first emoji/punctuation/header phrase)
    final headerRegex = RegExp(
      r'\b(?:full\s+ingredient\s+list|ingredient\s+list|ingredients?|what\s+you(?:\x27|’)?ll\s+need|what\s+you\s+need)\s*:',
      caseSensitive: false,
    );
    final headerMatch = headerRegex.firstMatch(normalized);
    if (headerMatch == null) {
      return const ImportedRecipeData();
    }

    final intro = normalized.substring(0, headerMatch.start).trim();
    final title = _extractShortTitleFromIntro(intro);

    final afterHeader = normalized.substring(headerMatch.end).trim();

    // Separate trailing "Recipe tips:" / "Tips:" / "Instructions:" / "Directions:" / "Notes:"
    final tailRegex = RegExp(
      r'\b(?:recipe\s+tips?|tips?|notes?|directions?|instructions?|steps?|method)\s*:',
      caseSensitive: false,
    );
    final tailMatch = tailRegex.firstMatch(afterHeader);

    final ingBlob = tailMatch != null
        ? afterHeader.substring(0, tailMatch.start).trim()
        : afterHeader;
    final tailBlob = tailMatch != null
        ? afterHeader.substring(tailMatch.end).trim()
        : '';

    final ingredients = _splitInlineIngredients(ingBlob);
    String story = '';
    final steps = <RecipeStep>[];
    if (tailBlob.isNotEmpty) {
      final tailLabel = tailMatch!.group(0)!.toLowerCase();
      if (tailLabel.contains('direction') ||
          tailLabel.contains('instruction') ||
          tailLabel.contains('step') ||
          tailLabel.contains('method')) {
        steps.addAll(_transcriptToSteps(tailBlob));
      } else {
        story = tailBlob;
      }
    }

    return ImportedRecipeData(
      title: title,
      story: story,
      ingredients: ingredients,
      steps: steps,
      message: ingredients.isNotEmpty
          ? 'Found ${ingredients.length} ingredients!'
          : '',
    );
  }

  static String _extractShortTitleFromIntro(String intro) {
    if (intro.isEmpty) return '';
    // Cut at the first sentence end or emoji burst if there's a longer intro blurb.
    final splitMatch = RegExp(r'([!.?]|[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}])', unicode: true)
        .firstMatch(intro);
    final candidate = splitMatch != null
        ? intro.substring(0, splitMatch.start).trim()
        : intro;
    if (candidate.isNotEmpty && candidate.length <= 64) return candidate;
    return intro.length <= 64 ? intro : '${intro.substring(0, 61).trim()}…';
  }

  static List<Ingredient> _splitInlineIngredients(String blob) {
    if (blob.isEmpty) return const [];
    // Insert a delimiter before each new ingredient quantity + kitchen unit/size
    // (avoid splitting "2 10 oz rotel tomato cans" between "2" and "10 oz").
    final boundaryRegex = RegExp(
      r'\s+(?=(?:\d+(?:\s*[-–/]\s*\d+)?|[⅛¼⅓½⅔¾⅞])\s+(?:lbs?|pounds?|oz|ounces?|cups?|tbsp|tablespoons?|tsp|teaspoons?|g|grams?|kg|ml|cloves?|cans?|jars?|pkg|packages?|packets?|pinch(?:es)?|dash(?:es)?|slices?|bunches?|sprigs?|sticks?|heads?|stalks?|medium|large|small|jalape\w*|whole|fresh|red|green|yellow|white|black|\d+\s*(?:oz|ounce|lb|g|ml))\b)',
      caseSensitive: false,
    );

    final parts = blob
        .split(boundaryRegex)
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();

    final out = <Ingredient>[];
    for (var i = 0; i < parts.length; i++) {
      // Skip stray tiny tokens like "2" that preceded "10 oz ..."
      if (RegExp(r'^\d+$').hasMatch(parts[i]) && i + 1 < parts.length) {
        parts[i + 1] = '${parts[i]} ${parts[i + 1]}';
        continue;
      }
      out.add(parseIngredientLine(parts[i], id: 'tt-ing-${out.length}'));
    }
    return out;
  }

  /// Strips WebVTT timestamps/headers and returns clean spoken text.
  static String parseWebVtt(String rawVtt) {
    final lines = rawVtt
        .replaceAll('\r', '')
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .where((l) => !l.startsWith('WEBVTT'))
        .where((l) => !l.startsWith('NOTE'))
        .where((l) => !l.contains('-->'))
        .where((l) => !RegExp(r'^\d+$').hasMatch(l))
        .toList();

    final joined = lines.join(' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    return _decodeHtmlEntities(joined);
  }

  static List<RecipeStep> _transcriptToSteps(String transcript) {
    if (transcript.trim().isEmpty) return const [];
    final sentences = transcript
        .split(RegExp(r'(?<=[.!?])\s+'))
        .map((s) => s.trim())
        .where((s) => s.length >= 12)
        .toList();
    if (sentences.isEmpty) {
      return [
        RecipeStep(
          id: 'aud-step-0',
          instruction: transcript.trim(),
          timerMinutes: _detectTimerMinutes(transcript),
        ),
      ];
    }

    // Group sentences into crisp readable step chunks (max ~8 steps).
    final steps = <RecipeStep>[];
    final perStep = sentences.length <= 6 ? 1 : (sentences.length / 6).ceil();
    for (var i = 0; i < sentences.length; i += perStep) {
      final chunk = sentences.skip(i).take(perStep).join(' ').trim();
      if (chunk.isEmpty) continue;
      steps.add(
        RecipeStep(
          id: 'aud-step-${steps.length}',
          instruction: chunk,
          timerMinutes: _detectTimerMinutes(chunk),
        ),
      );
    }
    return steps;
  }
}
