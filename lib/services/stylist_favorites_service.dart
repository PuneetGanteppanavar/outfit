import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/stylist_shop_idea.dart';

/// Saved “shop look” favorites (local).
class StylistFavoritesService {
  static const _key = 'outfit_ai_stylist_favorites_v1';

  Future<List<StylistShopIdea>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => StylistShopIdea.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> add(StylistShopIdea idea) async {
    final list = await loadAll();
    if (list.any((e) => e.id == idea.id)) return;
    list.insert(0, idea);
    await _save(list);
  }

  Future<void> remove(String id) async {
    final list = await loadAll();
    list.removeWhere((e) => e.id == id);
    await _save(list);
  }

  Future<void> _save(List<StylistShopIdea> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(list.map((e) => e.toJson()).toList()),
    );
  }
}
