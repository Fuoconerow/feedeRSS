import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:dart_rss/dart_rss.dart';
import 'package:collection/collection.dart';
import 'package:xml/xml.dart';
import '../models/feed_source.dart';
import '../models/feed_item.dart';
import '../helpers/database_helper.dart';
import 'package:csv/csv.dart';
import '../models/feed_search_result.dart';
import 'settings_provider.dart';

class ImportResult {
  final int success;
  final int failed;
  final int total;
  
  ImportResult({required this.success, required this.failed, required this.total});
}

enum AddSourceStatus {
  success,
  duplicate,
  invalidUrl,
  networkError,
  unsupportedFormat,
  unknownError
}

class AddSourceResult {
  final AddSourceStatus status;
  final String? message;
  
  AddSourceResult(this.status, {this.message});
}

class FeedProvider with ChangeNotifier {
  List<FeedSource> _sources = [];
  List<FeedItem> _items = [];
  List<FeedItem> _filteredItems = [];
  
  // Cache for filtered items by page index
  final Map<int, List<FeedItem>> _pageCache = {};
  bool _isLoading = false;

  // Filter criteria
  List<String>? _filterCategories;
  String? _filterLanguage;
  DateTime? _filterStartDate;
  DateTime? _filterEndDate;
  bool _filterOnlyFavorites = false;
  int? _soloSourceId;
  String? _searchQuery;
  Set<String> _searchFields = {'title'}; // Default to title search

  List<FeedSource> get sources => _sources;
  List<FeedItem> get items => _filteredItems; // Return filtered items
  bool get isLoading => _isLoading;

  List<String>? get filterCategories => _filterCategories;
  String? get filterLanguage => _filterLanguage;
  DateTime? get filterStartDate => _filterStartDate;
  DateTime? get filterEndDate => _filterEndDate;
  bool get filterOnlyFavorites => _filterOnlyFavorites;
  int? get soloSourceId => _soloSourceId;
  String? get searchQuery => _searchQuery;
  Set<String> get searchFields => _searchFields;

  int getCategoryUsageCount(String categoryId) {
    return _sources.where((s) => s.categories.contains(categoryId)).length;
  }

  List<FeedSource> getSourcesByCategory(String categoryId) {
    return _sources.where((s) => s.categories.contains(categoryId)).toList();
  }

  List<FeedItem> _bookmarks = [];
  List<FeedItem> get bookmarks => _bookmarks;

  final DatabaseHelper _dbHelper = DatabaseHelper();

  FeedProvider() {
    _init();
  }

  Future<void> _init() async {
    await loadSources();
    await loadBookmarks();
  }

  Future<void> loadBookmarks() async {
    _bookmarks = await _dbHelper.getBookmarks();
    notifyListeners();
  }

  Future<void> toggleBookmark(FeedItem item) async {
    final exists = isBookmarked(item.link);
    if (exists) {
      await _dbHelper.deleteBookmark(item.link);
    } else {
      await _dbHelper.insertBookmark(item);
    }
    await loadBookmarks();
  }

  bool isBookmarked(String link) {
    return _bookmarks.any((item) => item.link == link);
  }

  Future<void> loadSources({bool refreshFeeds = true}) async {
    _sources = await _dbHelper.getSources();
    _sources.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    notifyListeners();
    if (refreshFeeds && _sources.isNotEmpty) {
      await fetchFeeds();
    }
  }



  Future<bool> loadDefaultFeeds(String csvUrl) async {
    try {
      final response = await http.get(Uri.parse(csvUrl));
      if (response.statusCode == 200) {
        final content = utf8.decode(response.bodyBytes);
        await importCsv(content, replaceDuplicates: false);
        return true;
      }
    } catch (e) {
      debugPrint('Error loading default feeds: $e');
    }
    return false;
  }

  Future<void> updateSourcesBatch(List<FeedSource> sources) async {
    await _dbHelper.updateSourcesBatch(sources);
    await loadSources();
  }

  void setFilters({
    List<String>? categories,
    String? language,
    DateTime? startDate,
    DateTime? endDate,
    bool? onlyFavorites,
    String? searchQuery,
    Set<String>? searchFields,
  }) {
    if (categories != null) {
      _filterCategories = categories;
      _filterOnlyFavorites = false;
    }
    if (language != null) _filterLanguage = language;
    _filterStartDate = startDate;
    _filterEndDate = endDate;
    if (onlyFavorites != null) {
      _filterOnlyFavorites = onlyFavorites;
      if (_filterOnlyFavorites) _filterCategories = null;
    }
    if (searchQuery != null) _searchQuery = searchQuery;
    if (searchFields != null) _searchFields = searchFields;
    _applyFilters();
    notifyListeners();
  }

  void setSearchQuery(String? query) {
    _searchQuery = query;
    _applyFilters();
    notifyListeners();
  }

  void setSearchFields(Set<String> fields) {
    _searchFields = fields;
    _applyFilters();
    notifyListeners();
  }

