import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/clothing_item.dart';
import '../models/outfit_suggestion.dart';
import '../models/stylist_shop_idea.dart';
import '../models/wardrobe_item.dart';

/// Thrown when Gemini returns 429 / quota or RESOURCE_EXHAUSTED.
class GeminiQuotaException implements Exception {
  GeminiQuotaException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Outfit suggestions via **Google Gemini** (preferred) or **OpenAI** (fallback).
///
/// **Keys (never commit real keys to git):**
/// - One-shot: `flutter run --dart-define=GEMINI_API_KEY=AIza...`
/// - Or copy [dart_defines.example.json] → `dart_defines.json`, paste key, then:
///   `flutter run --dart-define-from-file=dart_defines.json`
/// - VS Code / Cursor: run **"outfit_ai (Gemini: dart_defines.json)"** (see `.vscode/launch.json`).
/// - OpenAI: `flutter run --dart-define=OPENAI_API_KEY=sk-...`
class AiService {
  AiService({
    String? geminiApiKey,
    String? openAiApiKey,
  })  : _geminiApiKey = geminiApiKey ?? _geminiFromEnv,
        _openAiApiKey = openAiApiKey ?? _openAiFromEnv;

  static const String _geminiFromEnv =
      String.fromEnvironment('GEMINI_API_KEY', defaultValue: '');
  static const String _openAiFromEnv =
      String.fromEnvironment('OPENAI_API_KEY', defaultValue: '');

  final String _geminiApiKey;
  final String _openAiApiKey;

  static String _missingAiKeyMessage() {
    return 'No AI API key was compiled into this build. '
        'Flutter only injects GEMINI_API_KEY when you pass it at build time.\n\n'
        'Option A — one line:\n'
        '  flutter run --dart-define=GEMINI_API_KEY=YOUR_KEY_HERE\n\n'
        'Option B — file (good for daily dev):\n'
        '  1) Copy dart_defines.example.json → dart_defines.json (gitignored)\n'
        '  2) Set GEMINI_API_KEY to your Google AI Studio key\n'
        '  3) flutter run --dart-define-from-file=dart_defines.json\n\n'
        'Option C — VS Code / Cursor: run the launch configuration '
        '"outfit_ai (Gemini: dart_defines.json)" after creating dart_defines.json.\n\n'
        'Do not paste keys into Dart source; use defines or dart_defines.json only.';
  }

  /// Models to try in order — bare `gemini-1.5-flash` often returns 404 on v1beta;
  /// `gemini-2.0-flash` is the current default for [Google AI Studio](https://aistudio.google.com/apikey).
  ///
  /// Override: `--dart-define=GEMINI_MODEL=gemini-2.0-flash` (tried first if set).
  static const String _geminiModelOverride =
      String.fromEnvironment('GEMINI_MODEL', defaultValue: '');

  static const List<String> _geminiModelsFallback = [
    'gemini-2.0-flash',
    'gemini-2.0-flash-001',
    'gemini-1.5-flash-8b',
    'gemini-1.5-flash-001',
  ];

  static const _openAiEndpoint = 'https://api.openai.com/v1/chat/completions';
  static const _openAiModel = 'gpt-4o-mini';

  /// Builds [ClothingItem]s the same way as [OutfitGenerationService] (local photos).
  static ClothingItem wardrobeItemToClothing(WardrobeItem w) {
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
      outfitTypes: const [],
    );
  }

  static String _excludeTriplesPrompt(Set<String> excludeCombinationKeys) {
    if (excludeCombinationKeys.isEmpty) return '(none — any valid triple is ok)';
    final lines = <String>[];
    for (final key in excludeCombinationKeys) {
      final parts = key.split('|');
      if (parts.length != 3) {
        lines.add('- $key');
        continue;
      }
      final raw = parts
          .map((p) => p.startsWith('w_') ? p.substring(2) : p)
          .join(', ');
      lines.add('- topId, bottomId, shoesId must not all be exactly: $raw');
    }
    return lines.join('\n');
  }

