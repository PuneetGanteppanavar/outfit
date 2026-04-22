import 'package:flutter/material.dart';

import '../models/stylist_shop_idea.dart';
import '../services/ai_service.dart' show AiService, GeminiQuotaException;
import '../services/stylist_favorites_service.dart';
import '../theme/app_theme.dart';

/// AI Stylist: Gemini suggests **shop-online** outfits + favorites.
class StylistScreen extends StatefulWidget {
  const StylistScreen({
    super.key,
    required this.aiService,
    required this.favoritesService,
  });

  final AiService aiService;
  final StylistFavoritesService favoritesService;

  @override
  State<StylistScreen> createState() => _StylistScreenState();
}

class _StylistScreenState extends State<StylistScreen> {
  final TextEditingController _occasionController = TextEditingController();
  List<StylistShopIdea> _ideas = [];
  List<StylistShopIdea> _favorites = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _reloadFavorites();
  }

  Future<void> _reloadFavorites() async {
    final list = await widget.favoritesService.loadAll();
    if (mounted) setState(() => _favorites = list);
  }

  @override
  void dispose() {
    _occasionController.dispose();
    super.dispose();
  }

  Future<void> _handleLoadIdeas() async {
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      final list = await widget.aiService.fetchStylistShopIdeas(
        occasion: _occasionController.text,
      );
      if (!mounted) return;
      setState(() => _ideas = list);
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
            content: Text('Could not load ideas: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _handleAddFavorite(StylistShopIdea idea) async {
    await widget.favoritesService.add(idea);
    await _reloadFavorites();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Saved "${idea.title}" to favorites.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _handleRemoveFavorite(String id) async {
    await widget.favoritesService.remove(id);
    await _reloadFavorites();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'AI Stylist',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Trendy outfits you can shop online — keywords help you search your favorite stores.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textMuted,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _occasionController,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      labelText: 'Occasion or vibe (optional)',
                      hintText: 'e.g. brunch, date night, office',
                      filled: true,
                      fillColor: AppColors.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _loading ? null : _handleLoadIdeas,
                    icon: _loading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.shopping_bag_outlined),
                    label: Text(_loading ? 'Loading…' : 'Get shop-ready outfit ideas'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.navy,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_ideas.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, i) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _ShopIdeaCard(
                      idea: _ideas[i],
                      isFavorite: _favorites.any((f) => f.id == _ideas[i].id),
                      onFavorite: () => _handleAddFavorite(_ideas[i]),
                    ),
                  ),
                  childCount: _ideas.length,
                ),
              ),
            ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
              child: Row(
                children: [
                  const Icon(Icons.favorite, color: AppColors.pinkButton, size: 22),
                  const SizedBox(width: 8),
                  const Text(
                    'Favorite looks',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_favorites.isEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  'Tap the heart on an idea above to save shopping inspiration here.',
                  style: TextStyle(color: AppColors.textMuted, height: 1.4),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, i) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _ShopIdeaCard(
                      idea: _favorites[i],
                      isFavorite: true,
                      onFavorite: () => _handleRemoveFavorite(_favorites[i].id),
                      favoriteAsRemove: true,
                    ),
                  ),
                  childCount: _favorites.length,
                ),
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 96)),
        ],
      ),
    );
  }
}

class _ShopIdeaCard extends StatelessWidget {
  const _ShopIdeaCard({
    required this.idea,
    required this.isFavorite,
    required this.onFavorite,
    this.favoriteAsRemove = false,
  });

  final StylistShopIdea idea;
  final bool isFavorite;
  final VoidCallback onFavorite;
  final bool favoriteAsRemove;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      elevation: 3,
      shadowColor: Colors.black12,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        idea.title,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        idea.hook,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textMuted,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onFavorite,
                  tooltip: favoriteAsRemove ? 'Remove from favorites' : 'Add to favorites',
                  icon: Icon(
                    favoriteAsRemove
                        ? Icons.delete_outline
                        : (isFavorite ? Icons.favorite : Icons.favorite_border),
                    color: favoriteAsRemove ? AppColors.textMuted : AppColors.pinkButton,
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            ...idea.pieces.map(
              (p) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.softBlue.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        p.role,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navy,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.description,
                            style: const TextStyle(
                              fontSize: 13,
                              height: 1.3,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          if (p.searchKeywords.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Shop search: ${p.searchKeywords}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontStyle: FontStyle.italic,
                                color: AppColors.softBlue,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tips',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              idea.stylingTips,
              style: const TextStyle(
                fontSize: 13,
                height: 1.35,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
