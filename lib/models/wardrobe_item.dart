/// Section in My Wardrobe: tops, bottoms, or shoes.
enum WardrobeSection {
  top,
  bottom,
  shoes,
}

extension WardrobeSectionLabel on WardrobeSection {
  String get title {
    switch (this) {
      case WardrobeSection.top:
        return 'Top';
      case WardrobeSection.bottom:
        return 'Bottom';
      case WardrobeSection.shoes:
        return 'Shoes';
    }
  }

  /// User-facing labels (shirt / pant / shoes).
  String get uploadLabel {
    switch (this) {
      case WardrobeSection.top:
        return 'Shirt / Top';
      case WardrobeSection.bottom:
        return 'Pant / Bottom';
      case WardrobeSection.shoes:
        return 'Shoes';
    }
  }
}

/// One user-uploaded clothing photo stored on device.
class WardrobeItem {
  const WardrobeItem({
    required this.id,
    required this.name,
    required this.section,
    required this.localPath,
    required this.createdAt,
  });

  final String id;
  final String name;
  final WardrobeSection section;
  final String localPath;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'section': section.name,
        'localPath': localPath,
        'createdAt': createdAt.toIso8601String(),
      };

  factory WardrobeItem.fromJson(Map<String, dynamic> json) {
    return WardrobeItem(
      id: json['id'] as String,
      name: json['name'] as String,
      section: WardrobeSection.values.firstWhere(
        (s) => s.name == json['section'],
        orElse: () => WardrobeSection.top,
      ),
      localPath: json['localPath'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
