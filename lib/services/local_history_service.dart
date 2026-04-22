import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/outfit_suggestion.dart';

/// Offline history when Firebase is not configured (mirrors cloud shape).
class LocalHistoryService {
  static const _key = 'outfit_ai_local_history_v1';

  Future<List<Map<String, dynamic>>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return [];
    return decoded
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<void> prepend(OutfitSuggestion outfit) async {
    final prefs = await SharedPreferences.getInstance();
    final list = await loadAll();
    list.insert(0, outfit.toJson());
    await prefs.setString(_key, jsonEncode(list));
  }
}
