import 'package:flutter/material.dart';

class CategoryConstants {
  // New Hierarchical Structure
  // Map<MacroCategoryID, Map<String, dynamic>>
  static const Map<String, Map<String, dynamic>> categories = {
    'a001': {'name': 'Africa', 'icon': Icons.public},
    'a002': {'name': 'Ambiente', 'icon': Icons.eco},
    'a003': {'name': 'America Latina', 'icon': Icons.public},
    'a004': {'name': 'Android', 'icon': Icons.android},
    'a005': {'name': 'Apple', 'icon': Icons.apple},
    'a006': {'name': 'Arte', 'icon': Icons.palette},
    'a007': {'name': 'Asia', 'icon': Icons.public},
    'a008': {'name': 'Benessere', 'icon': Icons.spa},
    'a009': {'name': 'Biologia', 'icon': Icons.science},
    'a010': {'name': 'Borsa', 'icon': Icons.trending_up},
    'a011': {'name': 'Calcio', 'icon': Icons.sports_soccer},
    'a012': {'name': 'Chimica', 'icon': Icons.science},
    'a013': {'name': 'Comportamento', 'icon': Icons.psychology},
    'a014': {'name': 'Console', 'icon': Icons.sports_esports},
    'a015': {'name': 'Cronaca', 'icon': Icons.gavel},
    'a016': {'name': 'Cucina', 'icon': Icons.restaurant},
    'a017': {'name': 'Cultura', 'icon': Icons.menu_book},
    'a018': {'name': 'Ecologia', 'icon': Icons.nature_people},
    'a019': {'name': 'Economia', 'icon': Icons.attach_money},
    'a020': {'name': 'Educazione', 'icon': Icons.school},
    'a021': {'name': 'eSport', 'icon': Icons.videogame_asset},
    'a022': {'name': 'Europa', 'icon': Icons.public},
    'a023': {'name': 'Film', 'icon': Icons.movie},
    'a024': {'name': 'Finanza', 'icon': Icons.account_balance_wallet},
    'a025': {'name': 'Fisica', 'icon': Icons.science},
    'a026': {'name': 'Fitness', 'icon': Icons.fitness_center},
    'a027': {'name': 'Fotografia', 'icon': Icons.camera_alt},
    'a028': {'name': 'Gadget', 'icon': Icons.devices},
    'a029': {'name': 'Hardware', 'icon': Icons.memory},
    'a030': {'name': 'Lavoro', 'icon': Icons.work},
    'a031': {'name': 'Letteratura', 'icon': Icons.book},
    'a032': {'name': 'Locale', 'icon': Icons.place},
    'a033': {'name': 'Manga', 'icon': Icons.brush},
    'a034': {'name': 'Medicina', 'icon': Icons.medical_services},
    'a035': {'name': 'Medio Oriente', 'icon': Icons.public},
    'a036': {'name': 'Meme', 'icon': Icons.mood},
    'a037': {'name': 'Moda', 'icon': Icons.checkroom},
    'a038': {'name': 'Mondo', 'icon': Icons.language},
    'a039': {'name': 'Motori', 'icon': Icons.directions_car},
    'a040': {'name': 'Musica', 'icon': Icons.music_note},
    'a041': {'name': 'NBA', 'icon': Icons.sports_basketball},
    'a042': {'name': 'News', 'icon': Icons.newspaper},
    'a043': {'name': 'Nintendo', 'icon': Icons.videogame_asset},
    'a044': {'name': 'Oceania', 'icon': Icons.public},
    'a045': {'name': 'Paranormale', 'icon': Icons.auto_fix_high},
    'a046': {'name': 'PC Gaming', 'icon': Icons.desktop_windows},
    'a047': {'name': 'PlayStation', 'icon': Icons.videogame_asset},
    'a048': {'name': 'Politica', 'icon': Icons.account_balance},
    'a049': {'name': 'Religione', 'icon': Icons.church},
    'a050': {'name': 'Ricerca', 'icon': Icons.search},
    'a051': {'name': 'Scienza', 'icon': Icons.science},
    'a052': {'name': 'Serie TV', 'icon': Icons.tv},
    'a053': {'name': 'Smartphone', 'icon': Icons.smartphone},
    'a054': {'name': 'Social Media', 'icon': Icons.share},
    'a055': {'name': 'Software', 'icon': Icons.code},
    'a056': {'name': 'Spazio', 'icon': Icons.rocket_launch},
    'a057': {'name': 'Sport', 'icon': Icons.sports},
    'a058': {'name': 'Storia', 'icon': Icons.history},
    'a059': {'name': 'Tecnologia', 'icon': Icons.computer},
    'a060': {'name': 'Tennis', 'icon': Icons.sports_tennis},
    'a061': {'name': 'USA', 'icon': Icons.flag},
    'a062': {'name': 'Varie', 'icon': Icons.category},
    'a063': {'name': 'Viaggi', 'icon': Icons.flight},
    'a064': {'name': 'Videogame', 'icon': Icons.sports_esports},
    'a065': {'name': 'Web', 'icon': Icons.wifi},
    'a066': {'name': 'Xbox', 'icon': Icons.videogame_asset},
    'a067': {'name': 'Animali', 'icon': Icons.pets},
    'a068': {'name': 'Gossip', 'icon': Icons.chat_bubble_outline},
    'a069': {'name': 'Istruzione', 'icon': Icons.school},
    'a070': {'name': 'Intrattenimento', 'icon': Icons.movie_filter},
    'a071': {'name': 'Spettacolo', 'icon': Icons.theater_comedy},
    'a072': {'name': 'Televisione', 'icon': Icons.tv},
    'a073': {'name': 'Salute', 'icon': Icons.health_and_safety},
    'a074': {'name': 'Anime', 'icon': Icons.smart_display},
    'a075': {'name': 'Astrologia', 'icon': Icons.star},
    
    // Default Groups Initial Setup (7 Groups)
    'g1': {'name': 'Raggruppamento 1', 'icon': Icons.filter_1},
    'g2': {'name': 'Raggruppamento 2', 'icon': Icons.filter_2},
    'g3': {'name': 'Raggruppamento 3', 'icon': Icons.filter_3},
    'g4': {'name': 'Raggruppamento 4', 'icon': Icons.filter_4},
    'g5': {'name': 'Raggruppamento 5', 'icon': Icons.filter_5},
    'g6': {'name': 'Raggruppamento 6', 'icon': Icons.filter_6},
    'g7': {'name': 'Raggruppamento 7', 'icon': Icons.filter_7},

    'fav': {'name': 'Preferiti', 'icon': Icons.star},
  };

