import 'dart:math';

import '../models/clothing_item.dart';
import '../models/outfit_suggestion.dart';
import '../models/wardrobe_item.dart';
import 'ai_service.dart';
import 'clothing_catalog.dart';

/// Event keywords mapped to rule-based tags.
const Map<String, List<String>> _eventKeywords = {
  'college': ['college', 'school', 'class', 'campus', 'study'],
  'party': ['party', 'night', 'club', 'birthday', 'celebration'],
  'casual': ['casual', 'coffee', 'brunch', 'weekend', 'daily', 'walk'],
};

/// Hybrid outfit engine: **AI wardrobe picks** (if [aiService] + API key), else rules + catalog.
class OutfitGenerationService {
  OutfitGenerationService({
    Random? random,
    AiService? aiService,
  })  : _random = random ?? Random(),
        _aiService = aiService;

  final Random _random;
  final AiService? _aiService;

  Future<List<OutfitSuggestion>?> fetchAiOutfitCombinations({
    required List<WardrobeItem> wardrobeItems,
    required String eventTag,
    required String eventQuery,
    required Set<String> excludeCombinationKeys,
  }) async {
    final ai = _aiService;
    if (ai == null) return null;

    final tops =
        wardrobeItems.where((w) => w.section == WardrobeSection.top).length;
    final bottoms =
        wardrobeItems.where((w) => w.section == WardrobeSection.bottom).length;
    final shoes =
        wardrobeItems.where((w) => w.section == WardrobeSection.shoes).length;
    if (tops < 1 || bottoms < 1 || shoes < 1) return null;

    try {
      final picks = await ai.pickMatchingOutfitsFromWardrobe(
        items: wardrobeItems,
        occasion: eventQuery.trim().isEmpty ? eventTag : eventQuery,
        eventLabel: eventTag,
        desiredCount: 2,
        excludeCombinationKeys: excludeCombinationKeys,
      );
      if (picks.length >= 2) return picks;
      return null;
    } catch (_) {
      return null;
    }
  }

  String normalizeEvent(String raw) {
    final lower = raw.toLowerCase().trim();
    if (lower.isEmpty) return 'casual';
    for (final entry in _eventKeywords.entries) {
      for (final word in entry.value) {
        if (lower.contains(word)) return entry.key;
      }
    }
    return 'casual';
  }

  ClothingItem _fromWardrobe(WardrobeItem w) {
    final cat = switch (w.section) {
      WardrobeSection.top => ClothingCategory.top,
      WardrobeSection.bottom => ClothingCategory.bottom,
      WardrobeSection.shoes => ClothingCategory.shoes,
    };
    return ClothingItem(
      id: 'w_${w.id}',
      name: w.name,
      category: cat,
      imageUrl: '',
      localPath: w.localPath,
      colors: const [],
      outfitTypes: const ['casual', 'college', 'party'],
    );
  }

  /// All top × bottom × shoe combos from **My Wardrobe** uploads.
  List<({ClothingItem top, ClothingItem bottom, ClothingItem shoes})>
      _wardrobeTriples(List<WardrobeItem> items) {
    final tops =
        items.where((w) => w.section == WardrobeSection.top).map(_fromWardrobe).toList();
    final bottoms =
        items.where((w) => w.section == WardrobeSection.bottom).map(_fromWardrobe).toList();
    final shoes =
        items.where((w) => w.section == WardrobeSection.shoes).map(_fromWardrobe).toList();

    if (tops.isEmpty || bottoms.isEmpty || shoes.isEmpty) return [];

    final triples =
        <({ClothingItem top, ClothingItem bottom, ClothingItem shoes})>[];
    for (final t in tops) {
      for (final b in bottoms) {
        for (final s in shoes) {
          if (_colorsCompatible(t, b, s)) {
            triples.add((top: t, bottom: b, shoes: s));
          }
        }
      }
    }
    return triples;
  }

  List<({ClothingItem top, ClothingItem bottom, ClothingItem shoes})>
      _candidateTriples(String eventTag) {
    bool matchesEvent(ClothingItem item) =>
        item.outfitTypes.contains(eventTag);

    final tops = ClothingCatalog.tops.where(matchesEvent).toList();
    final bottoms = ClothingCatalog.bottoms.where(matchesEvent).toList();
    final shoes = ClothingCatalog.shoesList.where(matchesEvent).toList();

    final triples =
        <({ClothingItem top, ClothingItem bottom, ClothingItem shoes})>[];
    for (final t in tops) {
      for (final b in bottoms) {
        for (final s in shoes) {
          if (_colorsCompatible(t, b, s) && _typesAligned(eventTag, t, b, s)) {
            triples.add((top: t, bottom: b, shoes: s));
          }
        }
      }
    }
    return triples;
  }

