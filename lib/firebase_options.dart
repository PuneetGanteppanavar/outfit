// ignore_for_file: lines_longer_than_80_chars
// Run `dart pub global run flutterfire_cli:flutterfire configure` to regenerate
// per-platform apps. Until then, Android project options are reused where placeholders remain.

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase projects.
class DefaultFirebaseOptions {
  /// Picks real credentials: Android app is fully configured; desktop + web fall back
  /// to the same [android] project so Firestore/Auth work when other apps are not set up in Console.
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return _useAndroidIfWebPlaceholder(web);
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return _useAndroidIfPlaceholder(ios);
      case TargetPlatform.macOS:
        return _useAndroidIfPlaceholder(macos);
      case TargetPlatform.windows:
        return _useAndroidIfPlaceholder(windows);
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        return android;
    }
  }

  static bool _isPlaceholder(FirebaseOptions o) {
    return o.apiKey.startsWith('YOUR_') ||
        o.projectId == 'your-outfit-ai-project' ||
        o.appId.contains(':000000000000:');
  }

  static FirebaseOptions _useAndroidIfWebPlaceholder(FirebaseOptions webOpts) {
    if (_isPlaceholder(webOpts)) return android;
    return webOpts;
  }

  static FirebaseOptions _useAndroidIfPlaceholder(FirebaseOptions platform) {
    if (_isPlaceholder(platform)) return android;
    return platform;
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDRUOR951kNgy4oAx7FnnbnCWXClWI-ERk',
    appId: '1:171760351330:web:e438c66c010d0266af793b',
    messagingSenderId: '171760351330',
    projectId: 'outfitai-3d9dc',
    authDomain: 'outfitai-3d9dc.firebaseapp.com',
    storageBucket: 'outfitai-3d9dc.firebasestorage.app',
    measurementId: 'G-THY94NJ688',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDfU3DscdZy3eQD-4_jNy5iB67_GvAp2hM',
    appId: '1:171760351330:android:3ccdf8463dca698eaf793b',
    messagingSenderId: '171760351330',
    projectId: 'outfitai-3d9dc',
    storageBucket: 'outfitai-3d9dc.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCf11SFryi8AvMifI0iyAIyAkWZSR3QKDQ',
    appId: '1:171760351330:ios:eeb7fd0fe642f11daf793b',
    messagingSenderId: '171760351330',
    projectId: 'outfitai-3d9dc',
    storageBucket: 'outfitai-3d9dc.firebasestorage.app',
    iosBundleId: 'com.example.outfitAi',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyCf11SFryi8AvMifI0iyAIyAkWZSR3QKDQ',
    appId: '1:171760351330:ios:eeb7fd0fe642f11daf793b',
    messagingSenderId: '171760351330',
    projectId: 'outfitai-3d9dc',
    storageBucket: 'outfitai-3d9dc.firebasestorage.app',
    iosBundleId: 'com.example.outfitAi',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyDRUOR951kNgy4oAx7FnnbnCWXClWI-ERk',
    appId: '1:171760351330:web:6ae998894a418630af793b',
    messagingSenderId: '171760351330',
    projectId: 'outfitai-3d9dc',
    authDomain: 'outfitai-3d9dc.firebaseapp.com',
    storageBucket: 'outfitai-3d9dc.firebasestorage.app',
    measurementId: 'G-JM6MD3W89B',
  );

}