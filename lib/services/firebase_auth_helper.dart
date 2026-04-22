import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Ensures [FirebaseAuth] has a user — anonymous — so Firestore rules that
/// require `request.auth != null` allow reads/writes.
///
/// Enable **Anonymous** in Firebase Console → Authentication → Sign-in method.
///
/// Pass [authOverride] in tests; otherwise uses [FirebaseAuth.instance].
Future<User?> ensureAnonymousSignIn([FirebaseAuth? authOverride]) async {
  if (Firebase.apps.isEmpty) return null;
  final auth = authOverride ?? FirebaseAuth.instance;
  if (auth.currentUser != null) return auth.currentUser;
  try {
    final cred = await auth.signInAnonymously();
    if (kDebugMode) {
      debugPrint('FirebaseAuth: signed in anonymously uid=${cred.user?.uid}');
    }
    return cred.user;
  } catch (e, st) {
    debugPrint('FirebaseAuth: anonymous sign-in failed: $e\n$st');
    return null;
  }
}