  List<({ClothingItem top, ClothingItem bottom, ClothingItem shoes})>
      _allTriplesRelaxed(String eventTag) {
    final triples =
        <({ClothingItem top, ClothingItem bottom, ClothingItem shoes})>[];
    for (final t in ClothingCatalog.tops) {
      for (final b in ClothingCatalog.bottoms) {
        for (final s in ClothingCatalog.shoesList) {
          if (_colorsCompatible(t, b, s)) {
            triples.add((top: t, bottom: b, shoes: s));
          }
        }
      }
    }
    return triples;
  }

  bool _colorsCompatible(
    ClothingItem top,
    ClothingItem bottom,
    ClothingItem shoe,
  ) {
    final all = <String>{...top.colors, ...bottom.colors, ...shoe.colors};
    if (all.isEmpty) return true;
    if (all.length > 7) return false;
    return true;
  }

  bool _typesAligned(
    String eventTag,
    ClothingItem top,
    ClothingItem bottom,
    ClothingItem shoe,
  ) {
    return top.outfitTypes.contains(eventTag) &&
        bottom.outfitTypes.contains(eventTag) &&
        shoe.outfitTypes.contains(eventTag);
  }

  String _titleForTriple(
    ClothingItem top,
    ClothingItem bottom,
    String eventTag,
  ) {
    final vibe = switch (eventTag) {
      'party' => 'Chic & Bold',
      'college' => 'Campus Ready',
      _ => 'Sweet & Casual',
    };
    return '$vibe · ${top.name.split(' ').first}';
  }

  OutfitSuggestion _toSuggestion(
    ({ClothingItem top, ClothingItem bottom, ClothingItem shoes}) t,
    String eventTag,
  ) {
    return OutfitSuggestion(
      id: 'outfit_${_random.nextInt(1 << 30)}',
      title: _titleForTriple(t.top, t.bottom, eventTag),
      top: t.top,
      bottom: t.bottom,
      shoes: t.shoes,
      event: eventTag,
    );
  }

  /// Prefers **My Wardrobe** combinations; fills with catalog if fewer than 2.
  Future<List<OutfitSuggestion>> generateTwoOutfits({
    required String eventQuery,
    required Set<String> excludeKeys,
    List<WardrobeItem> wardrobeItems = const [],
  }) async {
    final eventTag = normalizeEvent(eventQuery);

    var wardrobeTriples = _wardrobeTriples(wardrobeItems);
    wardrobeTriples.shuffle(_random);

    var catalogTriples = _candidateTriples(eventTag);
    if (catalogTriples.isEmpty) {
      catalogTriples = _allTriplesRelaxed(eventTag);
    }
    catalogTriples.shuffle(_random);

    final ai = await fetchAiOutfitCombinations(
      wardrobeItems: wardrobeItems,
      eventTag: eventTag,
      eventQuery: eventQuery,
      excludeCombinationKeys: excludeKeys,
    );
    if (ai != null && ai.length >= 2) {
      return ai.take(2).toList();
    }

    final results = <OutfitSuggestion>[];

    void addFromTriples(
      List<({ClothingItem top, ClothingItem bottom, ClothingItem shoes})> triples,
    ) {
      for (final t in triples) {
        if (results.length >= 2) return;
        final key = '${t.top.id}|${t.bottom.id}|${t.shoes.id}';
        if (excludeKeys.contains(key)) continue;
        if (results.any((r) => r.combinationKey == key)) continue;
        results.add(_toSuggestion(t, eventTag));
      }
    }

    // 1) User wardrobe first (real photos).
    addFromTriples(wardrobeTriples);

    // 2) Sample catalog to reach 2 ideas.
    addFromTriples(catalogTriples);

    if (results.length < 2) {
      var all = _candidateTriples(eventTag);
      if (all.isEmpty) all = _allTriplesRelaxed(eventTag);
      all.shuffle(_random);
      addFromTriples(all);
    }

    return results;
  }
}