  /// Uses Gemini (JSON) or OpenAI to pick **concrete** top/bottom/shoes from [items].
  ///
  /// Returns up to [desiredCount] outfits; empty if keys missing or parse fails.
  Future<List<OutfitSuggestion>> pickMatchingOutfitsFromWardrobe({
    required List<WardrobeItem> items,
    required String occasion,
    required String eventLabel,
    int desiredCount = 2,
    Set<String> excludeCombinationKeys = const {},
  }) async {
    final tops = items.where((w) => w.section == WardrobeSection.top).toList();
    final bottoms =
        items.where((w) => w.section == WardrobeSection.bottom).toList();
    final shoes =
        items.where((w) => w.section == WardrobeSection.shoes).toList();
    if (tops.isEmpty || bottoms.isEmpty || shoes.isEmpty) {
      return [];
    }

    if (_geminiApiKey.isEmpty && _openAiApiKey.isEmpty) {
      return [];
    }

    final inv = StringBuffer();
    for (final w in items) {
      inv.writeln(
        '- id: "${w.id}"; category: ${w.section.title}; name: ${w.name}',
      );
    }

    final occ =
        occasion.trim().isEmpty ? 'general / everyday' : occasion.trim();
    final excludeBlock = _excludeTriplesPrompt(excludeCombinationKeys);

    final prompt = '''
You are an expert stylist. Choose exactly $desiredCount **different** outfits using ONLY the inventory below.
Each outfit = one Top + one Bottom + one Shoes (match ids exactly to the list).

Occasion / vibe: $occ

Inventory (use these ids only):
${inv.toString()}

Already used — do NOT repeat these triples (same three ids together):
$excludeBlock

Return ONLY valid JSON (no markdown):
{
  "outfits": [
    {
      "title": "short catchy outfit name",
      "topId": "<exact id string from inventory>",
      "bottomId": "<exact id string>",
      "shoesId": "<exact id string>",
      "whyItWorks": "one short sentence on color/style harmony"
    }
  ]
}

Rules:
- Exactly $desiredCount entries in "outfits".
- topId must be a row with category Top; bottomId Bottom; shoesId Shoes.
- Ids must match character-for-character from the inventory.
''';

    String raw;
    if (_geminiApiKey.isNotEmpty) {
      raw = await _geminiRawText(
        prompt,
        extraGeneration: {
          'temperature': 0.55,
          'responseMimeType': 'application/json',
        },
      );
    } else {
      raw = await _openAiChatJson(prompt);
    }

    final cleaned = _stripJsonFences(raw);
    final decoded = jsonDecode(cleaned) as Map<String, dynamic>;
    final list = decoded['outfits'] as List<dynamic>? ?? [];

    final byId = {for (final w in items) w.id: w};
    final results = <OutfitSuggestion>[];
    final seen = <String>{};

    for (var i = 0; i < list.length && results.length < desiredCount; i++) {
      final m = Map<String, dynamic>.from(list[i] as Map);
      final topId = (m['topId'] as String?)?.trim();
      final bottomId = (m['bottomId'] as String?)?.trim();
      final shoesId = (m['shoesId'] as String?)?.trim();
      final title = (m['title'] as String?)?.trim();
      if (topId == null ||
          bottomId == null ||
          shoesId == null ||
          title == null ||
          title.isEmpty) {
        continue;
      }

      final wt = byId[topId];
      final wb = byId[bottomId];
      final ws = byId[shoesId];
      if (wt == null ||
          wb == null ||
          ws == null ||
          wt.section != WardrobeSection.top ||
          wb.section != WardrobeSection.bottom ||
          ws.section != WardrobeSection.shoes) {
        continue;
      }

      final top = wardrobeItemToClothing(wt);
      final bottom = wardrobeItemToClothing(wb);
      final shoe = wardrobeItemToClothing(ws);
      final combo = '${top.id}|${bottom.id}|${shoe.id}';
      if (excludeCombinationKeys.contains(combo) || seen.contains(combo)) {
        continue;
      }
      seen.add(combo);

      results.add(
        OutfitSuggestion(
          id: 'ai_${DateTime.now().microsecondsSinceEpoch}_$i',
          title: title,
          top: top,
          bottom: bottom,
          shoes: shoe,
          event: eventLabel,
        ),
      );
    }

    return results;
  }

