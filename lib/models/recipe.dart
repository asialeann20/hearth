import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';

const String kDefaultCookbookId = 'cb-family-table';
const String kHolidayBakingCookbookId = 'cb-holiday-baking';
const String kAllCookbooksId = '__all__';

const List<int> kCookbookAccentColors = [
  0xFFB54D32, // Terracotta
  0xFF566B54, // Sage Leaf
  0xFFC08D3B, // Antique Gold
  0xFF4B6378, // Slate Blue
  0xFF5A4336, // Espresso Walnut
];

/// Generates an easy-to-read invite code such as `KIN-4F92-8B1C`.
String generateInviteCode() {
  const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final rng = Random.secure();
  String chunk() => List.generate(4, (_) => alphabet[rng.nextInt(alphabet.length)]).join();
  return 'KIN-${chunk()}-${chunk()}';
}

String normalizeInviteCode(String raw) =>
    raw.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '');

class Cookbook {
  const Cookbook({
    required this.id,
    required this.name,
    this.description = '',
    this.accentColorValue = 0xFFB54D32,
    this.ownerId = '',
    this.memberIds = const [],
    this.inviteCode = '',
    required this.createdAt,
  });

  final String id;
  final String name;
  final String description;
  final int accentColorValue;
  final String ownerId;
  final List<String> memberIds;
  final String inviteCode;
  final DateTime createdAt;

  bool isOwnedBy(String userId) => ownerId.isNotEmpty && ownerId == userId;

  bool isAccessibleBy(String userId) =>
      ownerId == userId || memberIds.contains(userId);

  String get inviteLink =>
      inviteCode.isEmpty
          ? 'https://asialeann20.github.io/hearth/'
          : 'https://asialeann20.github.io/hearth/?invite=$inviteCode';

