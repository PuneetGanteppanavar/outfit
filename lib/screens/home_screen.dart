import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../models/outfit_suggestion.dart';
import '../models/wardrobe_item.dart';
import '../services/ai_service.dart' show AiService, GeminiQuotaException;
import '../services/local_history_service.dart';
import '../services/outfit_generation_service.dart';
import '../services/outfit_history_service.dart';
import '../services/wardrobe_service.dart';
import '../theme/app_theme.dart';
import '../utils/date_helpers.dart';
import '../widgets/add_clothing_dialog.dart';
import '../widgets/outfit_stack_widget.dart';

/// Main generator UI: search, tabs, two outfit columns, retry, history strip.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.historyService,
    required this.localHistory,
    required this.wardrobeService,
    required this.aiService,
  });

  final OutfitHistoryService historyService;
  final LocalHistoryService localHistory;
  final WardrobeService wardrobeService;
  final AiService aiService;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  late final OutfitGenerationService _generator =
      OutfitGenerationService(aiService: widget.aiService);

  final Set<String> _shownCombinations = {};
  List<OutfitSuggestion> _suggestions = [];
  bool _loading = true;

  List<Map<String, dynamic>> _cloudHistory = [];
  List<Map<String, dynamic>> _localHistory = [];

  int _topTab = 0;
  StreamSubscription<List<Map<String, dynamic>>>? _historySub;
  bool _aiGenerating = false;

  Timer? _hintTimer;
  int _hintIndex = 0;

  static const _floatingHints = [
    'Search maxi dress…',
    'Casual party dress…',
    'Office meeting look…',
    'College campus outfit…',
    'Weekend brunch style…',
  ];

  @override
  void initState() {
    super.initState();
    _searchFocus.addListener(() {
      if (mounted) setState(() {});
    });
    _searchController.addListener(() {
      if (mounted) setState(() {});
    });
    _hintTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted) return;
      if (_searchController.text.isNotEmpty || _searchFocus.hasFocus) return;
      setState(() => _hintIndex = (_hintIndex + 1) % _floatingHints.length);
    });
    _bootstrapHistory();
    _loadOutfits();
  }

  Future<void> _bootstrapHistory() async {
    final local = await widget.localHistory.loadAll();
    if (mounted) setState(() => _localHistory = local);

    if (widget.historyService.isAvailable) {
      _historySub = widget.historyService.historyStream().listen((rows) {
        if (mounted) setState(() => _cloudHistory = rows);
      });
    }
  }

  Future<void> _loadOutfits() async {
    setState(() => _loading = true);
    try {
      await widget.wardrobeService.refresh();
      final list = await _generator.generateTwoOutfits(
        eventQuery: _searchController.text.trim(),
        excludeKeys: _shownCombinations,
        wardrobeItems: widget.wardrobeService.items,
      );
      if (!mounted) return;
      setState(() {
        _suggestions = list;
        for (final o in list) {
          _shownCombinations.add(o.combinationKey);
        }
        _loading = false;
      });
    } catch (e, st) {
      debugPrint('HomeScreen._loadOutfits: $e\n$st');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _suggestions = [];
      });
    }
  }

  Future<void> _handleRetry() async {
    setState(() => _loading = true);
    await widget.wardrobeService.refresh();
    final list = await _generator.generateTwoOutfits(
      eventQuery: _searchController.text.trim(),
      excludeKeys: _shownCombinations,
      wardrobeItems: widget.wardrobeService.items,
    );
    if (!mounted) return;
    setState(() {
      _suggestions = list;
      for (final o in list) {
        _shownCombinations.add(o.combinationKey);
      }
      _loading = false;
    });
  }

  Future<void> _handleSearchSubmit() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _shownCombinations.clear();
    });
    await _loadOutfits();
    if (!mounted) return;
    final q = _searchController.text.trim();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          q.isEmpty
              ? 'Using casual style. Type an event (party, college…) and search again.'
              : 'Updated outfits for: $q',
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _handleGenerateAiOutfit() async {
    FocusScope.of(context).unfocus();
    await widget.wardrobeService.refresh();
    final items = widget.wardrobeService.items;
    if (items.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add clothes in My Wardrobe first, then try again.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _aiGenerating = true);
    try {
      final clothes = AiService.wardrobeItemsToClothes(
        items,
        eventHint: _searchController.text.trim(),
      );
      final text = await widget.aiService.getOutfitSuggestion(clothes);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('AI outfit suggestion'),
          content: SingleChildScrollView(
            child: SelectableText(
              text,
              style: const TextStyle(height: 1.4),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } on GeminiQuotaException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 6),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not get AI suggestion: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _aiGenerating = false);
    }
  }

  Future<void> _handleLike(OutfitSuggestion outfit) async {
    await widget.localHistory.prepend(outfit);
    await widget.historyService.saveLikedOutfit(outfit);
    final local = await widget.localHistory.loadAll();
    if (mounted) {
      setState(() => _localHistory = local);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Saved "${outfit.title}" for ${outfit.event}.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  List<Map<String, dynamic>> get _displayHistory {
    if (_cloudHistory.isNotEmpty) return _cloudHistory;
    return _localHistory;
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    _searchFocus.dispose();
    _historySub?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _buildHeader(context)),
          SliverToBoxAdapter(child: _buildSearchRow()),
          SliverToBoxAdapter(child: _buildTopTabs()),
          if (_topTab == 0) ...[
            SliverToBoxAdapter(child: _buildAiOutfitCard()),
            SliverToBoxAdapter(child: _buildSuggestionsSection()),
            SliverToBoxAdapter(child: _buildRetryButton()),
            SliverToBoxAdapter(child: _buildHistoryStrip()),
          ] else if (_topTab == 1)
            SliverToBoxAdapter(child: _buildFavoritesBody())
          else
            SliverToBoxAdapter(child: _buildHistoryBody()),
          const SliverToBoxAdapter(child: SizedBox(height: 88)),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Column(
        children: [
          const Text(
            'AI Smart Wardrobe',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _FloatingUploadChip(
                  onTap: _handleUploadClothes,
                ),
              ),
              const SizedBox(width: 8),
              _IconChip(
                icon: Icons.photo_library_outlined,
                onTap: _handleUploadClothes,
                semanticLabel: 'Open gallery to upload clothes',
              ),
              _IconChip(
                icon: Icons.menu,
                onTap: () => _showStub(context, 'Menu'),
              ),
              _IconChip(
                icon: Icons.favorite_border,
                onTap: () => setState(() => _topTab = 1),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showStub(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _handleUploadClothes() async {
    if (kIsWeb) {
      _showStub(
        context,
        'Photo upload is available on Android and iOS.',
      );
      return;
    }

    try {
      final picker = ImagePicker();
      final files = await picker.pickMultiImage(imageQuality: 85);
      if (files.isEmpty) return;

      var savedCount = 0;
      for (final file in files) {
        if (!mounted) return;
        final result = await showDialog<({WardrobeSection section, String name})>(
          context: context,
          barrierDismissible: false,
          builder: (context) => const AddClothingDialog(),
        );
        if (result == null) continue;

        await widget.wardrobeService.addFromGalleryFile(
          file: file,
          section: result.section,
          name: result.name,
        );
        savedCount++;
      }

      if (!mounted) return;
      if (savedCount > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              savedCount == 1
                  ? 'Saved 1 item to My Wardrobe.'
                  : 'Saved $savedCount items to My Wardrobe.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not use gallery: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Widget _buildSearchRow() {
    final showFloatingHint =
        _searchController.text.isEmpty && !_searchFocus.hasFocus;

    const searchInk = AppColors.navy;
    final hintSoft = AppColors.navy.withValues(alpha: 0.55);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(22),
          boxShadow: cardShadow(),
          border: Border.all(color: AppColors.navy.withValues(alpha: 0.12)),
        ),
        child: Row(
          children: [
            const SizedBox(width: 14),
            const Icon(Icons.search_rounded, color: searchInk, size: 24),
            const SizedBox(width: 8),
            Expanded(
              child: Stack(
                alignment: Alignment.centerLeft,
                clipBehavior: Clip.none,
                children: [
                  TextField(
                    controller: _searchController,
                    focusNode: _searchFocus,
                    textInputAction: TextInputAction.search,
                    cursorColor: searchInk,
                    onSubmitted: (_) => _handleSearchSubmit(),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: searchInk,
                    ),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      isDense: true,
                      hintText: showFloatingHint
                          ? null
                          : 'Ask the AI Stylist… What event are you going to?',
                      hintStyle: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: hintSoft,
                      ),
                    ),
                  ),
                  if (showFloatingHint)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 1000),
                            switchInCurve: Curves.easeInOutCubic,
                            switchOutCurve: Curves.easeInOutCubic,
                            layoutBuilder: (current, previous) {
                              return Stack(
                                alignment: Alignment.centerLeft,
                                clipBehavior: Clip.hardEdge,
                                children: [
                                  ...previous,
                                  if (current != null) current,
                                ],
                              );
                            },
                            transitionBuilder: (child, animation) {
                              return FadeTransition(
                                opacity: animation,
                                child: child,
                              );
                            },
                            child: Text(
                              _floatingHints[_hintIndex],
                              key: ValueKey<int>(_hintIndex),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: hintSoft,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Material(
              color: searchInk,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: _handleSearchSubmit,
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Icon(Icons.search_rounded, color: Colors.white, size: 22),
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildAiOutfitCard() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        elevation: 2,
        shadowColor: Colors.black12,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'AI outfit (Gemini)',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Uses Google Gemini when you run with GEMINI_API_KEY. Wardrobe + search bar = occasion hint.',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _aiGenerating ? null : _handleGenerateAiOutfit,
                icon: _aiGenerating
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.auto_awesome),
                label: Text(_aiGenerating ? 'Generating…' : 'Generate Outfit'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.navy,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopTabs() {
    const labels = ['New Outfit Ideas', 'Favorites', 'History'];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: List.generate(3, (i) {
          final selected = _topTab == i;
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: i < 2 ? 8 : 0),
              child: Material(
                color: selected ? AppColors.navy : AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                elevation: selected ? 0 : 0,
                shadowColor: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => setState(() => _topTab = i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            labels[i],
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: selected ? Colors.white : AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (selected) ...[
                          const SizedBox(width: 4),
                          const Icon(Icons.arrow_drop_down, color: Colors.white, size: 18),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildSuggestionsSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Here are 2 Outfit Suggestions (your wardrobe first):',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_suggestions.length < 2)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Not enough combinations for this event — try another search.',
                style: TextStyle(color: AppColors.textMuted),
              ),
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: OutfitStackWidget(
                    outfit: _suggestions[0],
                    onLike: () => _handleLike(_suggestions[0]),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: OutfitStackWidget(
                    outfit: _suggestions[1],
                    onLike: () => _handleLike(_suggestions[1]),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildRetryButton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Material(
        color: AppColors.pinkButton,
        borderRadius: BorderRadius.circular(28),
        elevation: 4,
        shadowColor: AppColors.pinkButton.withValues(alpha: 0.45),
        child: InkWell(
          borderRadius: BorderRadius.circular(28),
          onTap: _loading ? null : _handleRetry,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.refresh, color: Colors.white),
                const SizedBox(width: 10),
                Text(
                  _loading ? 'Generating…' : 'Retry (Get New Suggestions)',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHistoryStrip() {
    final rows = _displayHistory;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 0, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Outfit History:',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          if (rows.isEmpty)
            const Text(
              'Like an outfit to build your history.',
              style: TextStyle(color: AppColors.textMuted),
            )
          else
            SizedBox(
              height: 118,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: rows.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, i) => _HistoryCard(data: rows[i]),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFavoritesBody() {
    final rows = _displayHistory;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: rows.isEmpty
          ? const Text(
              'No favorites yet. Like an outfit from New Outfit Ideas.',
              style: TextStyle(color: AppColors.textMuted),
            )
          : ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: rows.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) => _HistoryListTile(data: rows[i]),
            ),
    );
  }

  Widget _buildHistoryBody() {
    return _buildFavoritesBody();
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final dt = parseCreatedAt(data['createdAt']);
    final dateStr = dt != null ? DateFormat('MMM d').format(dt) : '—';
    final event = data['event'] as String? ?? '';

    return Container(
      width: 160,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: cardShadow(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$dateStr · $event',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 12,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Row(
              children: [
                Expanded(child: _mini(data['topImageUrl'] as String?)),
                const SizedBox(width: 4),
                Expanded(child: _mini(data['bottomImageUrl'] as String?)),
                const SizedBox(width: 4),
                Expanded(child: _mini(data['shoesImageUrl'] as String?)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Widget _mini(String? url) {
    if (url == null || url.isEmpty) {
      return Container(
        decoration: BoxDecoration(
          color: AppColors.searchBorder,
          borderRadius: BorderRadius.circular(8),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.network(url, fit: BoxFit.cover),
    );
  }
}

class _HistoryListTile extends StatelessWidget {
  const _HistoryListTile({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final dt = parseCreatedAt(data['createdAt']);
    final dateStr = dt != null ? DateFormat('MMM d, y').format(dt) : '—';
    final title = data['title'] as String? ?? 'Outfit';
    final event = data['event'] as String? ?? '';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: cardShadow(),
      ),
      child: Row(
        children: [
          _thumb(data['topImageUrl'] as String?),
          const SizedBox(width: 8),
          _thumb(data['bottomImageUrl'] as String?),
          const SizedBox(width: 8),
          _thumb(data['shoesImageUrl'] as String?),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  '$dateStr · $event',
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _thumb(String? url) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 44,
        height: 44,
        child: url == null || url.isEmpty
            ? Container(color: AppColors.searchBorder)
            : Image.network(url, fit: BoxFit.cover),
      ),
    );
  }
}

/// Upload CTA: labels cross-fade slowly (no bounce / no slide).
class _FloatingUploadChip extends StatefulWidget {
  const _FloatingUploadChip({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_FloatingUploadChip> createState() => _FloatingUploadChipState();
}

class _FloatingUploadChipState extends State<_FloatingUploadChip> {
  Timer? _labelTimer;
  int _labelIndex = 0;

  static const _labels = [
    'Upload Clothes',
    'Tap to upload dress',
    'Add photos — tops & bottoms',
    'Build your smart wardrobe',
  ];

  @override
  void initState() {
    super.initState();
    _labelTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted) return;
      setState(() => _labelIndex = (_labelIndex + 1) % _labels.length);
    });
  }

  @override
  void dispose() {
    _labelTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      elevation: 2,
      shadowColor: AppColors.navy.withValues(alpha: 0.1),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: widget.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              const Icon(Icons.photo_camera_outlined, size: 22, color: AppColors.navy),
              const SizedBox(width: 10),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 1100),
                  switchInCurve: Curves.easeInOutCubic,
                  switchOutCurve: Curves.easeInOutCubic,
                  layoutBuilder: (current, previous) {
                    return Stack(
                      alignment: Alignment.centerLeft,
                      clipBehavior: Clip.hardEdge,
                      children: [
                        ...previous,
                        if (current != null) current,
                      ],
                    );
                  },
                  transitionBuilder: (child, anim) {
                    return FadeTransition(opacity: anim, child: child);
                  },
                  child: Text(
                    _labels[_labelIndex],
                    key: ValueKey<int>(_labelIndex),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: AppColors.navy,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IconChip extends StatelessWidget {
  const _IconChip({
    required this.icon,
    required this.onTap,
    this.semanticLabel,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Semantics(
              label: semanticLabel,
              button: true,
              child: Icon(
                icon,
                size: 20,
                color: AppColors.navy,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
