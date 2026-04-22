/// Single wardrobe piece (top, bottom, or shoes).
enum ClothingCategory { top, bottom, shoes }

class ClothingItem {
  const ClothingItem({
    required this.id,
    required this.name,
    required this.category,
    required this.imageUrl,
    this.localPath,
    this.colors = const [],
    this.outfitTypes = const [],
  });

  final String id;
  final String name;
  final ClothingCategory category;
  /// Remote image (catalog / history). Use [localPath] for user wardrobe photos.
  final String imageUrl;
  /// Device file path from [WardrobeItem]; when set, UI prefers [Image.file].
  final String? localPath;

  bool get hasLocalImage => localPath != null && localPath!.isNotEmpty;
  /// Lowercase color tokens for rule-based matching (e.g. white, navy).
  final List<String> colors;
  /// Tags like casual, party, college.
  final List<String> outfitTypes;
}
