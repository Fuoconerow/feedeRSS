import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:dart_rss/dart_rss.dart';
import 'package:collection/collection.dart';
import 'package:xml/xml.dart';
import '../models/feed_source.dart';
import '../models/feed_item.dart';
import '../helpers/database_helper.dart';

class FeedProvider with ChangeNotifier {
  List<FeedSource> _sources = [];
  List<FeedItem> _items = [];
  List<FeedItem> _filteredItems = [];
  bool _isLoading = false;

  // Filter criteria
  String? _filterCategory;
  String? _filterLanguage;
  DateTime? _filterStartDate;
  DateTime? _filterEndDate;
  bool _filterOnlyFavorites = false;
  int? _soloSourceId;

  List<FeedSource> get sources => _sources;
  List<FeedItem> get items => _filteredItems; // Return filtered items
  bool get isLoading => _isLoading;

  String? get filterCategory => _filterCategory;
  String? get filterLanguage => _filterLanguage;
  DateTime? get filterStartDate => _filterStartDate;
  DateTime? get filterEndDate => _filterEndDate;
  bool get filterOnlyFavorites => _filterOnlyFavorites;
  int? get soloSourceId => _soloSourceId;

  final DatabaseHelper _dbHelper = DatabaseHelper();

  Future<void> loadSources() async {
    _sources = await _dbHelper.getSources();
    
    // Check for default feeds on first run (empty DB)
    if (_sources.isEmpty) {
      try {
        final csvData = await rootBundle.loadString('assets/default_feeds.csv');
        await importCsv(csvData, replaceDuplicates: false);
        _sources = await _dbHelper.getSources();
      } catch (e) {
        debugPrint('No default feeds found or error loading them: $e');
      }
    }

    _sources.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    notifyListeners();
    await fetchFeeds();
  }

  void setFilters({
    String? category,
    String? language,
    DateTime? startDate,
    DateTime? endDate,
    bool? onlyFavorites,
  }) {
    if (category != null) _filterCategory = category;
    if (language != null) _filterLanguage = language;
    _filterStartDate = startDate;
    _filterEndDate = endDate;
    if (onlyFavorites != null) _filterOnlyFavorites = onlyFavorites;
    _applyFilters();
    notifyListeners();
  }

  void toggleOnlyFavorites() {
    _filterOnlyFavorites = !_filterOnlyFavorites;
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
    _filterCategory = null;
    _filterLanguage = null;
    _filterStartDate = null;
    _filterEndDate = null;
    _filterOnlyFavorites = false;
    _applyFilters();
    notifyListeners();
  }

  void _applyFilters() {
    _filteredItems = _items.where((item) {
      final source = _sources.firstWhereOrNull((s) => s.name == item.sourceName);

      // 0. Solo Mode Priority
      if (_soloSourceId != null) {
        if (source == null || source.id != _soloSourceId) return false;
      }

      // 1. Favorites Filter
      if (_filterOnlyFavorites) {
        if (source == null || !source.isFavorite) return false;
      }

      // 2. Language Filter
      if (_filterLanguage != null && _filterLanguage!.isNotEmpty) {
        if (source == null || source.language != _filterLanguage) return false;
      }

      // 3. Category Filter
      if (_filterCategory != null && _filterCategory!.isNotEmpty) {
        if (source == null || source.category != _filterCategory) return false;
      }

      // 4. Date Range Filter
      if (_filterStartDate != null) {
        if (item.pubDate.isBefore(_filterStartDate!)) return false;
      }
      if (_filterEndDate != null) {
        // End date should include the whole day
        final end = _filterEndDate!.add(const Duration(days: 1));
        if (item.pubDate.isAfter(end)) return false;
      }

      return true;
    }).toList();
  }

