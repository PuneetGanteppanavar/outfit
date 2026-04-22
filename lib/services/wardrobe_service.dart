import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/wardrobe_item.dart';
import 'cloudinary_upload_service.dart';
import 'firebase_auth_helper.dart';

/// Stores clothing images locally + syncs each upload to Cloudinary + Firestore
/// `users/{uid}/dresses`.
class WardrobeService extends ChangeNotifier {
  static const _prefsKey = 'outfit_ai_wardrobe_items_v1';

  List<WardrobeItem> _items = [];
  List<WardrobeItem> get items => List.unmodifiable(_items);

  Future<void> refresh() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null || raw.isEmpty) {
      _items = [];
      notifyListeners();
      return;
    }
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      _items = list
          .map((e) => WardrobeItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      _items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (_) {
      _items = [];
    }
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_items.map((e) => e.toJson()).toList());
    await prefs.setString(_prefsKey, encoded);
    notifyListeners();
  }

  /// Copies [file] locally, uploads to Cloudinary, saves URL in Firestore.
  Future<void> addFromGalleryFile({
    required XFile file,
    required WardrobeSection section,
    required String name,
  }) async {
    if (kIsWeb) {
      throw UnsupportedError('Wardrobe file storage is for mobile.');
    }

    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Name is required');
    }

    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'wardrobe_uploads'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }

    final ext = p.extension(file.path);
    final safeExt = ext.isNotEmpty ? ext : '.jpg';
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final destPath = p.join(dir.path, '$id$safeExt');

    await File(file.path).copy(destPath);
    final localFile = File(destPath);

    try {
      await _uploadClothViaCloudinaryAndSaveFirestore(
        localFile: localFile,
        section: section,
        displayName: trimmed,
      );
    } catch (e, st) {
      debugPrint('WardrobeService: Cloudinary/Firestore failed: $e\n$st');
      try {
        if (await localFile.exists()) await localFile.delete();
      } catch (_) {}
      rethrow;
    }

    final item = WardrobeItem(
      id: id,
      name: trimmed,
      section: section,
      localPath: destPath,
      createdAt: DateTime.now(),
    );
    _items.insert(0, item);
    await _persist();
  }

  /// Cloudinary unsigned upload → Firestore `users/{uid}/dresses`.
  Future<void> _uploadClothViaCloudinaryAndSaveFirestore({
    required File localFile,
    required WardrobeSection section,
    required String displayName,
  }) async {
    if (Firebase.apps.isEmpty) {
      throw StateError('Firebase is not initialized.');
    }

    final user = await ensureAnonymousSignIn();
    if (user == null) {
      throw StateError(
        'No signed-in user. Enable Anonymous sign-in in Firebase Authentication.',
      );
    }

    final imageUrl = await uploadImageFileToCloudinary(localFile);
    if (imageUrl == null) {
      throw StateError('Cloudinary upload failed.');
    }

    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('dresses')
        .add(<String, dynamic>{
      'imageUrl': imageUrl,
      'type': section.name,
      'name': displayName,
      'timestamp': DateTime.now(),
    });

    debugPrint('✅ Saved to Firestore (Cloudinary URL + dresses)');
  }

  Future<void> deleteItem(String id) async {
    WardrobeItem? found;
    for (final e in _items) {
      if (e.id == id) {
        found = e;
        break;
      }
    }
    if (found != null && !kIsWeb) {
      try {
        final f = File(found.localPath);
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
    _items.removeWhere((e) => e.id == id);
    await _persist();
  }

  List<WardrobeItem> filtered(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return items;
    return items
        .where(
          (e) =>
              e.name.toLowerCase().contains(q) ||
              e.section.title.toLowerCase().contains(q) ||
              e.section.uploadLabel.toLowerCase().contains(q),
        )
        .toList();
  }

  List<WardrobeItem> bySection(WardrobeSection s, String query) {
    return filtered(query).where((e) => e.section == s).toList();
  }
}