  Future<String> _openAiChatJson(String userPrompt) async {
    final body = jsonEncode({
      'model': _openAiModel,
      'messages': [
        {
          'role': 'system',
          'content':
              'You respond with ONLY valid JSON objects. No markdown, no explanation.',
        },
        {
          'role': 'user',
          'content': userPrompt,
        },
      ],
      'temperature': 0.55,
    });

    final response = await http.post(
      Uri.parse(_openAiEndpoint),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_openAiApiKey',
      },
      body: body,
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'OpenAI request failed (${response.statusCode}): ${response.body}',
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = decoded['choices'] as List<dynamic>?;
    if (choices == null || choices.isEmpty) {
      throw StateError('OpenAI returned no choices');
    }
    final first = choices.first as Map<String, dynamic>;
    final message = first['message'] as Map<String, dynamic>?;
    final content = message?['content'] as String?;
    if (content == null || content.trim().isEmpty) {
      throw StateError('OpenAI returned empty content');
    }
    return content.trim();
  }

  /// Maps [WardrobeItem]s to the maps expected by [getOutfitSuggestion].
  static List<Map<String, String>> wardrobeItemsToClothes(
    List<WardrobeItem> items, {
    String eventHint = '',
  }) {
    final hint = eventHint.trim();
    return items
        .map(
          (e) => <String, String>{
            'type': e.section.title,
            'name': e.name,
            'color': '',
            'style': hint.isEmpty ? 'versatile' : hint,
            if (hint.isNotEmpty) 'event': hint,
          },
        )
        .toList();
  }

  /// Calls Gemini if [GEMINI_API_KEY] / [_geminiApiKey] is set, else OpenAI.
  Future<String> getOutfitSuggestion(List<Map<String, String>> clothes) async {
    if (clothes.isEmpty) {
      throw ArgumentError.value(clothes, 'clothes', 'must not be empty');
    }

    final prompt = _buildUserPrompt(clothes);

    debugPrint('Calling AI...');
    if (_geminiApiKey.isNotEmpty) {
      final result = await _geminiRawText(prompt);
      debugPrint('AI RESULT: $result');
      return result;
    }
    if (_openAiApiKey.isNotEmpty) {
      final result = await _openAiChat(prompt);
      debugPrint('AI RESULT: $result');
      return result;
    }

    throw StateError(_missingAiKeyMessage());
  }

  String _buildUserPrompt(List<Map<String, String>> clothes) {
    final wardrobeText = _clothesToPromptText(clothes);
    return '''
You are an expert fashion stylist. Suggest the best outfit combination with outfit name and styling tips.

The user has these clothing pieces (each line: type, color, style, name):
$wardrobeText

Context / occasion (if any): ${_eventLine(clothes)}

Suggest the best outfit combination using these pieces (you may use a subset if needed).
Include:
1) A catchy **outfit name**
2) **Styling tips** (short bullet list)

Keep the answer concise and practical.
''';
  }

  /// Trendy “shop online” looks (JSON). For the AI Stylist tab.
  Future<List<StylistShopIdea>> fetchStylistShopIdeas({String occasion = ''}) async {
    if (_geminiApiKey.isEmpty) {
      throw StateError(_missingAiKeyMessage());
    }

    final occ = occasion.trim().isEmpty ? 'versatile / social / street' : occasion.trim();
    final prompt = '''
Return ONLY valid JSON (no markdown fences). Schema:
{
  "ideas": [
    {
      "id": "unique_string_id",
      "title": "short outfit name",
      "hook": "one line why people love this look / buy these pieces",
      "pieces": [
        {"role":"top","description":"what to look for","searchKeywords":"3-6 words for shopping search"},
        {"role":"bottom","description":"...","searchKeywords":"..."},
        {"role":"shoes","description":"...","searchKeywords":"..."},
        {"role":"accessory","description":"optional","searchKeywords":"optional"}
      ],
      "stylingTips": "2-3 sentences"
    }
  ]
}

Rules:
- Provide exactly **4** different ideas.
- Pieces should be **findable online** (describe style; no need for real URLs).
- Make copy **appealing** so users want to shop (trendy, occasion-friendly).
- Occasion context: $occ
''';

    final raw = await _geminiRawText(
      prompt,
      extraGeneration: {
        'temperature': 0.9,
        'responseMimeType': 'application/json',
      },
    );

    final cleaned = _stripJsonFences(raw);
    final decoded = jsonDecode(cleaned) as Map<String, dynamic>;
    final list = decoded['ideas'] as List<dynamic>? ?? [];
    return list.asMap().entries.map((e) {
      final m = Map<String, dynamic>.from(e.value as Map);
      m['id'] ??= 'idea_${DateTime.now().microsecondsSinceEpoch}_${e.key}';
      return StylistShopIdea.fromJson(m);
    }).toList();
  }

