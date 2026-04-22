# Firebase setup for Outfit AI

This app uses **Firebase Core** and **Cloud Firestore** for liked outfits and history. Local history still works via **SharedPreferences** if Firebase is not configured.

## 1. Create a Firebase project

1. Open [Firebase Console](https://console.firebase.google.com/) and create a project (or pick an existing one).
2. Add an **Android** app with package name `com.outfitai.outfit_ai` (must match `applicationId` in `android/app/build.gradle` after you run `flutter create`).
3. Add an **iOS** app with bundle ID `com.outfitai.outfitAi` if you target iOS.
4. Download `google-services.json` → place it in `android/app/`.
5. Download `GoogleService-Info.plist` → add to `ios/Runner/` in Xcode.

## 2. FlutterFire CLI (recommended)

Install and run from the `outfit_ai` project folder:

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

This regenerates `lib/firebase_options.dart` with real API keys and app IDs. Commit the generated file only if your repo is private.

## 3. Android Gradle

After `flutter create`, ensure the project-level `android/build.gradle` includes the Google services classpath, and `android/app/build.gradle` applies:

```gradle
apply plugin: 'com.google.gms.google-services'
```

The FlutterFire CLI documentation lists the exact Gradle snippets for current Firebase versions.

## 4. Firestore rules (development)

In Firestore → Rules, start with something restrictive for production. For local testing only, you might use:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /saved_outfits/{docId} {
      allow read, write: if request.auth != null;
    }
  }
}
```

For quick **unsigned** testing, you can temporarily allow reads/writes (not for production):

```
allow read, write: if true;
```

## 5. Required index

The app queries `saved_outfits` ordered by `createdAt`. Firestore usually prompts you to create a composite index in the console if one is missing; click the link in the error log.

## 6. Run the app

```bash
cd outfit_ai
flutter pub get
flutter run
```

If `firebase_options.dart` still contains placeholders, `main.dart` catches initialization errors and the app runs in **local-only** mode (history saved on device).
