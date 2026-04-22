# Outfit AI

Flutter mobile app: **AI Smart Wardrobe** UI with two side-by-side outfit columns, each built from **three stacked cards** (top, bottom, shoes), hybrid rule-based + AI placeholder generation, retry without repeating combinations, and history (Firestore + local).

## Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (stable channel)
- For device builds: Xcode (iOS) or Android Studio / SDK (Android)

## First-time setup

If `android/` or `ios/` folders are missing, generate them from this directory:

```bash
cd outfit_ai
flutter create . --project-name outfit_ai
flutter pub get
```

Configure Firebase using `FIREBASE_SETUP.md`, then run:

```bash
flutter run
```

## Project layout

| Path | Purpose |
|------|---------|
| `lib/main.dart` | App entry, Firebase init |
| `lib/screens/home_screen.dart` | Main UI: search, tabs, suggestions, retry, history |
| `lib/screens/main_shell.dart` | Bottom navigation |
| `lib/widgets/outfit_stack_widget.dart` | Three stacked garment cards per outfit |
| `lib/services/outfit_generation_service.dart` | Rule-based + AI hook |
| `lib/services/outfit_history_service.dart` | Firestore |
| `lib/services/local_history_service.dart` | SharedPreferences fallback |

## License

Use and modify freely for your project.
