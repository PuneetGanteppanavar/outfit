import 'clothing_item.dart';

/// One complete outfit: top + bottom + shoes with a display label.
class OutfitSuggestion {
  const OutfitSuggestion({
    required this.id,
    required this.title,
    required this.top,
    required this.bottom,
    required this.shoes,
    required this.event,
  });

  final String id;
  final String title;
  final ClothingItem top;
  final ClothingItem bottom;
  final ClothingItem shoes;
  final String event;

  /// Stable key for deduplication (retry must not repeat).
  String get combinationKey => '${top.id}|${bottom.id}|${shoes.id}';

  /// Firestore payload (server sets `createdAt` in [OutfitHistoryService]).
  Map<String, dynamic> toFirestoreMap() {
    return {
      'id': id,
      'title': title,
      'event': event,
      'topId': top.id,
      'bottomId': bottom.id,
      'shoesId': shoes.id,
      'topImageUrl': top.imageUrl,
      'bottomImageUrl': bottom.imageUrl,
      'shoesImageUrl': shoes.imageUrl,
    };
  }

  /// Local JSON / prefs (includes client timestamp).
  Map<String, dynamic> toJson() {
    return {
      ...toFirestoreMap(),
      'createdAt': DateTime.now().toIso8601String(),
    };
  }

  factory OutfitSuggestion.fromJson(Map<String, dynamic> json) {
    return OutfitSuggestion(
      id: json['id'] as String,
      title: json['title'] as String,
      event: json['event'] as String,
      top: ClothingItem(
        id: json['topId'] as String,
        name: '',
        category: ClothingCategory.top,
        imageUrl: json['topImageUrl'] as String,
      ),
      bottom: ClothingItem(
        id: json['bottomId'] as String,
        name: '',
        category: ClothingCategory.bottom,
        imageUrl: json['bottomImageUrl'] as String,
      ),
      shoes: ClothingItem(
        id: json['shoesId'] as String,
        name: '',
        category: ClothingCategory.shoes,
        imageUrl: json['shoesImageUrl'] as String,
      ),
    );
  }
}