  Future<bool> addSource(String name, String url, {String? category}) async {
    String inputUrl = url.trim();
    if (inputUrl.isEmpty) return false;

    List<String> variants = [];
    if (!inputUrl.startsWith('http://') && !inputUrl.startsWith('https://')) {
      variants.add('https://www.$inputUrl');
      variants.add('http://www.$inputUrl');
      variants.add('https://$inputUrl');
      variants.add('http://$inputUrl');
    } else {
      variants.add(inputUrl);
    }

    for (String variant in variants) {
      // Prevent duplicates for each variant
      final cleanUrl = variant.toLowerCase();
      if (_sources.any((s) => s.url.trim().toLowerCase() == cleanUrl)) {
        debugPrint('Source already exists: $variant');
        return true; // Consider success if already exists
      }

      // Attempt to auto-detect name/meta
      String finalName = name;
      String? finalLang;
      String? finalCategory = category;

      try {
        final response = await http.get(Uri.parse(variant), headers: {
          'User-Agent':
              'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36',
        }).timeout(const Duration(seconds: 5));

        if (response.statusCode == 200) {
          final body = utf8.decode(response.bodyBytes, allowMalformed: true);
          bool isValid = false;
          try {
            var rss = RssFeed.parse(body);
            if (name.isEmpty) finalName = rss.title ?? variant;
            finalLang = rss.language;
            if (finalCategory == null && rss.categories.isNotEmpty) {
              finalCategory = rss.categories.first.value;
            }
            isValid = true;
          } catch (_) {
            try {
              var atom = AtomFeed.parse(body);
              if (name.isEmpty) finalName = atom.title ?? variant;
              isValid = true;
            } catch (_) {}
          }

          if (isValid) {
            // Language Normalization (it-it -> it, en-US -> en)
            if (finalLang != null && finalLang.contains('-')) {
              finalLang = finalLang.split('-').first.toLowerCase();
            } else if (finalLang != null) {
              finalLang = finalLang.toLowerCase();
            }

            final source = FeedSource(
              name: finalName.isEmpty ? variant : finalName,
              url: variant,
              language: finalLang,
              category: finalCategory ?? 'MISC',
            );
            await _dbHelper.insertSource(source);
            await loadSources();
            return true;
          }
        }
      } catch (e) {
        debugPrint('Error trying variant $variant: $e');
      }
    }

    return false;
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
    notifyListeners();

    List<FeedItem> allItems = [];
    final activeSources = _sources.where((s) => s.isEnabled).toList();

    for (var source in activeSources) {
      try {
        final response = await http.get(
          Uri.parse(source.url),
          headers: {
            'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36',
          },
        );
        if (response.statusCode == 200) {
          final body = utf8.decode(response.bodyBytes, allowMalformed: true);
          
          try {
            var rssFeed = RssFeed.parse(body);
            for (var item in rssFeed.items) {
              String? imgUrl = _extractImageFromRss(item);
              allItems.add(FeedItem(
                title: item.title ?? 'No title',
                link: item.link ?? '',
                description: item.description ?? '',
                fullContent: item.content?.value ?? item.description,
                imageUrl: imgUrl,
                pubDate: _parsePubDate(item.pubDate) ?? DateTime.now(),
                sourceName: source.name,
              ));
            }
          } catch (rssError) {
            try {
              var atomFeed = AtomFeed.parse(body);
              for (var entry in atomFeed.items) {
                String? imgUrl = _extractImageFromAtom(entry);
                allItems.add(FeedItem(
                  title: entry.title ?? 'No title',
                  link: entry.links.firstOrNull?.href ?? '',
                  description: entry.summary ?? '',
                  fullContent: entry.content ?? entry.summary,
                  imageUrl: imgUrl,
                  pubDate: entry.updated != null ? _parsePubDate(entry.updated) ?? DateTime.now() : DateTime.now(),
                  sourceName: source.name,
                ));
              }
            } catch (atomError) {}
          }
        }
      } catch (e) {
        debugPrint('Network error for ${source.url}: $e');
      }
    }

    allItems.sort((a, b) => b.pubDate.compareTo(a.pubDate));
    _items = allItems;
    _applyFilters();
    _isLoading = false;
    notifyListeners();
  }

  String? _extractImageFromRss(RssItem item) {
    // 1. Enclosure
    if (item.enclosure?.url != null) return item.enclosure!.url;
    
    // 2. Media:content (common in RSS) - check dc extensions or media extensions
    // dart_rss might not parse it into a direct field, so we use description as fallback
    
    // 3. Regex in description
    if (item.description != null) {
      final match = RegExp(r'<img[^>]+src="([^">]+)"').firstMatch(item.description!);
      if (match != null) return match.group(1);
    }

    // 4. Content:encoded
    if (item.content?.value != null) {
       final match = RegExp(r'<img[^>]+src="([^">]+)"').firstMatch(item.content!.value);
       if (match != null) return match.group(1);
    }
    
    return null;
  }

