import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_profile.dart';
import 'firebase_auth_helper.dart';

/// Loads / saves profile locally and syncs to Firestore under `users/{uid}`.
///
/// Uses [FirebaseAuth] anonymous sign-in so each install has a stable account
/// id without a separate login screen. Enable **Anonymous** in Firebase Console
/// → Authentication → Sign-in method.
class ProfileService {
  ProfileService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore,
        _auth = auth;

  static const _prefsKey = 'outfit_ai_user_profile_v1';

  final FirebaseFirestore? _firestore;
  final FirebaseAuth? _auth;

  bool get _firebaseReady => Firebase.apps.isNotEmpty;

  FirebaseFirestore get _fs => _firestore ?? FirebaseFirestore.instance;

  Future<User?> _ensureAuthUser() async {
    if (!_firebaseReady) return null;
    return ensureAnonymousSignIn(_auth);
  }

  UserProfile _fromPrefs(SharedPreferences prefs) {
    final raw = prefs.getString(_prefsKey);
    if (raw == null || raw.isEmpty) return const UserProfile();
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return UserProfile.fromJson(map);
    } catch (_) {
      return const UserProfile();
    }
  }

  Future<UserProfile> load() async {
    final prefs = await SharedPreferences.getInstance();
    final local = _fromPrefs(prefs);

    if (!_firebaseReady) return local;

    final user = await _ensureAuthUser();
    if (user == null) return local;

    try {
      final snap = await _fs.collection('users').doc(user.uid).get();
      final data = snap.data();
      if (data != null && data.isNotEmpty) {
        return UserProfile.fromFirestoreMap(data);
      }
    } catch (e, st) {
      debugPrint('ProfileService: Firestore load failed: $e\n$st');
    }

    return local;
  }

  /// Saves locally always; writes to Firestore when Firebase is available.
  Future<void> save(UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, jsonEncode(profile.toJson()));

    if (!_firebaseReady) {
      throw StateError('Firebase is not initialized.');
    }

    final user = await _ensureAuthUser();
    if (user == null) {
      throw StateError(
        'No authenticated user. Enable Anonymous sign-in in Firebase Authentication.',
      );
    }

    try {
      await _fs.collection('users').add({
        'name': profile.firstName.trim(),
        'phone': profile.phone.trim(),
        'time': DateTime.now(),
      });

      await _fs.collection('users').doc(user.uid).set(
            {
              ...profile.toJson(),
              'updatedAt': FieldValue.serverTimestamp(),
            },
            SetOptions(merge: true),
          );
      debugPrint('ProfileService: profile saved to Firestore users collection');
    } catch (e, st) {
      debugPrint('ProfileService: Firestore save failed: $e\n$st');
      rethrow;
    }
  }
}