  // Helper to get category name by ID
  static String getCategoryName(String id, {Map<String, String>? customCategories}) {
    if (categories.containsKey(id)) {
      return categories[id]!['name'];
    }
    if (customCategories != null && customCategories.containsKey(id)) {
      return customCategories[id]!;
    }
    return '$id (!)';
  }

  static bool isValidCategory(String id, {Map<String, String>? customCategories}) {
    if (categories.containsKey(id)) return true;
    if (customCategories != null && customCategories.containsKey(id)) return true;
    return false;
  }

  static IconData getCategoryIcon(String id) {
     if (categories.containsKey(id)) {
      return categories[id]!['icon'];
    }
    return Icons.category;
  }

  // Available icons for customization
  static const Map<String, IconData> availableIcons = {
    // Numeric defaults (1-7) - Using filter_n for consistency (looks_n stops at 6)
    'filter_1': Icons.filter_1,
    'filter_2': Icons.filter_2,
    'filter_3': Icons.filter_3,
    'filter_4': Icons.filter_4,
    'filter_5': Icons.filter_5,
    'filter_6': Icons.filter_6,
    'filter_7': Icons.filter_7,
    
    // Others
    'newspaper': Icons.newspaper,
    'public': Icons.public,
    'science': Icons.science,
    'computer': Icons.computer,
    'sports_esports': Icons.sports_esports,
    'movie': Icons.movie,
    'palette': Icons.palette,
    'music_note': Icons.music_note,
    'sports_soccer': Icons.sports_soccer,
    'attach_money': Icons.attach_money,
    'spa': Icons.spa,
    'wifi': Icons.wifi,
    'school': Icons.school,
    'saved_search': Icons.saved_search,
    'eco': Icons.eco,
    'pets': Icons.pets,
    'directions_car': Icons.directions_car,
    'home': Icons.home,
    'work': Icons.work,
    'flight': Icons.flight,
    'restaurant': Icons.restaurant,
    'local_cafe': Icons.local_cafe,
    'book': Icons.book,
    'brush': Icons.brush,
    'camera_alt': Icons.camera_alt,
    'videocam': Icons.videocam,
    'mic': Icons.mic,
    'headset': Icons.headset,
    'sports_basketball': Icons.sports_basketball,
    'sports_tennis': Icons.sports_tennis,
    'sports_motorsports': Icons.sports_motorsports,
    'shopping_cart': Icons.shopping_cart,
    'trending_up': Icons.trending_up,
    'group': Icons.group,
    'favorite': Icons.favorite,
    'star': Icons.star,
    'bolt': Icons.bolt,
    'lightbulb': Icons.lightbulb,
    'whatshot': Icons.whatshot,
  };

  /// Helper to solve tree-shaking issues by returning a constant IconData
  static IconData getIconByCodePoint(int codePoint) {
    // Try to find a constant matching the codePoint
    for (var icon in availableIcons.values) {
      if (icon.codePoint == codePoint) return icon;
    }
    // Fallback for default categories icons
    for (var cat in categories.values) {
      final icon = cat['icon'] as IconData;
      if (icon.codePoint == codePoint) return icon;
    }
    // If no constant found, return a default constant icon
    // This avoids non-constant IconData instantiation which breaks tree-shaking
    return Icons.help_outline;
  }
}