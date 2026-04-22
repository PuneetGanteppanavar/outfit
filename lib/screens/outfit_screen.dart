import 'package:flutter/material.dart';

import '../models/displayed_ai_outfit.dart';
import '../services/ai_service.dart';
import '../services/firebase_auth_helper.dart';
import '../services/firestore_dresses_service.dart';
import '../theme/app_theme.dart';

/// Loads Firestore `dresses`, asks Gemini for 2 outfits, matches `imageUrl`s, displays cards.
class OutfitScreen extends StatefulWidget {
  const OutfitScreen({super.key, required this.aiService});

  final AiService aiService;

  @override
  State<OutfitScreen> createState() => _OutfitScreenState();
}

class _OutfitScreenState extends State<OutfitScreen> {
  final FirestoreDressesService _dressesService = FirestoreDressesService();

  bool _loading = false;
  List<DisplayedAiOutfit> _outfits = const [];
  String? _error;

  Future<void> _handleGenerateOutfit() async {
    // Block double-taps / overlapping API calls (quota-friendly).
    if (_loading) return;

    setState(() {
      _loading = true;
      _error = null;
      _outfits = const [];
    });

    try {
      final user = await ensureAnonymousSignIn();
      if (user == null) {
        throw StateError(
          'Not signed in. Enable Anonymous authentication in Firebase.',
        );
      }

      final dresses = await _dressesService.fetchDresses(user);
      if (dresses.isEmpty) {
        throw StateError('No clothes in Firestore yet. Upload from the home screen.');
      }

      final combos = await widget.aiService
          .generateTwoOutfitCombosFromFirestoreDresses(dresses);

      final built = <DisplayedAiOutfit>[];
      for (var i = 0; i < combos.length; i++) {
        final c = combos[i];
        final top = FirestoreDressesService.matchDressByTypeAndName(
          dresses: dresses,
          type: 'top',
          nameGuess: c['top'] ?? '',
        );
        final bottom = FirestoreDressesService.matchDressByTypeAndName(
          dresses: dresses,
          type: 'bottom',
          nameGuess: c['bottom'] ?? '',
        );
        final shoes = FirestoreDressesService.matchDressByTypeAndName(
          dresses: dresses,
          type: 'shoes',
          nameGuess: c['shoes'] ?? '',
        );

        built.add(
          DisplayedAiOutfit(
            label: 'Outfit ${i + 1}',
            topUrl: FirestoreDressesService.imageUrlOf(top),
            bottomUrl: FirestoreDressesService.imageUrlOf(bottom),
            shoesUrl: FirestoreDressesService.imageUrlOf(shoes),
            topLabel: (top?['name'] as String?) ?? c['top'] ?? 'Top',
            bottomLabel: (bottom?['name'] as String?) ?? c['bottom'] ?? 'Bottom',
            shoesLabel: (shoes?['name'] as String?) ?? c['shoes'] ?? 'Shoes',
          ),
        );
      }

      if (!mounted) return;
      setState(() => _outfits = built);
    } on GeminiQuotaException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '$e');
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI outfit combos'),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton.icon(
                onPressed: _loading ? null : _handleGenerateOutfit,
                icon: _loading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.auto_awesome),
                label: Text(_loading ? 'Generating…' : 'Generate outfit'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: AppColors.softBlue,
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(
                  _error!,
                  style: const TextStyle(color: Colors.red, height: 1.35),
                ),
              ],
              const SizedBox(height: 24),
              if (_loading && _outfits.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: CircularProgressIndicator(),
                  ),
                )
              else
                ..._outfits.map(_buildOutfitCard),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOutfitCard(DisplayedAiOutfit o) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Card(
        elevation: 3,
        shadowColor: Colors.black26,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                o.label,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 16),
              _slotRow('Top', o.topUrl, o.topLabel),
              const SizedBox(height: 12),
              _slotRow('Bottom', o.bottomUrl, o.bottomLabel),
              const SizedBox(height: 12),
              _slotRow('Shoes', o.shoesUrl, o.shoesLabel),
            ],
          ),
        ),
      ),
    );
  }

  Widget _slotRow(String slot, String? url, String label) {
    return Column(
      children: [
        Text(
          slot,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: AppColors.textMuted,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: AspectRatio(
            aspectRatio: 1,
            child: url != null && url.isNotEmpty
                ? Image.network(
                    url,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _placeholder(label),
                  )
                : _placeholder(label),
          ),
        ),
      ],
    );
  }

  Widget _placeholder(String label) {
    return Container(
      color: AppColors.searchBorder,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(12),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 13,
          color: AppColors.textMuted,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
