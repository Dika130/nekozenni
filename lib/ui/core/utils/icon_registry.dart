import 'package:material_ui/material_ui.dart';

class CategoryIconOption {
  const CategoryIconOption(this.key, this.label, this.icon);

  final String key;
  final String label;
  final IconData icon;
}

class NekoIconRegistry {
  NekoIconRegistry._();

  static const List<CategoryIconOption> options = [
    CategoryIconOption('food', 'Makan', Icons.restaurant_rounded),
    CategoryIconOption('coffee', 'Kopi', Icons.local_cafe_rounded),
    CategoryIconOption('transport', 'Transport', Icons.directions_car_rounded),
    CategoryIconOption('fuel', 'Bensin', Icons.local_gas_station_rounded),
    CategoryIconOption('shopping', 'Belanja', Icons.shopping_bag_rounded),
    CategoryIconOption('bill', 'Tagihan', Icons.receipt_long_rounded),
    CategoryIconOption('subscription', 'Langganan', Icons.autorenew_rounded),
    CategoryIconOption('wifi', 'Internet', Icons.wifi_rounded),
    CategoryIconOption('bolt', 'Listrik', Icons.bolt_rounded),
    CategoryIconOption('game', 'Hiburan', Icons.sports_esports_rounded),
    CategoryIconOption('anime', 'Anime/Hobi', Icons.auto_awesome_rounded),
    CategoryIconOption('health', 'Kesehatan', Icons.favorite_rounded),
    CategoryIconOption('home', 'Kos/Rumah', Icons.home_rounded),
    CategoryIconOption('edu', 'Edukasi', Icons.school_rounded),
    CategoryIconOption('pet', 'Kucing', Icons.pets_rounded),
    CategoryIconOption('salary', 'Gaji', Icons.account_balance_wallet_rounded),
    CategoryIconOption('work', 'Freelance', Icons.laptop_mac_rounded),
    CategoryIconOption('gift', 'Bonus', Icons.card_giftcard_rounded),
    CategoryIconOption('invest', 'Investasi', Icons.trending_up_rounded),
    CategoryIconOption('other', 'Lainnya', Icons.category_rounded),
  ];

  static const List<String> colorPaletteHex = [
    '#FF7A00', // Cyber Orange
    '#FFA033', // Solar Amber
    '#FF5722', // Deep Flame
    '#FFFFFF', // Pure White
    '#D1D5DB', // Bright Silver
    '#9CA3AF', // Cool Gray
    '#6B7280', // Titanium Gray
    '#34D399', // Mint Income
    '#38BDF8', // Ice Sky
    '#F59E0B', // Gold Spark
    '#FF453A', // Signal Red
    '#A78BFA', // Soft Violet
  ];

  static IconData iconFor(String key) {
    for (final opt in options) {
      if (opt.key == key) return opt.icon;
    }
    return Icons.category_rounded;
  }

  static Color colorFromHex(String hex) {
    final cleaned = hex.replaceAll('#', '').trim();
    final value = int.tryParse(cleaned.length == 6 ? 'FF$cleaned' : cleaned, radix: 16);
    return Color(value ?? 0xFFFF7A00);
  }
}
