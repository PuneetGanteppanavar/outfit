/// One AI-suggested row of three Cloudinary/Firestore images.
class DisplayedAiOutfit {
  const DisplayedAiOutfit({
    required this.label,
    this.topUrl,
    this.bottomUrl,
    this.shoesUrl,
    this.topLabel = '',
    this.bottomLabel = '',
    this.shoesLabel = '',
  });

  final String label;
  final String? topUrl;
  final String? bottomUrl;
  final String? shoesUrl;
  final String topLabel;
  final String bottomLabel;
  final String shoesLabel;
}
