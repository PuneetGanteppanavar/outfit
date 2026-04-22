import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../models/outfit_suggestion.dart';
import 'firebase_auth_helper.dart';

/// Persists liked outfits to Firestore when Firebase is initialized.
/// Does not touch [FirebaseFirestore.instance] until [isAvailable] is true.
class OutfitHistoryService {
  OutfitHistoryService({FirebaseFirestore? firestore}) : _dbOverride = firestore;

  final FirebaseFirestore? _dbOverride;

  bool get isAvailable => Firebase.apps.isNotEmpty;

  FirebaseFirestore get _db {
    final o = _dbOverride;
    if (o != null) return o;
    return FirebaseFirestore.instance;
  }

  Future<void> saveLikedOutfit(OutfitSuggestion outfit) async {
    if (!isAvailable) {
      debugPrint('OutfitHistoryService: Firebase not initialized, skip cloud save.');
      return;
    }
    final user = await ensureAnonymousSignIn();
    if (user == null) {
      debugPrint(
        'OutfitHistoryService: no signed-in user (enable Anonymous auth in Firebase).',
      );
      return;
    }
    try {
      await _db.collection(_collection).add({
        ...outfit.toFirestoreMap(),
        'createdAt': FieldValue.serverTimestamp(),
        'uid': user.uid,
      });
      if (kDebugMode) {
        debugPrint('OutfitHistoryService: wrote document to saved_outfits');
      }
    } catch (e, st) {
      debugPrint('OutfitHistoryService: Firestore save failed: $e\n$st');
    }
  }

  static const String _collection = 'saved_outfits';

  Stream<List<Map<String, dynamic>>> historyStream() async* {
    if (!isAvailable) {
      yield [];
      return;
    }
    await ensureAnonymousSignIn();
    yield* _db
        .collection(_collection)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => {...d.data(), 'docId': d.id})
              .toList(),
        )
        .handleError(
          (Object e, StackTrace st) {
            debugPrint('OutfitHistoryService: history stream error: $e\n$st');
          },
        );
  }
}