  String? _extractImageFromAtom(AtomItem item) {
    if (item.summary != null) {
      final match = RegExp(r'<img[^>]+src="([^">]+)"').firstMatch(item.summary!);
      if (match != null) return match.group(1);
    }
    if (item.content != null) {
      final match = RegExp(r'<img[^>]+src="([^">]+)"').firstMatch(item.content!);
      if (match != null) return match.group(1);
    }
    return null;
  }

  DateTime? _parsePubDate(String? pubDate) {
    if (pubDate == null) return null;
    try {
      // 1. Try ISO 8601 (standard DateTime.parse)
      return DateTime.parse(pubDate);
    } catch (_) {
      try {
        // 2. Try RFC 822 / RFC 1123 (Common RSS format: "Mon, 16 Feb 2026 11:00:00 +0100")
        // The 'intl' package can help here, but we can also do a quick manual match for most common ones
        // or use a more flexible parser if available.
        // For now, let's use a regex-based approach or intl's DateFormat if we can guess the pattern.
        
        // Simplified RFC 822 parser (handles "16 Feb 2026 11:00:00")
        final months = {
          'Jan': 1, 'Feb': 2, 'Mar': 3, 'Apr': 4, 'May': 5, 'Jun': 6,
          'Jul': 7, 'Aug': 8, 'Sep': 9, 'Oct': 10, 'Nov': 11, 'Dec': 12
        };
        
        // Remove day of week (e.g., "Mon, ")
        String cleanDate = pubDate.contains(',') ? pubDate.split(',')[1].trim() : pubDate.trim();
        
        // Parts: ["16", "Feb", "2026", "11:00:00", "+0100"]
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
          
          // Handle timezone offset if present (e.g., "+0100")
          if (parts.length >= 5) {
            String zone = parts[4];
            if (zone.startsWith('+') || zone.startsWith('-')) {
              int factor = zone.startsWith('+') ? 1 : -1;
              int offsetHours = int.parse(zone.substring(1, 3));
              int offsetMinutes = int.parse(zone.substring(3, 5));
              Duration offset = Duration(hours: offsetHours, minutes: offsetMinutes) * factor;
              return dt.subtract(offset).toLocal(); // Convert to local time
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

  // --- CSV Export & Import ---

  String generateCsv() {
    final buffer = StringBuffer();
    // Header
    buffer.writeln('nome;lingua;categoria;url');
    for (var source in _sources) {
      final name = source.name.replaceAll(';', ',');
      final lang = (source.language ?? '').replaceAll(';', ',');
      final cat = (source.category ?? 'MISC').replaceAll(';', ',');
      final url = source.url.replaceAll(';', ',');
      buffer.writeln('$name;$lang;$cat;$url');
    }
    return buffer.toString();
  }

  Future<void> importCsv(String csvContent, {required bool replaceDuplicates}) async {
    final lines = csvContent.split('\n');
    if (lines.isEmpty) return;

    // Skip header if present
    int startLine = 0;
    if (lines[0].toLowerCase().contains('url')) {
      startLine = 1;
    }

    for (int i = startLine; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.isEmpty) continue;

      final parts = line.split(';');
      if (parts.length < 4) continue;

      final name = parts[0].trim();
      final lang = parts[1].trim();
      final cat = parts[2].trim();
      final url = parts[3].trim();

      if (url.isEmpty) continue;

      final cleanUrl = url.toLowerCase();
      final existing = _sources.firstWhereOrNull((s) => s.url.toLowerCase() == cleanUrl);

      if (existing != null) {
        if (replaceDuplicates) {
          final updated = existing.copyWith(
            name: name.isEmpty ? existing.name : name,
            language: lang.isEmpty ? null : lang,
            category: cat.isEmpty ? 'MISC' : cat,
          );
          await updateSource(updated);
        } else {
          // Ignore
          continue;
        }
      } else {
        // Add new
        await addSource(name, url, category: cat.isEmpty ? 'MISC' : cat);
        // addSource handles lang normalization, but we can update it if we have it in CSV
        if (lang.isNotEmpty) {
          final last = (await _dbHelper.getSources()).lastWhere((s) => s.url == url);
          await updateSource(last.copyWith(language: lang));
        }
      }
    }
    await loadSources();
  }
}
