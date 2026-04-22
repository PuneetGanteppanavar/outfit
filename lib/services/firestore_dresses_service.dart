import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Fetches `users/{uid}/dresses` documents for AI outfit generation.
class FirestoreDressesService {
  FirestoreDressesService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  /// Each map includes Firestore fields plus `'id': doc.id`.
  Future<List<Map<String, dynamic>>> fetchDresses(User user) async {
    final snapshot = await _db
        .collection('users')
        .doc(user.uid)
        .collection('dresses')
        .get();

    return snapshot.docs
        .map((d) => <String, dynamic>{...d.data(), 'id': d.id})
        .toList();
  }

  /// Match AI line (name guess) to one dress of [type] `top` | `bottom` | `shoes`.
  static Map<String, dynamic>? matchDressByTypeAndName({
    required List<Map<String, dynamic>> dresses,
    required String type,
    required String nameGuess,
  }) {
    final t = type.toLowerCase().trim();
    final guess = nameGuess.toLowerCase().trim();
    if (guess.isEmpty) return null;

    final candidates = dresses.where((m) {
      final mt = (m['type'] as String? ?? '').toLowerCase().trim();
      return mt == t;
    }).toList();

    for (final c in candidates) {
      final n = (c['name'] as String? ?? '').toLowerCase().trim();
      if (n == guess) return c;
    }
    for (final c in candidates) {
      final n = (c['name'] as String? ?? '').toLowerCase().trim();
      if (n.contains(guess) || guess.contains(n)) return c;
    }
    return candidates.isNotEmpty ? candidates.first : null;
  }

  static String? imageUrlOf(Map<String, dynamic>? dress) {
    if (dress == null) return null;
    final u = dress['imageUrl'] as String?;
    if (u == null || u.isEmpty) return null;
    return u;
  }
}
