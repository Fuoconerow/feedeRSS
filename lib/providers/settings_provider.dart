import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../helpers/category_constants.dart';

class FeedGroup {
  String id;
  String name;
  int iconCodePoint;
  List<String> categories; // IDs of selected categories (macro or sub)

  FeedGroup({
    required this.id,
    required this.name,
    required this.iconCodePoint,
    required this.categories,
  });

  IconData get icon => CategoryConstants.getIconByCodePoint(iconCodePoint);

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'iconCodePoint': iconCodePoint,
    'categories': categories,
  };

  factory FeedGroup.fromJson(Map<String, dynamic> json) {
    return FeedGroup(
      id: json['id'],
      name: json['name'],
      iconCodePoint: json['iconCodePoint'],
      categories: List<String>.from(json['categories'] ?? []),
    );
  }
}

class SettingsProvider with ChangeNotifier {
  static const String _keyLang = 'default_lang';
  static const String _keyFeedGroups = 'feed_groups';
  static const String _keyCustomCategories = 'custom_categories';
  static const String _keyDefaultHome = 'default_home_group_id';
  static const String _keyImageHeight = 'home_image_height';
  
  String _defaultLanguage = 'it';
  String? _defaultHomeGroupId;
  String _imageHeight = 'small'; // 'none', 'small', 'medium', 'full'
  bool _isLoaded = false;
  List<FeedGroup> _feedGroups = [];
  Map<String, String> _customCategories = {};

  String get defaultLanguage => _defaultLanguage;
  String? get defaultHomeGroupId => _defaultHomeGroupId;
  String get imageHeight => _imageHeight;
  bool get isLoaded => _isLoaded;
  List<FeedGroup> get feedGroups => _feedGroups;
  Map<String, String> get customCategories => _customCategories;

  static const Map<String, String> supportedLanguages = {
    'it': 'Italiano',
    'en': 'English',
    'es': 'Español',
    'fr': 'Français',
    'de': 'Deutsch',
    'pt': 'Português',
    'nl': 'Nederlands',
    'ru': 'Русский',
    'zh': '中文 (Chinese)',
    'ja': '日本語 (Japanese)',
    'ko': '한국어 (Korean)',
    'no': 'Norsk',
    'sv': 'Svenska',
    'da': 'Dansk',
    'fi': 'Suomi',
    'pl': 'Polski',
    'tr': 'Türkçe',
    'el': 'Ελληνικά',
    'cs': 'Čeština',
    'hu': 'Magyar',
    'ro': 'Română',
  };

  SettingsProvider() {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _defaultLanguage = prefs.getString(_keyLang) ?? 'it';
    _defaultHomeGroupId = prefs.getString(_keyDefaultHome);
    _imageHeight = prefs.getString(_keyImageHeight) ?? 'small';
    
    // Load custom categories
    final customCatsString = prefs.getString(_keyCustomCategories);
    if (customCatsString != null) {
      try {
        final Map<String, dynamic> decoded = jsonDecode(customCatsString);
        _customCategories = decoded.map((key, value) => MapEntry(key, value as String));
      } catch (e) {
        debugPrint('Error loading custom categories: $e');
      }
    }

    final groupsString = prefs.getString(_keyFeedGroups);
    if (groupsString != null) {
      try {
        final List<dynamic> decoded = jsonDecode(groupsString);
        _feedGroups = decoded.map((e) => FeedGroup.fromJson(e)).toList();
      } catch (e) {
        debugPrint('Error loading groups: $e');
        _initializeDefaultGroups();
      }
    } else {
      _initializeDefaultGroups();
    }
    
    // Sanitize groupings: remove invalid categories
    final validCategoryIds = {
      ...CategoryConstants.categories.keys,
      ..._customCategories.keys,
    };
    
    bool sanitizationOccurred = false;
    for (var group in _feedGroups) {
      final initialCount = group.categories.length;
      group.categories = group.categories.where((catId) => validCategoryIds.contains(catId)).toList();
      if (group.categories.length != initialCount) {
        sanitizationOccurred = true;
      }
    }
    
    if (sanitizationOccurred) {
      await _saveGroups();
    }

    _isLoaded = true;
    notifyListeners();
  }

  void _initializeDefaultGroups() {
    _feedGroups = [
      FeedGroup(id: 'g1', name: 'Raggruppamento 1', iconCodePoint: Icons.filter_1.codePoint, categories: []),
      FeedGroup(id: 'g2', name: 'Raggruppamento 2', iconCodePoint: Icons.filter_2.codePoint, categories: []),
      FeedGroup(id: 'g3', name: 'Raggruppamento 3', iconCodePoint: Icons.filter_3.codePoint, categories: []),
      FeedGroup(id: 'g4', name: 'Raggruppamento 4', iconCodePoint: Icons.filter_4.codePoint, categories: []),
      FeedGroup(id: 'g5', name: 'Raggruppamento 5', iconCodePoint: Icons.filter_5.codePoint, categories: []),
      FeedGroup(id: 'g6', name: 'Raggruppamento 6', iconCodePoint: Icons.filter_6.codePoint, categories: []),
      FeedGroup(id: 'g7', name: 'Raggruppamento 7', iconCodePoint: Icons.filter_7.codePoint, categories: []),
    ];
    _saveGroups();
  }

  Future<void> setDefaultLanguage(String langCode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLang, langCode);
    _defaultLanguage = langCode;
    notifyListeners();
  }

  Future<void> setDefaultHomeGroupId(String? groupId) async {
    final prefs = await SharedPreferences.getInstance();
    if (groupId == null) {
      await prefs.remove(_keyDefaultHome);
    } else {
      await prefs.setString(_keyDefaultHome, groupId);
    }
    _defaultHomeGroupId = groupId;
    notifyListeners();
  }

  Future<void> setImageHeight(String height) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyImageHeight, height);
    _imageHeight = height;
    notifyListeners();
  }

  Future<void> addCustomCategory(String name) async {
    final id = 'c_${DateTime.now().millisecondsSinceEpoch}';
    _customCategories[id] = name;
    await _saveCustomCategories();
    notifyListeners();
  }

  Future<void> removeCustomCategory(String id) async {
    if (_customCategories.containsKey(id)) {
      _customCategories.remove(id);
      // Optional: remove from all feed groups too
      for (var group in _feedGroups) {
        group.categories.remove(id);
      }
      await _saveGroups(); // Saved because we modified categories in groups
      await _saveCustomCategories();
      notifyListeners();
    }
  }

  Future<void> _saveCustomCategories() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyCustomCategories, jsonEncode(_customCategories));
  }

  Future<void> updateFeedGroup(FeedGroup updatedGroup) async {
    final index = _feedGroups.indexWhere((g) => g.id == updatedGroup.id);
    if (index != -1) {
      _feedGroups[index] = updatedGroup;
      await _saveGroups();
      notifyListeners();
    }
  }

  Future<void> _saveGroups() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = jsonEncode(_feedGroups.map((g) => g.toJson()).toList());
    await prefs.setString(_keyFeedGroups, jsonString);
  }
}
