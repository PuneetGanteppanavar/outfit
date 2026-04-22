import 'package:flutter/material.dart';

import '../services/ai_service.dart';
import '../widgets/firestore_hello_banner.dart';
import '../services/local_history_service.dart';
import '../services/stylist_favorites_service.dart';
import '../services/outfit_history_service.dart';
import '../services/profile_service.dart';
import '../services/wardrobe_service.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'stylist_screen.dart';
import 'wardrobe_screen.dart';

/// Bottom navigation shell: wardrobe, generator (home), stylist, profile.
class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    required this.historyService,
    required this.localHistory,
    required this.wardrobeService,
    required this.profileService,
    required this.aiService,
    required this.stylistFavoritesService,
  });

  final OutfitHistoryService historyService;
  final LocalHistoryService localHistory;
  final WardrobeService wardrobeService;
  final ProfileService profileService;
  final AiService aiService;
  final StylistFavoritesService stylistFavoritesService;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  // Start on wardrobe first to avoid blank start if generator tab throws.
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      WardrobeScreen(
        wardrobeService: widget.wardrobeService,
        aiService: widget.aiService,
      ),
      HomeScreen(
        historyService: widget.historyService,
        localHistory: widget.localHistory,
        wardrobeService: widget.wardrobeService,
        aiService: widget.aiService,
      ),
      StylistScreen(
        aiService: widget.aiService,
        favoritesService: widget.stylistFavoritesService,
      ),
      ProfileScreen(profileService: widget.profileService),
    ];

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const FirestoreHelloBanner(),
          Expanded(
            child: IndexedStack(
              index: _index,
              children: pages,
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.pastelPink.withValues(alpha: 0.35),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.checkroom_outlined),
            selectedIcon: Icon(Icons.checkroom),
            label: 'My Wardrobe',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome),
            label: 'AI Generator',
          ),
          NavigationDestination(
            icon: Icon(Icons.face_retouching_natural_outlined),
            selectedIcon: Icon(Icons.face_retouching_natural),
            label: 'AI Stylist',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