  void clearCategoryFilter() {
    _filterCategories = null;
    _applyFilters();
    notifyListeners();
  }

  void toggleOnlyFavorites() {
    _filterOnlyFavorites = !_filterOnlyFavorites;
    if (_filterOnlyFavorites) {
      _filterCategories = null;
    }
    _applyFilters();
    notifyListeners();
  }

  void toggleSoloSource(int? id) {
    if (_soloSourceId == id) {
      _soloSourceId = null;
    } else {
      _soloSourceId = id;
    }
    _applyFilters();
    notifyListeners();
  }

  void clearFilters() {
    _filterCategories = null;
    _filterLanguage = null;
    _filterStartDate = null;
    _filterEndDate = null;
    _filterOnlyFavorites = false;
    _searchQuery = null;
    _applyFilters();
    notifyListeners();
  }

  void _applyFilters() {
    _applyFiltersAndCache(-1); // No cache key for current filters
  }
  
  void _applyFiltersAndCache(int cacheKey) {
    final uniqueItems = <String, FeedItem>{};

    for (var item in _items) {
      final key = '${item.link}_${item.title}';
      if (uniqueItems.containsKey(key)) continue;

      final source = _sources.firstWhereOrNull((s) => s.name == item.sourceName);

      if (_searchQuery != null && _searchQuery!.isNotEmpty) {
        final query = _searchQuery!.toLowerCase();
        bool match = false;
        if (_searchFields.contains('title') && item.title.toLowerCase().contains(query)) {
          match = true;
        }
        if (!match && _searchFields.contains('subtitle') && item.description.toLowerCase().contains(query)) {
          match = true;
        }
        if (!match && _searchFields.contains('body') && (item.fullContent ?? '').toLowerCase().contains(query)) {
          match = true;
        }
        if (!match) continue;
      }

      if (_soloSourceId != null) {
        if (source == null || source.id != _soloSourceId) continue;
      }

      if (_filterOnlyFavorites) {
        if (source == null || !source.isFavorite) continue;
      }

      if (_filterLanguage != null && _filterLanguage!.isNotEmpty) {
        if (source == null || source.language != _filterLanguage) continue;
      }

      // Updated Category Logic (OR logic with hierarchy)
      if (_filterCategories != null) {
        if (_filterCategories!.isEmpty) {
          // If filter list is active but empty (e.g. empty Group), show nothing.
          continue;
        }

        if (source == null) continue;
        
        // Flat Category Logic: direct match
        bool match = false;
        for (var sourceCat in source.categories) {
          if (_filterCategories!.contains(sourceCat)) {
            match = true;
            break;
          }
        }

        if (!match) continue;
      }

      if (_filterStartDate != null) {
        if (item.pubDate.isBefore(_filterStartDate!)) continue;
      }
      if (_filterEndDate != null) {
        final end = _filterEndDate!.add(const Duration(days: 1));
        if (item.pubDate.isAfter(end)) continue;
      }
      
      uniqueItems[key] = item;
    }
    
    final filtered = uniqueItems.values.toList();
    filtered.sort((a, b) => b.pubDate.compareTo(a.pubDate));
    
    if (cacheKey >= 0) {
      // Cache for specific page
      _pageCache[cacheKey] = filtered;
    } else {
      // Current filter (not cached)
      _filteredItems = filtered;
    }
  }
  
  // Get cached items for a specific page
  List<FeedItem>? getCachedItems(int page) {
    return _pageCache[page];
  }
  
  // Check if page is cached
  bool isPageCached(int page) {
    return _pageCache.containsKey(page);
  }
  
  // Cache filtered items for a specific page with given categories
  void cachePage(int page, List<String>? categories, bool onlyFavorites) {
    // Save current filter state
    final savedCategories = _filterCategories;
    final savedOnlyFavorites = _filterOnlyFavorites;
    
    // Apply new filter and cache
    _filterCategories = categories;
    _filterOnlyFavorites = onlyFavorites;
    _applyFiltersAndCache(page);
    
    // Restore filter state
    _filterCategories = savedCategories;
    _filterOnlyFavorites = savedOnlyFavorites;
  }
  
  // Clear cache (called when feeds are refreshed)
  void clearPageCache() {
    _pageCache.clear();
  }
  
  // Pre-load adjacent pages
  void preloadAdjacentPages(int currentPage, List<List<String>>? allCategories, bool hasFavorites) {
    if (_isLoading || _items.isEmpty) return;
    
    // Pre-load left page (if exists)
    if (currentPage > 0 && allCategories != null && currentPage <= allCategories.length) {
      if (!isPageCached(currentPage - 1)) {
        cachePage(currentPage - 1, allCategories[currentPage - 1], false);
      }
    }
    
    // Pre-load right page (if exists)
    if (allCategories != null && currentPage + 1 < allCategories.length) {
      if (!isPageCached(currentPage + 1)) {
        cachePage(currentPage + 1, allCategories[currentPage + 1], false);
      }
    }
    
    // Pre-load favorites page (if not cached)
    if (hasFavorites && !isPageCached(7)) {
      cachePage(7, null, true);
    }
  }