  Cookbook copyWith({
    String? id,
    String? name,
    String? description,
    int? accentColorValue,
    String? ownerId,
    List<String>? memberIds,
    String? inviteCode,
    DateTime? createdAt,
  }) {
    return Cookbook(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      accentColorValue: accentColorValue ?? this.accentColorValue,
      ownerId: ownerId ?? this.ownerId,
      memberIds: memberIds ?? this.memberIds,
      inviteCode: inviteCode ?? this.inviteCode,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'accentColorValue': accentColorValue,
        'ownerId': ownerId,
        'memberIds': memberIds,
        'inviteCode': inviteCode,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Cookbook.fromJson(Map<String, dynamic> json) => Cookbook(
        id: json['id']?.toString() ?? kDefaultCookbookId,
        name: json['name']?.toString() ?? 'My Cookbook',
        description: json['description']?.toString() ?? '',
        accentColorValue: json['accentColorValue'] is int
            ? json['accentColorValue'] as int
            : 0xFFB54D32,
        ownerId: json['ownerId']?.toString() ?? '',
        memberIds: (json['memberIds'] as List?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        inviteCode: (json['inviteCode']?.toString().isNotEmpty ?? false)
            ? normalizeInviteCode(json['inviteCode'].toString())
            : generateInviteCode(),
        createdAt:
            DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
      );
}

/// Standard categories for organizing the family cookbook.
const List<String> kRecipeCategories = [
  'Mains',
  'Baking',
  'Soups',
  'Sides',
  'Salads',
  'Desserts',
  'Breakfast',
  'Drinks',
];

const List<String> kDietaryOptions = [
  'Vegetarian',
  'Vegan',
  'Gluten-Free',
  'Dairy-Free',
  'Nut-Free',
];

const List<String> kOccasionOptions = [
  'Sunday Dinner',
  'Holidays',
  'Weeknight',
  'Comfort Food',
  'Birthdays',
  'Summer Gathering',
  'Lunar New Year',
  'Weekend Morning',
  'Dinner Party',
  'Rainy Day',
];

const List<String> kGroceryAisles = [
  'Produce',
  'Meat & Seafood',
  'Dairy & Eggs',
  'Pantry',
  'Spices & Oils',
  'Bakery',
  'Other',
];

const List<String> kWeekDays = [
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
  'Sat',
  'Sun',
];

const List<String> kWeekDayFullNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const List<String> kMealSlots = [
  'Breakfast',
  'Lunch',
  'Dinner',
  'Dessert',
];

/// Bundled editorial photographs users can also pick for their own recipes.
const Map<String, String> kBundledPhotoAssets = {
  'Sunday Gravy': 'assets/images/sunday_gravy.jpg',
  'Cinnamon Babka': 'assets/images/cinnamon_babka.jpg',
  'Lemon Chicken': 'assets/images/lemon_rosemary_chicken.jpg',
  'Dumpling Soup': 'assets/images/dumpling_soup.jpg',
  'Peach Cobbler': 'assets/images/peach_cobbler.jpg',
  'Miso Eggplant': 'assets/images/miso_eggplant.jpg',
};

/// Formats decimal quantities nicely into kitchen fractions (e.g., 1.5 -> "1½").
String formatQuantity(double? value) {
  if (value == null) return '';
  if (value <= 0) return '';

  final fractions = <double, String>{
    0.125: '⅛',
    0.25: '¼',
    0.333: '⅓',
    0.5: '½',
    0.667: '⅔',
    0.75: '¾',
    0.875: '⅞',
  };

  final whole = value.floor();
  final rem = value - whole;

  if (rem < 0.04) {
    return whole == 0 ? '' : '$whole';
  }
  if (rem > 0.96) {
    return '${whole + 1}';
  }

  String? matchedFraction;
  double smallestDiff = 0.06;
  for (final entry in fractions.entries) {
    final diff = (rem - entry.key).abs();
    if (diff < smallestDiff) {
      smallestDiff = diff;
      matchedFraction = entry.value;
    }
  }

  if (matchedFraction != null) {
    return whole == 0 ? matchedFraction : '$whole$matchedFraction';
  }

  final rounded = (value * 100).round() / 100;
  return rounded == rounded.roundToDouble()
      ? rounded.toInt().toString()
      : rounded.toStringAsFixed(rounded * 10 == (rounded * 10).roundToDouble() ? 1 : 2);
}

String formatMinutes(int minutes) {
  if (minutes <= 0) return '0 min';
  if (minutes < 60) return '$minutes min';
  final hours = minutes ~/ 60;
  final mins = minutes % 60;
  if (mins == 0) return '${hours}h';
  return '${hours}h ${mins}m';
}

class Ingredient {
  const Ingredient({
    required this.id,
    required this.name,
    this.quantity,
    this.unit = '',
    this.aisle = 'Pantry',
    this.notes = '',
    this.optional = false,
  });

  final String id;
  final String name;
  final double? quantity;
  final String unit;
  final String aisle;
  final String notes;
  final bool optional;

  String formatted({double scale = 1.0}) {
    final qty = quantity != null ? formatQuantity(quantity! * scale) : '';
    final buffer = StringBuffer();
    if (qty.isNotEmpty) buffer.write('$qty ');
    if (unit.trim().isNotEmpty) buffer.write('${unit.trim()} ');
    buffer.write(name);
    if (notes.trim().isNotEmpty) buffer.write(', ${notes.trim()}');
    if (optional) buffer.write(' (optional)');
    return buffer.toString().trim();
  }

  String amountLabel({double scale = 1.0}) {
    final qty = quantity != null ? formatQuantity(quantity! * scale) : '';
    final u = unit.trim();
    if (qty.isEmpty && u.isEmpty) return '';
    return [qty, u].where((s) => s.isNotEmpty).join(' ');
  }

  Ingredient copyWith({
    String? id,
    String? name,
    double? quantity,
    String? unit,
    String? aisle,
    String? notes,
    bool? optional,
  }) {
    return Ingredient(
      id: id ?? this.id,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      aisle: aisle ?? this.aisle,
      notes: notes ?? this.notes,
      optional: optional ?? this.optional,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'quantity': quantity,
        'unit': unit,
        'aisle': aisle,
        'notes': notes,
        'optional': optional,
      };

  factory Ingredient.fromJson(Map<String, dynamic> json) => Ingredient(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        quantity: json['quantity'] is num ? (json['quantity'] as num).toDouble() : null,
        unit: json['unit']?.toString() ?? '',
        aisle: json['aisle']?.toString() ?? 'Pantry',
        notes: json['notes']?.toString() ?? '',
        optional: json['optional'] == true,
      );
}

class RecipeStep {
  const RecipeStep({
    required this.id,
    this.title = '',
    required this.instruction,
    this.timerMinutes,
    this.tip = '',
  });

  final String id;
  final String title;
  final String instruction;
  final int? timerMinutes;
  final String tip;

  RecipeStep copyWith({
    String? id,
    String? title,
    String? instruction,
    int? timerMinutes,
    String? tip,
  }) {
    return RecipeStep(
      id: id ?? this.id,
      title: title ?? this.title,
      instruction: instruction ?? this.instruction,
      timerMinutes: timerMinutes ?? this.timerMinutes,
      tip: tip ?? this.tip,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'instruction': instruction,
        'timerMinutes': timerMinutes,
        'tip': tip,
      };

  factory RecipeStep.fromJson(Map<String, dynamic> json) => RecipeStep(
        id: json['id']?.toString() ?? '',
        title: json['title']?.toString() ?? '',
        instruction: json['instruction']?.toString() ?? '',
        timerMinutes: json['timerMinutes'] is num ? (json['timerMinutes'] as num).toInt() : null,
        tip: json['tip']?.toString() ?? '',
      );
}

class FamilyComment {
  const FamilyComment({
    required this.id,
    required this.author,
    required this.text,
    required this.rating,
    required this.createdAt,
  });

  final String id;
  final String author;
  final String text;
  final int rating; // 1..5
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'author': author,
        'text': text,
        'rating': rating,
        'createdAt': createdAt.toIso8601String(),
      };

  factory FamilyComment.fromJson(Map<String, dynamic> json) => FamilyComment(
        id: json['id']?.toString() ?? '',
        author: json['author']?.toString() ?? 'Family Member',
        text: json['text']?.toString() ?? '',
        rating: json['rating'] is num ? (json['rating'] as num).toInt().clamp(1, 5) : 5,
        createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
      );
}

class VariationNote {
  const VariationNote({
    required this.id,
    required this.author,
    required this.label,
    required this.note,
    required this.createdAt,
  });

  final String id;
  final String author;
  final String label;
  final String note;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'author': author,
        'label': label,
        'note': note,
        'createdAt': createdAt.toIso8601String(),
      };

  factory VariationNote.fromJson(Map<String, dynamic> json) => VariationNote(
        id: json['id']?.toString() ?? '',
        author: json['author']?.toString() ?? 'Family Member',
        label: json['label']?.toString() ?? 'Family Twist',
        note: json['note']?.toString() ?? '',
        createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
      );
}

class Recipe {
  const Recipe({
    required this.id,
    this.cookbookId = kDefaultCookbookId,
    required this.title,
    this.subtitle = '',
    required this.contributor,
    this.relationship = '',
    this.originYear,
    required this.category,
    this.occasionTags = const [],
    this.dietaryTags = const [],
    required this.prepMinutes,
    required this.cookMinutes,
    required this.baseServings,
    this.story = '',
    this.imageAsset = '',
    this.sourceUrl = '',
    this.isFavorite = false,
    required this.ingredients,
    required this.steps,
    this.comments = const [],
    this.variations = const [],
    required this.createdAt,
  });

  final String id;
  final String cookbookId;
  final String title;
  final String subtitle;
  final String contributor;
  final String relationship;
  final int? originYear;
  final String category;
  final List<String> occasionTags;
  final List<String> dietaryTags;
  final int prepMinutes;
  final int cookMinutes;
  final int baseServings;
  final String story;
  final String imageAsset;
  final String sourceUrl;
  final bool isFavorite;
  final List<Ingredient> ingredients;
  final List<RecipeStep> steps;
  final List<FamilyComment> comments;
  final List<VariationNote> variations;
  final DateTime createdAt;

  /// Extracts the first http(s) URL from arbitrary share text (TikTok, FB, etc.).
  static String extractFirstUrl(String raw) {
    final match = RegExp(r'https?://[^\s<>"]+').firstMatch(raw.trim());
    if (match == null) return '';
    return match.group(0)!.replaceAll(RegExp(r'[),.;!?]+$'), '');
  }

  /// Friendly platform label for a saved recipe URL.
  static String detectSourcePlatform(String rawUrl) {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null || uri.host.isEmpty) return 'Web Link';
    final host = uri.host.toLowerCase().replaceFirst(RegExp(r'^www\.'), '');
    if (host.contains('tiktok.com')) return 'TikTok';
    if (host.contains('facebook.com') || host.contains('fb.watch') || host == 'fb.com') {
      return 'Facebook';
    }
    if (host.contains('instagram.com') || host.contains('instagr.am')) return 'Instagram';
    if (host.contains('youtube.com') || host == 'youtu.be') return 'YouTube';
    if (host.contains('pinterest.') || host == 'pin.it') return 'Pinterest';
    if (host.contains('reddit.com')) return 'Reddit';
    if (host.contains('threads.net')) return 'Threads';
    return host;
  }

  bool get hasSourceLink => sourceUrl.trim().isNotEmpty;
  String get sourceLabel => detectSourcePlatform(sourceUrl);

  int get totalMinutes => prepMinutes + cookMinutes;

  double get averageRating {
    if (comments.isEmpty) return 0;
    final sum = comments.fold<int>(0, (acc, c) => acc + c.rating);
    return sum / comments.length;
  }

  String get attributionLine {
    final parts = <String>[contributor];
    if (originYear != null) parts.add('Est. $originYear');
    return parts.join(' • ');
  }

  Recipe copyWith({
    String? id,
    String? cookbookId,
    String? title,
    String? subtitle,
    String? contributor,
    String? relationship,
    int? originYear,
    bool clearOriginYear = false,
    String? category,
    List<String>? occasionTags,
    List<String>? dietaryTags,
    int? prepMinutes,
    int? cookMinutes,
    int? baseServings,
    String? story,
    String? imageAsset,
    String? sourceUrl,
    bool? isFavorite,
    List<Ingredient>? ingredients,
    List<RecipeStep>? steps,
    List<FamilyComment>? comments,
    List<VariationNote>? variations,
    DateTime? createdAt,
  }) {
    return Recipe(
      id: id ?? this.id,
      cookbookId: cookbookId ?? this.cookbookId,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      contributor: contributor ?? this.contributor,
      relationship: relationship ?? this.relationship,
      originYear: clearOriginYear ? null : (originYear ?? this.originYear),
      category: category ?? this.category,
      occasionTags: occasionTags ?? this.occasionTags,
      dietaryTags: dietaryTags ?? this.dietaryTags,
      prepMinutes: prepMinutes ?? this.prepMinutes,
      cookMinutes: cookMinutes ?? this.cookMinutes,
      baseServings: baseServings ?? this.baseServings,
      story: story ?? this.story,
      imageAsset: imageAsset ?? this.imageAsset,
      sourceUrl: sourceUrl ?? this.sourceUrl,
      isFavorite: isFavorite ?? this.isFavorite,
      ingredients: ingredients ?? this.ingredients,
      steps: steps ?? this.steps,
      comments: comments ?? this.comments,
      variations: variations ?? this.variations,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'cookbookId': cookbookId,
        'title': title,
        'subtitle': subtitle,
        'contributor': contributor,
        'relationship': relationship,
        'originYear': originYear,
        'category': category,
        'occasionTags': occasionTags,
        'dietaryTags': dietaryTags,
        'prepMinutes': prepMinutes,
        'cookMinutes': cookMinutes,
        'baseServings': baseServings,
        'story': story,
        'imageAsset': imageAsset,
        'sourceUrl': sourceUrl,
        'isFavorite': isFavorite,
        'ingredients': ingredients.map((e) => e.toJson()).toList(),
        'steps': steps.map((e) => e.toJson()).toList(),
        'comments': comments.map((e) => e.toJson()).toList(),
        'variations': variations.map((e) => e.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory Recipe.fromJson(Map<String, dynamic> json) => Recipe(
        id: json['id']?.toString() ?? '',
        cookbookId: (json['cookbookId']?.toString().isNotEmpty ?? false)
            ? json['cookbookId'].toString()
            : kDefaultCookbookId,
        title: json['title']?.toString() ?? 'Untitled Recipe',
        subtitle: json['subtitle']?.toString() ?? '',
        contributor: json['contributor']?.toString() ?? 'Family',
        relationship: json['relationship']?.toString() ?? '',
        originYear: json['originYear'] is num ? (json['originYear'] as num).toInt() : null,
        category: json['category']?.toString() ?? 'Mains',
        occasionTags: (json['occasionTags'] as List?)?.map((e) => e.toString()).toList() ?? const [],
        dietaryTags: (json['dietaryTags'] as List?)?.map((e) => e.toString()).toList() ?? const [],
        prepMinutes: json['prepMinutes'] is num ? (json['prepMinutes'] as num).toInt() : 15,
        cookMinutes: json['cookMinutes'] is num ? (json['cookMinutes'] as num).toInt() : 30,
        baseServings: json['baseServings'] is num ? (json['baseServings'] as num).toInt().clamp(1, 100) : 4,
        story: json['story']?.toString() ?? '',
        imageAsset: json['imageAsset']?.toString() ?? '',
        sourceUrl: json['sourceUrl']?.toString() ?? '',
        isFavorite: json['isFavorite'] == true,
        ingredients: (json['ingredients'] as List?)
                ?.whereType<Map<String, dynamic>>()
                .map(Ingredient.fromJson)
                .toList() ??
            const [],
        steps: (json['steps'] as List?)
                ?.whereType<Map<String, dynamic>>()
                .map(RecipeStep.fromJson)
                .toList() ??
            const [],
        comments: (json['comments'] as List?)
                ?.whereType<Map<String, dynamic>>()
                .map(FamilyComment.fromJson)
                .toList() ??
            const [],
        variations: (json['variations'] as List?)
                ?.whereType<Map<String, dynamic>>()
                .map(VariationNote.fromJson)
                .toList() ??
            const [],
        createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
      );

  /// Plain-text recipe card suitable for messaging apps or email.
  String toShareText({int? servings}) {
    final targetServings = servings ?? baseServings;
    final scale = targetServings / baseServings;
    final b = StringBuffer();
    b.writeln('✦ $title ✦');
    b.writeln('From the kitchen of $contributor${originYear != null ? ' (Est. $originYear)' : ''}');
    if (sourceUrl.isNotEmpty) {
      b.writeln('Original link ($sourceLabel): $sourceUrl');
    }
    b.writeln('Serves $targetServings  •  Prep ${formatMinutes(prepMinutes)}  •  Cook ${formatMinutes(cookMinutes)}');
    if (story.isNotEmpty) {
      b.writeln('\n"$story"');
    }
    b.writeln('\nINGREDIENTS');
    for (final ing in ingredients) {
      b.writeln('• ${ing.formatted(scale: scale)}');
    }
    b.writeln('\nDIRECTIONS');
    for (var i = 0; i < steps.length; i++) {
      final step = steps[i];
      final titlePart = step.title.isNotEmpty ? '${step.title}: ' : '';
      b.writeln('${i + 1}. $titlePart${step.instruction}');
    }
    if (variations.isNotEmpty) {
      b.writeln('\nFAMILY VARIATIONS');
      for (final v in variations) {
        b.writeln('– ${v.label} (${v.author}): ${v.note}');
      }
    }
    b.writeln('\nShared via Kin Family Cookbook');
    return b.toString().trim();
  }

  /// Generates a compact shareable link carrying the recipe payload.
  /// Works completely offline without a backend server.
  String toShareLink() {
    final rawBytes = utf8.encode(jsonEncode(toJson()));
    final compressed = kIsWeb ? rawBytes : gzip.encode(rawBytes);
    final prefix = kIsWeb ? 'r1_' : 'rz1_';
    final encoded = '$prefix${base64Url.encode(compressed).replaceAll('=', '')}';
    return 'https://asialeann20.github.io/hearth/#recipe=$encoded';
  }

  /// Decodes a recipe from a share link, raw payload, or JSON string.
  static Recipe? tryDecodeSharedPayload(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;

    // 1. Try direct JSON object
    if (trimmed.startsWith('{')) {
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map<String, dynamic>) {
          return Recipe.fromJson(decoded);
        }
      } catch (_) {}
    }

    // 2. Try extracting #recipe=... or ?data=... payload
    String token = trimmed;
    final hashIndex = trimmed.indexOf('#recipe=');
    final queryIndex = trimmed.indexOf('recipe=');
    if (hashIndex != -1) {
      token = trimmed.substring(hashIndex + '#recipe='.length).split('&').first;
    } else if (queryIndex != -1) {
      token = trimmed.substring(queryIndex + 'recipe='.length).split('&').first;
    }

    try {
      String b64;
      bool isGzip = false;
      if (token.startsWith('rz1_')) {
        isGzip = true;
        b64 = token.substring(4);
      } else if (token.startsWith('r1_')) {
        b64 = token.substring(3);
      } else {
        b64 = token;
      }

      final padLen = (4 - b64.length % 4) % 4;
      final bytes = base64Url.decode(b64 + ('=' * padLen));
      final jsonBytes = (!kIsWeb && isGzip) ? gzip.decode(bytes) : bytes;
      final map = jsonDecode(utf8.decode(jsonBytes));
      if (map is Map<String, dynamic>) {
        return Recipe.fromJson(map);
      }
    } catch (_) {
      return null;
    }
    return null;
  }
}

class MealPlanEntry {
  const MealPlanEntry({
    required this.id,
    required this.dayIndex,
    required this.slot,
    required this.recipeId,
    required this.servings,
  });

  final String id;
  final int dayIndex; // 0 = Mon .. 6 = Sun
  final String slot;
  final String recipeId;
  final int servings;

  MealPlanEntry copyWith({
    String? id,
    int? dayIndex,
    String? slot,
    String? recipeId,
    int? servings,
  }) {
    return MealPlanEntry(
      id: id ?? this.id,
      dayIndex: dayIndex ?? this.dayIndex,
      slot: slot ?? this.slot,
      recipeId: recipeId ?? this.recipeId,
      servings: servings ?? this.servings,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'dayIndex': dayIndex,
        'slot': slot,
        'recipeId': recipeId,
        'servings': servings,
      };

  factory MealPlanEntry.fromJson(Map<String, dynamic> json) => MealPlanEntry(
        id: json['id']?.toString() ?? '',
        dayIndex: (json['dayIndex'] is num ? (json['dayIndex'] as num).toInt() : 0).clamp(0, 6),
        slot: json['slot']?.toString() ?? 'Dinner',
        recipeId: json['recipeId']?.toString() ?? '',
        servings: (json['servings'] is num ? (json['servings'] as num).toInt() : 4).clamp(1, 100),
      );
}

class GroceryItem {
  const GroceryItem({
    required this.id,
    required this.name,
    this.quantity,
    this.unit = '',
    this.aisle = 'Other',
    this.checked = false,
    this.sources = const [],
  });

  final String id;
  final String name;
  final double? quantity;
  final String unit;
  final String aisle;
  final bool checked;
  final List<String> sources;

  String get displayText {
    final qty = quantity != null ? formatQuantity(quantity) : '';
    final u = unit.trim();
    final parts = [if (qty.isNotEmpty) qty, if (u.isNotEmpty) u, name];
    return parts.join(' ').trim();
  }

  GroceryItem copyWith({
    String? id,
    String? name,
    double? quantity,
    String? unit,
    String? aisle,
    bool? checked,
    List<String>? sources,
  }) {
    return GroceryItem(
      id: id ?? this.id,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      aisle: aisle ?? this.aisle,
      checked: checked ?? this.checked,
      sources: sources ?? this.sources,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'quantity': quantity,
        'unit': unit,
        'aisle': aisle,
        'checked': checked,
        'sources': sources,
      };

  factory GroceryItem.fromJson(Map<String, dynamic> json) => GroceryItem(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        quantity: json['quantity'] is num ? (json['quantity'] as num).toDouble() : null,
        unit: json['unit']?.toString() ?? '',
        aisle: json['aisle']?.toString() ?? 'Other',
        checked: json['checked'] == true,
        sources: (json['sources'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      );
}
