import '../models/clothing_item.dart';

/// Sample catalog: 5 tops, 5 bottoms, 5 shoes (online fashion-style images).
class ClothingCatalog {
  ClothingCatalog._();

  static const List<ClothingItem> tops = [
    ClothingItem(
      id: 'top_1',
      name: 'Soft Blue Off-Shoulder',
      category: ClothingCategory.top,
      imageUrl:
          'https://images.unsplash.com/photo-1576566588028-4147f3842f27?w=600&q=80',
      colors: ['blue', 'white'],
      outfitTypes: ['casual', 'college', 'party'],
    ),
    ClothingItem(
      id: 'top_2',
      name: 'Black Lace Top',
      category: ClothingCategory.top,
      imageUrl:
          'https://images.unsplash.com/photo-1594633312681-425c7b97ccd1?w=600&q=80',
      colors: ['black'],
      outfitTypes: ['party', 'casual'],
    ),
    ClothingItem(
      id: 'top_3',
      name: 'White Linen Shirt',
      category: ClothingCategory.top,
      imageUrl:
          'https://images.unsplash.com/photo-1596755094514-f87e34085b87?w=600&q=80',
      colors: ['white', 'cream'],
      outfitTypes: ['casual', 'college'],
    ),
    ClothingItem(
      id: 'top_4',
      name: 'Navy Knit Sweater',
      category: ClothingCategory.top,
      imageUrl:
          'https://images.unsplash.com/photo-1620799140408-edc5348a301a?w=600&q=80',
      colors: ['navy', 'blue'],
      outfitTypes: ['college', 'casual'],
    ),
    ClothingItem(
      id: 'top_5',
      name: 'Pastel Pink Blouse',
      category: ClothingCategory.top,
      imageUrl:
          'https://images.unsplash.com/photo-1564257631407-4deb1f99d992?w=600&q=80',
      colors: ['pink', 'rose'],
      outfitTypes: ['party', 'casual', 'college'],
    ),
  ];

  static const List<ClothingItem> bottoms = [
    ClothingItem(
      id: 'bot_1',
      name: 'White Pleated Skirt',
      category: ClothingCategory.bottom,
      imageUrl:
          'https://images.unsplash.com/photo-1595777457583-95e059d581b8?w=600&q=80',
      colors: ['white', 'cream'],
      outfitTypes: ['casual', 'college', 'party'],
    ),
    ClothingItem(
      id: 'bot_2',
      name: 'Cream Tailored Trousers',
      category: ClothingCategory.bottom,
      imageUrl:
          'https://images.unsplash.com/photo-1594938298603-c8148c4dae35?w=600&q=80',
      colors: ['cream', 'beige'],
      outfitTypes: ['party', 'casual'],
    ),
    ClothingItem(
      id: 'bot_3',
      name: 'Light Denim Jeans',
      category: ClothingCategory.bottom,
      imageUrl:
          'https://images.unsplash.com/photo-1541099649105-f69ad21f3246?w=600&q=80',
      colors: ['blue', 'denim'],
      outfitTypes: ['casual', 'college'],
    ),
    ClothingItem(
      id: 'bot_4',
      name: 'Charcoal Midi Skirt',
      category: ClothingCategory.bottom,
      imageUrl:
          'https://images.unsplash.com/photo-1583496661160-fb5886a0aa0b?w=600&q=80',
      colors: ['grey', 'charcoal'],
      outfitTypes: ['college', 'casual'],
    ),
    ClothingItem(
      id: 'bot_5',
      name: 'Black Slim Pants',
      category: ClothingCategory.bottom,
      imageUrl:
          'https://images.unsplash.com/photo-1594938291221-94f313b0a5d1?w=600&q=80',
      colors: ['black'],
      outfitTypes: ['party', 'casual', 'college'],
    ),
  ];

  static const List<ClothingItem> shoesList = [
    ClothingItem(
      id: 'shoe_1',
      name: 'White Sneakers',
      category: ClothingCategory.shoes,
      imageUrl:
          'https://images.unsplash.com/photo-1549298916-b41d501d3772?w=600&q=80',
      colors: ['white'],
      outfitTypes: ['casual', 'college'],
    ),
    ClothingItem(
      id: 'shoe_2',
      name: 'Tan Strappy Sandals',
      category: ClothingCategory.shoes,
      imageUrl:
          'https://images.unsplash.com/photo-1543163521-1bf539c55dd2?w=600&q=80',
      colors: ['tan', 'beige'],
      outfitTypes: ['party', 'casual'],
    ),
    ClothingItem(
      id: 'shoe_3',
      name: 'Black Heels',
      category: ClothingCategory.shoes,
      imageUrl:
          'https://images.unsplash.com/photo-1543163521-11de4c1d6e0a?w=600&q=80',
      colors: ['black'],
      outfitTypes: ['party', 'casual'],
    ),
    ClothingItem(
      id: 'shoe_4',
      name: 'Navy Loafers',
      category: ClothingCategory.shoes,
      imageUrl:
          'https://images.unsplash.com/photo-1533867617858-e7b97e060526?w=600&q=80',
      colors: ['navy', 'blue'],
      outfitTypes: ['college', 'casual'],
    ),
    ClothingItem(
      id: 'shoe_5',
      name: 'Pastel Slip-ons',
      category: ClothingCategory.shoes,
      imageUrl:
          'https://images.unsplash.com/photo-1600180758890-6b94519a8ba6?w=600&q=80',
      colors: ['pink', 'pastel'],
      outfitTypes: ['casual', 'college', 'party'],
    ),
  ];
}