  Future<AddSourceResult> addSource(String name, String url, {List<String>? categories}) async {
    final result = await _addSourceInternal(name, url, categories: categories);
    if (result.status == AddSourceStatus.success) {
      await loadSources();
    }
    return result;
  }

  Future<AddSourceResult> _addSourceInternal(String name, String url, {List<String>? categories}) async {
    String inputUrl = url.trim();
    if (inputUrl.isEmpty) return AddSourceResult(AddSourceStatus.invalidUrl);

    List<String> variants = [];
    if (!inputUrl.startsWith('http://') && !inputUrl.startsWith('https://')) {
      variants.add('https://www.$inputUrl');
      variants.add('http://www.$inputUrl');
      variants.add('https://$inputUrl');
      variants.add('http://$inputUrl');
    } else {
      variants.add(inputUrl);
    }

    dynamic lastError;

    for (String variant in variants) {
      final cleanUrl = variant.toLowerCase();
      if (_sources.any((s) => s.url.trim().toLowerCase() == cleanUrl)) {
        return AddSourceResult(AddSourceStatus.duplicate); 
      }

      String finalName = name;
      String? finalLang;
      List<String> detectedCategories = [];
      if (categories != null && categories.isNotEmpty) {
        detectedCategories.addAll(categories);
      }

      try {
        final uri = Uri.parse(variant);
        if (!uri.hasAbsolutePath) {
          lastError = 'URL non valido';
          continue;
        }

        final response = await http.get(uri, headers: {
          'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36',
        }).timeout(const Duration(seconds: 10));

        if (response.statusCode == 200) {
          final body = _decodeBody(response);
          bool isValid = false;
          String? iconUrl;
          
          try {
            var rss = RssFeed.parse(body);
            if (name.isEmpty) finalName = rss.title ?? variant;
            finalLang = rss.language;
            // Removed auto-extraction of categories from feed to avoid unwanted strings
            iconUrl = rss.image?.url;
            isValid = true;
          } catch (_) {
            try {
              var atom = AtomFeed.parse(body);
              if (name.isEmpty) finalName = atom.title ?? variant;
              iconUrl = atom.icon ?? atom.logo;
              isValid = true;
            } catch (_) {}
          }

          if (isValid) {
            if (finalLang != null && finalLang.contains('-')) {
              finalLang = finalLang.split('-').first.toLowerCase();
            } else if (finalLang != null) {
              finalLang = finalLang.toLowerCase();
            }

            if (iconUrl == null) {
              iconUrl = '${uri.scheme}://${uri.host}/favicon.ico';
            }

            if (finalLang == null || finalLang.isEmpty) {
              final host = uri.host.toLowerCase();
              if (host.endsWith('.it')) finalLang = 'it';
              else if (host.endsWith('.fr')) finalLang = 'fr';
              else if (host.endsWith('.es')) finalLang = 'es';
              else if (host.endsWith('.de')) finalLang = 'de';
              else if (host.endsWith('.uk') || host.endsWith('.us')) finalLang = 'en';
            }

            final source = FeedSource(
              name: finalName.isEmpty ? variant : finalName,
              url: variant,
              language: finalLang,
              categories: detectedCategories.isNotEmpty ? detectedCategories : ['a062'],
              iconUrl: iconUrl,
            );
            await _dbHelper.insertSource(source);
            return AddSourceResult(AddSourceStatus.success);
          } else {
            lastError = AddSourceStatus.unsupportedFormat;
          }
        } else {
          lastError = 'Errore HTTP ${response.statusCode}';
        }
      } catch (e) {
        lastError = e;
        debugPrint('Error trying variant $variant: $e');
      }
    }

    if (lastError is AddSourceStatus) return AddSourceResult(lastError);
    if (lastError.toString().contains('SocketException')) {
      return AddSourceResult(AddSourceStatus.networkError, message: 'Impossibile raggiungere il server');
    }
    return AddSourceResult(AddSourceStatus.unknownError, message: lastError?.toString());
  }

