import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/outfit_suggestion.dart';
import '../theme/app_theme.dart';

/// One outfit as **three square tiles** (top → bottom → shoes), sized to column width.
class OutfitStackWidget extends StatelessWidget {
  const OutfitStackWidget({
    super.key,
    required this.outfit,
    required this.onLike,
  });

  final OutfitSuggestion outfit;
  final VoidCallback onLike;

  static const double _tileGap = 12;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          outfit.title,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 15,
            height: 1.2,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.searchBorder),
            boxShadow: cardShadow(),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: _GarmentCard(
                  label: 'Top',
                  imageUrl: outfit.top.imageUrl,
                  localPath: outfit.top.localPath,
                ),
              ),
              const SizedBox(height: _tileGap),
              AspectRatio(
                aspectRatio: 1,
                child: _GarmentCard(
                  label: 'Bottom',
                  imageUrl: outfit.bottom.imageUrl,
                  localPath: outfit.bottom.localPath,
                ),
              ),
              const SizedBox(height: _tileGap),
              AspectRatio(
                aspectRatio: 1,
                child: _GarmentCard(
                  label: 'Shoes',
                  imageUrl: outfit.shoes.imageUrl,
                  localPath: outfit.shoes.localPath,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Semantics(
          button: true,
          label: 'Like outfit ${outfit.title}',
          child: Material(
            color: AppColors.navy,
            borderRadius: BorderRadius.circular(14),
            elevation: 2,
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onLike,
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 14, horizontal: 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.thumb_up_alt_outlined, color: Colors.white, size: 20),
                    SizedBox(width: 10),
                    Text(
                      'Like this look',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    SizedBox(width: 6),
                    Icon(Icons.chevron_right, color: Colors.white, size: 22),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _GarmentCard extends StatelessWidget {
  const _GarmentCard({
    required this.label,
    required this.imageUrl,
    this.localPath,
  });

  final String label;
  final String imageUrl;
  final String? localPath;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Stack(
        fit: StackFit.expand,
        children: [
          _buildImage(),
          Positioned(
            left: 10,
            top: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.95),
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImage() {
    final path = localPath;
    if (!kIsWeb && path != null && path.isNotEmpty) {
      return Image.file(
        File(path),
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    }
    if (imageUrl.isNotEmpty) {
      return Image.network(
        imageUrl,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(
            color: AppColors.searchBorder,
            alignment: Alignment.center,
            child: const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        },
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    }
    return _placeholder();
  }

  Widget _placeholder() {
    return Container(
      color: AppColors.searchBorder,
      alignment: Alignment.center,
      child: const Icon(Icons.checkroom_outlined, color: AppColors.textMuted, size: 40),
    );
  }
}
