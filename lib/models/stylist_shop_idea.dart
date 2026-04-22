/// One “shop online” look from the AI Stylist (Gemini JSON).
class StylistShopIdea {
  const StylistShopIdea({
    required this.id,
    required this.title,
    required this.hook,
    required this.pieces,
    required this.stylingTips,
  });

  final String id;
  final String title;
  final String hook;
  final List<ShopPiece> pieces;
  final String stylingTips;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'hook': hook,
        'pieces': pieces.map((e) => e.toJson()).toList(),
        'stylingTips': stylingTips,
      };

  factory StylistShopIdea.fromJson(Map<String, dynamic> json) {
    final rawPieces = json['pieces'] as List<dynamic>? ?? [];
    final rawId = json['id'];
    final idStr = rawId == null
        ? DateTime.now().millisecondsSinceEpoch.toString()
        : rawId.toString();
    return StylistShopIdea(
      id: idStr,
      title: json['title'] as String? ?? 'Look',
      hook: json['hook'] as String? ?? '',
      pieces: rawPieces
          .map((e) => ShopPiece.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      stylingTips: json['stylingTips'] as String? ?? '',
    );
  }
}

class ShopPiece {
  const ShopPiece({
    required this.role,
    required this.description,
    required this.searchKeywords,
  });

  final String role;
  final String description;
  final String searchKeywords;

  Map<String, dynamic> toJson() => {
        'role': role,
        'description': description,
        'searchKeywords': searchKeywords,
      };

  factory ShopPiece.fromJson(Map<String, dynamic> json) {
    return ShopPiece(
      role: json['role'] as String? ?? 'piece',
      description: json['description'] as String? ?? '',
      searchKeywords: json['searchKeywords'] as String? ?? '',
    );
  }
}
