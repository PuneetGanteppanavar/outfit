import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'screens/main_shell.dart';
import 'services/ai_service.dart';
import 'services/local_history_service.dart';
import 'services/outfit_history_service.dart';
import 'services/profile_service.dart';
import 'services/stylist_favorites_service.dart';
import 'services/wardrobe_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (kDebugMode) {
    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      debugPrint(
        'FlutterError: ${details.exceptionAsString()}\n${details.stack}',
      );
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      debugPrint('PlatformDispatcher error: $error\n$stack');
      return false;
    };
  }

  String? firebaseInitError;
  bool firebaseInitializedOk = false;

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    debugPrint('✅ Firebase Connected');
    firebaseInitializedOk = Firebase.apps.isNotEmpty;
  } catch (e, st) {
    debugPrint('❌ ERROR: $e');
    firebaseInitError = '$e';
    firebaseInitializedOk = false;
    debugPrint('FAIL: Firebase.initializeApp: $e\n$st');
  }

  runApp(
    MaterialApp(
      title: 'Outfit AI',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: _AppEntry(
        firebaseInitializedOk: firebaseInitializedOk,
        firebaseInitError: firebaseInitError,
      ),
    ),
  );
}

class _AppEntry extends StatelessWidget {
  const _AppEntry({
    required this.firebaseInitializedOk,
    required this.firebaseInitError,
  });

  final bool firebaseInitializedOk;
  final String? firebaseInitError;

  @override
  Widget build(BuildContext context) {
    final appHome = firebaseInitializedOk
        ? MainShell(
            historyService: OutfitHistoryService(),
            localHistory: LocalHistoryService(),
            wardrobeService: WardrobeService(),
            profileService: ProfileService(),
            aiService: AiService(),
            stylistFavoritesService: StylistFavoritesService(),
          )
        : Scaffold(
            appBar: AppBar(title: const Text('Outfit AI Debug')),
            body: Center(
              child: Text(
                'Firebase init failed: ${firebaseInitError ?? "Unknown error"}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          );

    return _WelcomeScreen(
      onGetStarted: () {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => appHome),
        );
      },
    );
  }
}

class _WelcomeScreen extends StatelessWidget {
  const _WelcomeScreen({required this.onGetStarted});

  final VoidCallback onGetStarted;
  static const String _firstPageAssetPath = 'assets/1stpage.png';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFFF7F4EF),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 48,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Welcome to Outfit Hub',
                        maxLines: 1,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF0E4A35),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'AI Powered Personal Stylist, Closet & Shopping Assistant',
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: const Color(0xFF364049),
                      fontWeight: FontWeight.w500,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: Center(
                      child: FractionallySizedBox(
                        widthFactor: 0.94,
                        heightFactor: 0.96,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.asset(
                            _firstPageAssetPath,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => const Center(
                              child: Text('Welcome image not found'),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  ElevatedButton(
                    onPressed: onGetStarted,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF146C49),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 56),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(32),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Get Started'),
                        SizedBox(width: 10),
                        Icon(Icons.arrow_forward_rounded),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