  Future<void> tryRepairLanguage(FeedSource source) async {
    if (source.language != null && source.language!.isNotEmpty) return;

    try {
      final uri = Uri.parse(source.url);
      final response = await http.get(uri, headers: {
        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36',
      }).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final body = _decodeBody(response);
        String? detectedLang;

        try {
          var rss = RssFeed.parse(body);
          detectedLang = rss.language;
        } catch (_) {
          try {
            // For Atom, language is often in the feed element attribute xml:lang
            // dart_rss might not expose it directly in a simple way, let's try manual XML parsing if needed
            final document = XmlDocument.parse(body);
            final feed = document.findElements('feed').firstOrNull;
            detectedLang = feed?.getAttribute('xml:lang') ?? feed?.getAttribute('lang');
          } catch (_) {}
        }

        if (detectedLang != null && detectedLang.isNotEmpty) {
          if (detectedLang.contains('-')) {
            detectedLang = detectedLang.split('-').first.toLowerCase();
          } else {
            detectedLang = detectedLang.toLowerCase();
          }

          final updated = source.copyWith(language: detectedLang);
          await updateSource(updated);
          debugPrint('Language repaired for ${source.name}: $detectedLang');
        } else {
          // Fallback: Check TLD of the URL
          final host = uri.host.toLowerCase();
          String? fallbackLang;
          
          if (host.endsWith('.it')) fallbackLang = 'it';
          else if (host.endsWith('.fr')) fallbackLang = 'fr';
          else if (host.endsWith('.es')) fallbackLang = 'es';
          else if (host.endsWith('.de')) fallbackLang = 'de';
          else if (host.endsWith('.uk') || host.endsWith('.us')) fallbackLang = 'en';
          
          if (fallbackLang != null) {
            final updated = source.copyWith(language: fallbackLang);
            await updateSource(updated);
            debugPrint('Language repaired via TLD Fallback for ${source.name}: $fallbackLang');
          }
        }
      }
    } catch (e) {
      debugPrint('Error repairing language for ${source.url}: $e');
    }
  }

  Future<void> updateSource(FeedSource source) async {
    await _dbHelper.updateSource(source);
    await loadSources();
  }

  Future<void> deleteSource(int id) async {
    if (_soloSourceId == id) {
      _soloSourceId = null;
    }
    await _dbHelper.deleteSource(id);
    await loadSources();
  }

  Future<void> deleteSourcesBatch(List<int> ids) async {
    for (var id in ids) {
      if (_soloSourceId == id) {
        _soloSourceId = null;
      }
    }
    await _dbHelper.deleteSourcesBatch(ids);
    await loadSources(refreshFeeds: true);
  }

  Future<void> toggleSource(FeedSource source) async {
    final updated = source.copyWith(isEnabled: !source.isEnabled);
    await updateSource(updated);
  }

  Future<void> toggleFavorite(FeedSource source) async {
    final updated = source.copyWith(isFavorite: !source.isFavorite);
    await updateSource(updated);
  }

  Future<void> fetchFeeds() async {
    _isLoading = true;
    _items = []; // Clear current items to show progression
    _filteredItems = [];
    clearPageCache(); // Clear cache when feeds are refreshed
    notifyListeners();

    final activeSources = _sources.where((s) => s.isEnabled).toList();
    
    // Sort so favorites are processed in the first async "batch" 
    activeSources.sort((a, b) {
      if (a.isFavorite && !b.isFavorite) return -1;
      if (!a.isFavorite && b.isFavorite) return 1;
      return 0;
    });

    if (activeSources.isEmpty) {
      _isLoading = false;
      notifyListeners();
      return;
    }

    int completed = 0;
    final total = activeSources.length;
    final updateInterval = 3; // Update UI every 3 sources for better performance

    // Collect all items first, then filter once at the end
    final List<FeedItem> allFetchedItems = [];
    
    // Parallel fetch with batched UI updates for better performance
    await Future.wait(activeSources.map((source) async {
      try {
        final fetchedItems = await _fetchItemsForSource(source);
        allFetchedItems.addAll(fetchedItems);
        
        completed++;
        
        // Update UI periodically to show progress but less frequently
        if (completed % updateInterval == 0 || completed == total) {
          _items.addAll(allFetchedItems);
          allFetchedItems.clear();
          _items.sort((a, b) => b.pubDate.compareTo(a.pubDate));
          _applyFilters();
          notifyListeners();
        }
      } catch (e) {
        debugPrint('Error fetching ${source.url}: $e');
      } finally {
        if (completed == total) {
          _isLoading = false;
          notifyListeners();
        }
      }
    }));
  }
  
  // Get items for a specific page (from cache or apply filters)
  List<FeedItem> getItemsForPage(int page, List<List<String>>? allCategories, bool hasFavorites) {
    // Check cache first
    final cached = getCachedItems(page);
    if (cached != null) {
      return cached;
    }
    
    // If not cached, apply filters based on page
    if (page == 7) {
      // Favorites
      _filterOnlyFavorites = true;
      _filterCategories = null;
      _applyFilters();
      return _filteredItems;
    } else if (page >= 0 && allCategories != null && page < allCategories.length) {
      // Groups
      _filterCategories = allCategories[page];
      _filterOnlyFavorites = false;
      _applyFilters();
      return _filteredItems;
    } else {
      // No filter
      _filterCategories = null;
      _filterOnlyFavorites = false;
      _applyFilters();
      return _filteredItems;
    }
  }

  Future<List<FeedItem>> _fetchItemsForSource(FeedSource source) async {
    List<FeedItem> sourceItems = [];
    try {
      final response = await http.get(
        Uri.parse(source.url),
        headers: {
          'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final body = _decodeBody(response);
        
        try {
          var rssFeed = RssFeed.parse(body);
            final xmlDoc = XmlDocument.parse(body);
            final items = xmlDoc.findAllElements('item').toList();

            for (var i = 0; i < rssFeed.items.length; i++) {
              final item = rssFeed.items[i];
              String? imgUrl = _extractImageFromRss(item);

              // Fallback for custom <image> tags (like in Vivere Pesaro)
              if (imgUrl == null && i < items.length) {
                final customImg = items[i].findElements('image').firstOrNull?.innerText;
                if (customImg != null && customImg.trim().isNotEmpty) {
                  imgUrl = customImg.trim();
                }
              }

              String? vidUrl = _extractVideoFromRss(item);
              sourceItems.add(FeedItem(
                title: item.title ?? 'No title',
                link: item.link ?? '',
                description: item.description ?? '',
                fullContent: item.content?.value ?? item.description,
                imageUrl: imgUrl,
                videoUrl: vidUrl,
                pubDate: _sanitizePubDate(_parsePubDate(item.pubDate)),
                sourceName: source.name,
                sourceIconUrl: source.iconUrl,
              ));
            }
        } catch (_) {
          try {
            var atomFeed = AtomFeed.parse(body);
            for (var entry in atomFeed.items) {
              String? imgUrl = _extractImageFromAtom(entry);
              String? vidUrl = _extractVideoFromAtom(entry);
              sourceItems.add(FeedItem(
                title: entry.title ?? 'No title',
                link: entry.links.firstOrNull?.href ?? '',
                description: entry.summary ?? '',
                fullContent: entry.content ?? entry.summary,
                imageUrl: imgUrl,
                videoUrl: vidUrl,
                pubDate: _sanitizePubDate(entry.updated != null 
                    ? _parsePubDate(entry.updated) : null),
                sourceName: source.name,
                sourceIconUrl: source.iconUrl,
              ));
            }
          } catch (_) {}
        }
      }
    } catch (e) {
      debugPrint('Network error for ${source.url}: $e');
    }
    return sourceItems;
  }

  DateTime _sanitizePubDate(DateTime? date) {
    final now = DateTime.now();
    if (date == null) return now;
    // Buffer of 1 hour to account for server clock discrepancies
    if (date.isAfter(now.add(const Duration(hours: 1)))) {
      return DateTime(1970); // Put it at the very bottom
    }
    return date;
  }

  String? _extractImageFromRss(RssItem item) {
    // Only use enclosure if it's an image
    if (item.enclosure?.url != null && item.enclosure!.url!.isNotEmpty && (item.enclosure!.type?.contains('image') ?? true)) {
      return item.enclosure!.url;
    }
    
    // Check media:content for images
    if (item.media?.contents != null) {
      for (var content in item.media!.contents) {
        if ((content.medium == 'image' || (content.type?.contains('image') ?? false)) && content.url != null && content.url!.isNotEmpty) {
          return content.url;
        }
      }
    }

    // Check media:thumbnails for images (common in Corriere.it and others)
    if (item.media?.thumbnails != null && item.media!.thumbnails.isNotEmpty) {
      final url = item.media!.thumbnails.first.url;
      if (url != null && url.isNotEmpty) return url;
    }

    if (item.description != null) {
      final match = RegExp(r'<img[^>]+src=["' + "'" + r']([^"' + "'" + r'>]+)["' + "'" + r']', caseSensitive: false).firstMatch(item.description!);
      if (match != null && match.group(1)!.isNotEmpty) return match.group(1);
    }
    if (item.content?.value != null) {
       final match = RegExp(r'<img[^>]+src=["' + "'" + r']([^"' + "'" + r'>]+)["' + "'" + r']', caseSensitive: false).firstMatch(item.content!.value);
       if (match != null && match.group(1)!.isNotEmpty) return match.group(1);
    }
    return null;
  }

  String? _extractVideoFromRss(RssItem item) {
    // Check enclosure for video
    if (item.enclosure?.url != null && (item.enclosure!.type?.contains('video') ?? false)) {
      return item.enclosure!.url;
    }
    
    // Check media:content for video
    if (item.media?.contents != null) {
      for (var content in item.media!.contents) {
        if (content.medium == 'video' || (content.type?.contains('video') ?? false)) {
          return content.url;
        }
      }
    }
    return null;
  }

  String? _extractImageFromAtom(AtomItem item) {
    if (item.summary != null) {
      final match = RegExp(r'<img[^>]+src=["' + "'" + r']([^"' + "'" + r'>]+)["' + "'" + r']', caseSensitive: false).firstMatch(item.summary!);
      if (match != null && match.group(1)!.isNotEmpty) return match.group(1);
    }
    if (item.content != null) {
      final match = RegExp(r'<img[^>]+src=["' + "'" + r']([^"' + "'" + r'>]+)["' + "'" + r']', caseSensitive: false).firstMatch(item.content!);
      if (match != null && match.group(1)!.isNotEmpty) return match.group(1);
    }
    return null;
  }

  String? _extractVideoFromAtom(AtomItem item) {
    // Atom enclosures are usually in links with rel="enclosure"
    for (var link in item.links) {
      if (link.rel == 'enclosure' && (link.type?.contains('video') ?? false)) {
        return link.href;
      }
    }
    return null;
  }

  DateTime? _parsePubDate(String? pubDate) {
    if (pubDate == null) return null;
    try {
      return DateTime.parse(pubDate);
    } catch (_) {
      try {
        final months = {
          'Jan': 1, 'Feb': 2, 'Mar': 3, 'Apr': 4, 'May': 5, 'Jun': 6,
          'Jul': 7, 'Aug': 8, 'Sep': 9, 'Oct': 10, 'Nov': 11, 'Dec': 12
        };
        String cleanDate = pubDate.contains(',') ? pubDate.split(',')[1].trim() : pubDate.trim();
        List<String> parts = cleanDate.split(RegExp(r'\s+'));
        if (parts.length >= 4) {
          int day = int.parse(parts[0]);
          int? month = months[parts[1]];
          int year = int.parse(parts[2]);
          List<String> timeParts = parts[3].split(':');
          int hour = int.parse(timeParts[0]);
          int minute = int.parse(timeParts[1]);
          int second = timeParts.length > 2 ? int.parse(timeParts[2]) : 0;
          DateTime dt = DateTime(year, month ?? 1, day, hour, minute, second);
          if (parts.length >= 5) {
            String zone = parts[4];
            if (zone.startsWith('+') || zone.startsWith('-')) {
              int factor = zone.startsWith('+') ? 1 : -1;
              int offsetHours = int.parse(zone.substring(1, 3));
              int offsetMinutes = int.parse(zone.substring(3, 5));
              Duration offset = Duration(hours: offsetHours, minutes: offsetMinutes) * factor;
              return dt.subtract(offset).toLocal();
            }
          }
          return dt;
        }
      } catch (e) {
        debugPrint('Failed to parse date $pubDate: $e');
      }
    }
    return null;
  }

  String generateCsv() {
    final buffer = StringBuffer();
    buffer.writeln('nome;lingua;categoria;url');
    for (var source in _sources) {
      final name = source.name.replaceAll(';', ',');
      final lang = (source.language ?? '').replaceAll(';', ',');
      final cat = source.categories.join(',').replaceAll(';', ',');
      final url = source.url.replaceAll(';', ',');
      buffer.writeln('$name;$lang;$cat;$url');
    }
    return buffer.toString();
  }

  Future<ImportResult> importCsv(String csvContent, {required bool replaceDuplicates}) async {
    final result = await _importCsvInternal(csvContent, replaceDuplicates: replaceDuplicates);
    await loadSources();
    return result;
  }

  Future<ImportResult> _importCsvInternal(String csvContent, {required bool replaceDuplicates}) async {
    final rows = const CsvToListConverter(fieldDelimiter: ';', eol: '\n').convert(csvContent.replaceAll('\r\n', '\n'));
    if (rows.isEmpty) return ImportResult(success: 0, failed: 0, total: 0);

    int startRow = 0;
    if (rows[0].isNotEmpty && rows[0][0].toString().toLowerCase().contains('nome')) {
      startRow = 1;
    }

    int success = 0;
    int failed = 0;
    int totalProcessed = 0;

    for (int i = startRow; i < rows.length; i++) {
      final row = rows[i];
      if (row.isEmpty) continue;

      totalProcessed++;
      if (row.length < 4) {
        failed++;
        continue;
      }

      final name = row[0].toString().trim();
      final lang = row[1].toString().trim();
      final cat = row[2].toString().trim();
      final url = row[3].toString().trim();

      if (url.isEmpty) {
        failed++;
        continue;
      }

      final cleanUrl = url.toLowerCase();
      final existing = _sources.firstWhereOrNull((s) => s.url.toLowerCase() == cleanUrl);

      if (existing != null) {
        if (replaceDuplicates) {
          final updated = existing.copyWith(
            name: name.isEmpty ? existing.name : name,
            language: lang.isEmpty ? null : lang,
            categories: cat.isEmpty ? ['a062'] : cat.split(','),
          );
          await _dbHelper.updateSource(updated);
          success++;
        } else {
          success++;
        }
      } else {
        final result = await _addSourceInternal(name, url, categories: cat.isEmpty ? ['a062'] : cat.split(','));
        if (result.status == AddSourceStatus.success) {
          success++;
          if (lang.isNotEmpty) {
            final sourcesFromDb = await _dbHelper.getSources();
            final last = sourcesFromDb.lastWhereOrNull((s) => s.url == url);
            if (last != null) {
              await _dbHelper.updateSource(last.copyWith(language: lang));
            }
          }
        } else {
          failed++;
        }
      }
    }
    return ImportResult(success: success, failed: failed, total: totalProcessed);
  }

  Future<List<FeedSearchResult>> searchOnlineFeeds(String query) async {
    if (query.isEmpty) return [];
    
    try {
      final response = await http.get(
        Uri.parse('https://cloud.feedly.com/v3/search/feeds?query=${Uri.encodeComponent(query)}&count=20'),
      );

      if (response.statusCode == 200) {
        final body = _decodeBody(response);
        final data = json.decode(body);
        final results = data['results'] as List;
        return results.map((item) => FeedSearchResult.fromJson(item)).toList();
      }
    } catch (e) {
      debugPrint('Error searching feeds: $e');
    }
    return [];
  }

  Future<int> checkFeedActivity(String url) async {
    try {
      final uri = Uri.parse(url);
      final response = await http.get(uri, headers: {
        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36',
      }).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final body = _decodeBody(response);
        int count = 0;
        final fifteenDaysAgo = DateTime.now().subtract(const Duration(days: 15));

        try {
          var rss = RssFeed.parse(body);
          for (var item in rss.items) {
            final date = _parsePubDate(item.pubDate);
            if (date != null && date.isAfter(fifteenDaysAgo)) {
              count++;
            }
          }
        } catch (_) {
          try {
            var atom = AtomFeed.parse(body);
            for (var entry in atom.items) {
              final date = entry.updated != null ? _parsePubDate(entry.updated) : null;
              if (date != null && date.isAfter(fifteenDaysAgo)) {
                count++;
              }
            }
          } catch (_) {}
        }
        return count;
      }
    } catch (e) {
      debugPrint('Error checking feed activity for $url: $e');
    }
    return -1; // Error or no items
  }

  Future<List<FeedItem>> fetchTemporaryFeed(String url) async {
    try {
      final uri = Uri.parse(url);
      final response = await http.get(uri, headers: {
        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36',
      }).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final body = _decodeBody(response);
        List<FeedItem> items = [];

        try {
          var rssFeed = RssFeed.parse(body);
          final xmlDoc = XmlDocument.parse(body);
          final xmlItems = xmlDoc.findAllElements('item').toList();

          for (var i = 0; i < rssFeed.items.length; i++) {
            final item = rssFeed.items[i];
            String? imgUrl = _extractImageFromRss(item);
            
            if (imgUrl == null && i < xmlItems.length) {
              final customImg = xmlItems[i].findElements('image').firstOrNull?.innerText;
              if (customImg != null && customImg.trim().isNotEmpty) {
                imgUrl = customImg.trim();
              }
            }

            String sName = rssFeed.title ?? 'Preview';

            items.add(FeedItem(
              title: item.title ?? 'No title',
              link: item.link ?? '',
              description: item.description ?? '',
              fullContent: item.content?.value ?? item.description,
              imageUrl: imgUrl,
              videoUrl: _extractVideoFromRss(item),
              pubDate: _sanitizePubDate(_parsePubDate(item.pubDate)),
              sourceName: sName,
              sourceIconUrl: rssFeed.image?.url,
            ));
          }
        } catch (_) {
          try {
            var atomFeed = AtomFeed.parse(body);
            for (var entry in atomFeed.items) {
              String sName = atomFeed.title ?? 'Preview';

              items.add(FeedItem(
                title: entry.title ?? 'No title',
                link: entry.links.firstOrNull?.href ?? '',
                description: entry.summary ?? '',
                fullContent: entry.content ?? entry.summary,
                imageUrl: _extractImageFromAtom(entry),
                videoUrl: _extractVideoFromAtom(entry),
                pubDate: _sanitizePubDate(entry.updated != null ? _parsePubDate(entry.updated) : null),
                sourceName: sName,
                sourceIconUrl: atomFeed.icon ?? atomFeed.logo,
              ));
            }
          } catch (_) {}
        }
        
        items.sort((a, b) => b.pubDate.compareTo(a.pubDate));
        return items;
      }
    } catch (e) {
      debugPrint('Error fetching temporary feed: $e');
    }
    return [];
  }

  String _decodeBody(http.Response response) {
    // 1. Check Content-Type header
    final contentType = response.headers['content-type']?.toLowerCase() ?? '';
    
    // 2. Peek into the first few bytes to find XML declaration
    final len = response.bodyBytes.length < 500 ? response.bodyBytes.length : 500;
    final initialString = String.fromCharCodes(response.bodyBytes.sublist(0, len)).toLowerCase();
    
    // Prioritize explicit encoding from XML or Header if it's NOT UTF-8
    if (contentType.contains('charset=iso-8859-1') || 
        contentType.contains('charset=latin1') ||
        contentType.contains('charset=windows-1252') ||
        initialString.contains('encoding="iso-8859-1"') || 
        initialString.contains("encoding='iso-8859-1'") ||
        initialString.contains('encoding="windows-1252"') ||
        initialString.contains("encoding='windows-1252'")) {
      return latin1.decode(response.bodyBytes);
    }

    // Default strategy: Try UTF-8 (strictly), fallback to Latin1
    // We avoid allowMalformed: true here because we WANT it to fail 
    // if it's actually an older encoding like ISO-8859-1.
    try {
      return utf8.decode(response.bodyBytes);
    } catch (_) {
      // If UTF-8 fails, it's almost certainly an 8-bit encoding like Latin1
      return latin1.decode(response.bodyBytes);
    }
  }

  // Full export/import functionality
  String generateFullExport(SettingsProvider settings) {
    final exportData = {
      'version': '1.0',
      'exportDate': DateTime.now().toIso8601String(),
      'settings': {
        'defaultLanguage': settings.defaultLanguage,
        'imageHeight': settings.imageHeight,
        'defaultHomeGroupId': settings.defaultHomeGroupId,
        'customCategories': settings.customCategories,
        'feedGroups': settings.feedGroups.map((g) => g.toJson()).toList(),
      },
      'sources': _sources.map((s) => {
        'name': s.name,
        'url': s.url,
        'isEnabled': s.isEnabled,
        'language': s.language,
        'categories': s.categories,
        'isFavorite': s.isFavorite,
        'iconUrl': s.iconUrl,
      }).toList(),
    };
    return jsonEncode(exportData);
  }

  Future<FullImportResult> importFullExport(String jsonContent, SettingsProvider settings) async {
    try {
      final data = jsonDecode(jsonContent);
      
      // Validate structure
      if (!data.containsKey('settings') || !data.containsKey('sources')) {
        return FullImportResult(success: false, message: 'Formato file non valido');
      }

      final settingsData = data['settings'] as Map<String, dynamic>;
      final sourcesData = data['sources'] as List;
      
      // Import settings
      if (settingsData.containsKey('defaultLanguage')) {
        await settings.setDefaultLanguage(settingsData['defaultLanguage']);
      }
      if (settingsData.containsKey('imageHeight')) {
        await settings.setImageHeight(settingsData['imageHeight']);
      }
      if (settingsData.containsKey('defaultHomeGroupId')) {
        await settings.setDefaultHomeGroupId(settingsData['defaultHomeGroupId']);
      }
      
      // Import custom categories
      if (settingsData.containsKey('customCategories')) {
        final customCats = settingsData['customCategories'] as Map<String, dynamic>;
        for (var entry in customCats.entries) {
          await settings.addCustomCategory(entry.value as String);
        }
      }
      
      // Import feed groups
      if (settingsData.containsKey('feedGroups')) {
        final groups = settingsData['feedGroups'] as List;
        for (var groupData in groups) {
          final group = FeedGroup.fromJson(groupData);
          await settings.updateFeedGroup(group);
        }
      }
      
      // Import sources
      int imported = 0;
      int errors = 0;
      
      for (var sourceData in sourcesData) {
        try {
          final url = sourceData['url'] as String;
          final name = sourceData['name'] as String;
          final isEnabled = sourceData['isEnabled'] as bool? ?? true;
          final language = sourceData['language'] as String?;
          final categories = (sourceData['categories'] as List<dynamic>?)?.cast<String>() ?? ['a062'];
          final isFavorite = sourceData['isFavorite'] as bool? ?? false;
          final iconUrl = sourceData['iconUrl'] as String?;
          
          final cleanUrl = url.toLowerCase();
          final existing = _sources.firstWhereOrNull((s) => s.url.toLowerCase() == cleanUrl);
          
          if (existing != null) {
            // Update existing
            final updated = existing.copyWith(
              name: name.isEmpty ? existing.name : name,
              isEnabled: isEnabled,
              language: language ?? existing.language,
              categories: categories,
              isFavorite: isFavorite,
              iconUrl: iconUrl ?? existing.iconUrl,
            );
            await _dbHelper.updateSource(updated);
            imported++;
          } else {
            // Add new
            final source = FeedSource(
              name: name,
              url: url,
              isEnabled: isEnabled,
              language: language,
              categories: categories,
              isFavorite: isFavorite,
              iconUrl: iconUrl,
            );
            await _dbHelper.insertSource(source);
            imported++;
          }
        } catch (e) {
          errors++;
          debugPrint('Error importing source: $e');
        }
      }
      
      await loadSources();
      
      return FullImportResult(
        success: true,
        message: 'Importati $imported fonti. $errors errori.',
        sourcesImported: imported,
        sourcesErrors: errors,
      );
    } catch (e) {
      debugPrint('Error importing full backup: $e');
      return FullImportResult(success: false, message: 'Errore durante l\'importazione: $e');
    }
  }
}

class FullImportResult {
  final bool success;
  final String message;
  final int sourcesImported;
  final int sourcesErrors;
  
  FullImportResult({
    required this.success,
    required this.message,
    this.sourcesImported = 0,
    this.sourcesErrors = 0,
  });
}