  static String _stripJsonFences(String raw) {
    var t = raw.trim();
    if (t.startsWith('```')) {
      t = t.replaceFirst(RegExp(r'^```(?:json)?\s*'), '');
      t = t.replaceFirst(RegExp(r'\s*```\s*$'), '');
    }
    return t.trim();
  }

  Future<String> _geminiRawText(
    String userText, {
    Map<String, dynamic>? extraGeneration,
  }) async {
    final models = <String>[
      if (_geminiModelOverride.trim().isNotEmpty) _geminiModelOverride.trim(),
      ..._geminiModelsFallback,
    ];

    Object? lastFailure;
    for (final model in models) {
      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/'
        'models/$model:generateContent?key=$_geminiApiKey',
      );
      final gen = <String, dynamic>{
        'temperature': 0.7,
        ...?extraGeneration,
      };
      final body = jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': userText},
            ],
          },
        ],
        'generationConfig': gen,
      });

      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: body,
      );

      if (response.statusCode == 404) {
        lastFailure = 'Model not found: $model (${response.body})';
        continue;
      }

      if (response.statusCode == 429 || response.statusCode == 503) {
        throw GeminiQuotaException(
          'Gemini quota or capacity (${response.statusCode}). '
          'Wait a few minutes or check usage in Google AI Studio.',
        );
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(
          'Gemini request failed (${response.statusCode}, model $model): '
          '${response.body}',
        );
      }

      return _parseGeminiResponseBody(response.body);
    }

    throw Exception(
      'Gemini: no working model. Tried: ${models.join(", ")}. '
      'Last issue: $lastFailure. '
      'List models: curl "https://generativelanguage.googleapis.com/v1beta/models?key=YOUR_KEY"',
    );
  }

  String _parseGeminiResponseBody(String responseBody) {
    final decoded = jsonDecode(responseBody) as Map<String, dynamic>;
    final err = decoded['error'];
    if (err is Map<String, dynamic>) {
      final status = err['status'] as String? ?? '';
      if (status == 'RESOURCE_EXHAUSTED' ||
          (err['code'] as int? ?? 0) == 429) {
        throw GeminiQuotaException(
          err['message'] as String? ??
              'Resource exhausted — try again later or check quota.',
        );
      }
      final msg = err['message'] as String? ?? err.toString();
      throw Exception('Gemini API error: $msg');
    }

    final candidates = decoded['candidates'] as List<dynamic>?;
    if (candidates == null || candidates.isEmpty) {
      final block = decoded['promptFeedback'];
      throw StateError('Gemini returned no candidates (blocked? $block)');
    }

    final first = candidates.first as Map<String, dynamic>;
    final content = first['content'] as Map<String, dynamic>?;
    final parts = content?['parts'] as List<dynamic>?;
    if (parts == null || parts.isEmpty) {
      throw StateError('Gemini returned empty content');
    }

    final text = (parts.first as Map<String, dynamic>)['text'] as String?;
    if (text == null || text.trim().isEmpty) {
      throw StateError('Gemini returned empty text');
    }
    return text.trim();
  }

  Future<String> _openAiChat(String userPrompt) async {
    final body = jsonEncode({
      'model': _openAiModel,
      'messages': [
        {
          'role': 'system',
          'content':
              'You are an expert fashion stylist. Suggest best outfit combination with outfit name and styling tips.',
        },
        {
          'role': 'user',
          'content': userPrompt,
        },
      ],
      'temperature': 0.7,
    });

    final response = await http.post(
      Uri.parse(_openAiEndpoint),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_openAiApiKey',
      },
      body: body,
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'OpenAI request failed (${response.statusCode}): ${response.body}',
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = decoded['choices'] as List<dynamic>?;
    if (choices == null || choices.isEmpty) {
      throw StateError('OpenAI returned no choices');
    }
    final first = choices.first as Map<String, dynamic>;
    final message = first['message'] as Map<String, dynamic>?;
    final content = message?['content'] as String?;
    if (content == null || content.trim().isEmpty) {
      throw StateError('OpenAI returned empty content');
    }
    return content.trim();
  }

  static String _clothesToPromptText(List<Map<String, String>> clothes) {
    final buf = StringBuffer();
    for (var i = 0; i < clothes.length; i++) {
      final c = clothes[i];
      final type = c['type'] ?? c['category'] ?? 'item';
      final color = (c['color'] ?? '').trim().isEmpty ? 'unspecified' : c['color']!;
      final style = (c['style'] ?? '').trim().isEmpty ? 'unspecified' : c['style']!;
      final name = c['name'] ?? '';
      buf.writeln(
        '${i + 1}. type: $type; color: $color; style: $style; name: $name',
      );
    }
    return buf.toString();
  }

  static String _eventLine(List<Map<String, String>> clothes) {
    for (final c in clothes) {
      final e = c['event'] ?? c['occasion'];
      if (e != null && e.trim().isNotEmpty) return e.trim();
    }
    return 'general / everyday';
  }

  /// Firestore dress docs use `type`: top | bottom | shoes, plus `name` and `imageUrl`.
  /// Returns exactly **two** `{top, bottom, shoes}` maps with **name** strings to match in UI.
  Future<List<Map<String, String>>> generateTwoOutfitCombosFromFirestoreDresses(
    List<Map<String, dynamic>> dresses,
  ) async {
    if (dresses.isEmpty) {
      throw ArgumentError('dresses must not be empty');
    }
    if (_geminiApiKey.isEmpty) {
      throw StateError(_missingAiKeyMessage());
    }

    bool has(String t) => dresses.any(
          (d) => (d['type'] as String? ?? '').toLowerCase().trim() == t,
        );
    if (!has('top') || !has('bottom') || !has('shoes')) {
      throw StateError(
        'Wardrobe needs at least one item with type "top", one "bottom", and one "shoes".',
      );
    }

    final buf = StringBuffer();
    for (final d in dresses) {
      final ty = (d['type'] as String? ?? '').trim();
      final nm = (d['name'] as String? ?? '').trim();
      buf.writeln('- type: $ty; name: $nm');
    }

    final prompt = '''
You are a fashion stylist. Build **two different** outfit combinations using ONLY the wardrobe lines below.

Each line has type (top, bottom, or shoes) and name. For each outfit you must output three names copied **exactly** from the list (same spelling).

Wardrobe:
${buf.toString()}

Return ONLY valid JSON (no markdown):
{
  "outfits": [
    {
      "top": "<exact name from a line where type is top>",
      "bottom": "<exact name from a line where type is bottom>",
      "shoes": "<exact name from a line where type is shoes>"
    },
    {
      "top": "...",
      "bottom": "...",
      "shoes": "..."
    }
  ]
}

Rules:
- Exactly 2 entries in "outfits".
- The two outfits must use different combinations (not identical top+bottom+shoes).
- Names must match the wardrobe list exactly.
''';

    debugPrint('Calling AI...');
    final raw = await _geminiRawText(
      prompt,
      extraGeneration: {
        'temperature': 0.55,
        'responseMimeType': 'application/json',
      },
    );
    debugPrint('AI RESULT: $raw');

    final cleaned = _stripJsonFences(raw);
    final decoded = jsonDecode(cleaned) as Map<String, dynamic>;
    final list = decoded['outfits'] as List<dynamic>? ?? [];
    final out = <Map<String, String>>[];

    for (final o in list) {
      if (out.length >= 2) break;
      final m = Map<String, dynamic>.from(o as Map);
      final top = (m['top'] as String?)?.trim() ?? '';
      final bottom = (m['bottom'] as String?)?.trim() ?? '';
      final shoes = (m['shoes'] as String?)?.trim() ?? '';
      if (top.isEmpty || bottom.isEmpty || shoes.isEmpty) continue;
      out.add(<String, String>{
        'top': top,
        'bottom': bottom,
        'shoes': shoes,
      });
    }

    if (out.length < 2) {
      throw StateError('AI did not return 2 complete outfits. Try again.');
    }

    return out;
  }
}
