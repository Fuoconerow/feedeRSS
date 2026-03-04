import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:collection/collection.dart';
import '../providers/feed_provider.dart';
import '../providers/settings_provider.dart';
import '../helpers/category_constants.dart';
import '../widgets/source_drawer.dart';
import '../widgets/news_card.dart';
import '../widgets/add_source_dialog.dart';
import '../widgets/filter_dialog.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ScrollController _scrollController = ScrollController();
  
  // Track previous filter states to detect changes
  List<String>? _lastCategories;
  bool _lastOnlyFavorites = false;
  int? _lastSoloSourceId;
  bool _isInitialized = false;
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _scrollToTop() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final feedProvider = context.watch<FeedProvider>();

    // Detect filter changes
    bool filtersChanged = false;
    
    // Check categories
    if (!const IterableEquality().equals(_lastCategories, feedProvider.filterCategories)) {
      filtersChanged = true;
      _lastCategories = feedProvider.filterCategories != null ? List.from(feedProvider.filterCategories!) : null;
    }
    
    // Check favorites
    if (_lastOnlyFavorites != feedProvider.filterOnlyFavorites) {
      filtersChanged = true;
      _lastOnlyFavorites = feedProvider.filterOnlyFavorites;
    }

    // Check solo source
    if (_lastSoloSourceId != feedProvider.soloSourceId) {
      filtersChanged = true;
      _lastSoloSourceId = feedProvider.soloSourceId;
    }

    // If filters changed, scroll to top after current frame
    if (filtersChanged) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToTop());
    }

    // Apply default home on first load
    if (!_isInitialized && settings.isLoaded) {
      _isInitialized = true;
      if (settings.defaultHomeGroupId != null) {
        final defaultGroup = settings.feedGroups.firstWhereOrNull((g) => g.id == settings.defaultHomeGroupId);
        if (defaultGroup != null && defaultGroup.categories.isNotEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
             feedProvider.setFilters(categories: defaultGroup.categories);
          });
        }
      }
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: _isSearching 
          ? TextField(
              controller: _searchController,
              autofocus: true,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                hintText: 'Cerca notizie...',
                hintStyle: TextStyle(color: Colors.white54),
                border: InputBorder.none,
              ),
              onChanged: (val) {
                feedProvider.setSearchQuery(val);
              },
            )
          : Text(
              feedProvider.soloSourceId != null
                  ? (feedProvider.sources.firstWhereOrNull((s) => s.id == feedProvider.soloSourceId)?.name ?? 'feedeRSS')
                  : 'feedeRSS',
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
        backgroundColor: Colors.black,
        actions: [
          if (_isSearching)
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () {
                setState(() {
                  _isSearching = false;
                  _searchController.clear();
                  feedProvider.setSearchQuery(null);
                });
              },
            )
          else
            IconButton(
              icon: const Icon(Icons.search),
              tooltip: 'Cerca',
              onPressed: () {
                setState(() {
                  _isSearching = true;
                });
              },
            ),
          IconButton(
            icon: const Icon(Icons.filter_list),
            tooltip: 'Filtra',
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => const FilterDialog(),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Aggiorna',
            onPressed: () => context.read<FeedProvider>().fetchFeeds(),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Impostazioni',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(_isSearching ? 90 : 50),
          child: Column(
            children: [
              if (_isSearching)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                  child: Row(
                    children: [
                      const Text('In:', style: TextStyle(color: Colors.grey, fontSize: 12)),
                      const SizedBox(width: 8),
                      _buildSearchOption(feedProvider, 'title', 'Titolo'),
                      _buildSearchOption(feedProvider, 'subtitle', 'Sottotitolo'),
                      _buildSearchOption(feedProvider, 'body', 'Corpo'),
                    ],
                  ),
                ),
              Container(
                height: 50,
                padding: const EdgeInsets.symmetric(vertical: 4),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: Colors.grey[800]!, width: 0.5)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                ...settings.feedGroups.map((group) {
                  final isSelected = const IterableEquality().equals(feedProvider.filterCategories, group.categories);
                  return Expanded(
                    child: _buildFilterIcon(
                      context,
                      group.id,
                      group.icon,
                      group.name,
                      isSelected,
                      () {
                         if (isSelected) {
                           feedProvider.clearCategoryFilter();
                         } else {
                           feedProvider.setFilters(categories: group.categories);
                         }
                      },
                    ),
                  );
                }),
                // Favorite Star (Fixed as 8th element)
                Expanded(
                  child: _buildFilterIcon(
                    context,
                    'fav',
                    Icons.star,
                    'Preferiti',
                    feedProvider.filterOnlyFavorites,
                    () => feedProvider.toggleOnlyFavorites(),
                    color: Colors.yellow,
                  ),
                ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    drawer: const SourceDrawer(),
    body: Consumer<FeedProvider>(
        builder: (context, provider, child) {
          if (provider.sources.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                   Text('Nessuna fonte configurata.', style: TextStyle(color: Colors.white70)),
                   SizedBox(height: 16),
                   Text('Apri il menu laterale per iniziare.', style: TextStyle(color: Colors.grey, fontSize: 12)),
                ],
              ),
            );
          }

          if (provider.isLoading && provider.items.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.items.isEmpty) {
            return const Center(
              child: Text('Nessun feed. Aggiungi una fonte!', style: TextStyle(color: Colors.white)),
            );
          }
// ...

          return RefreshIndicator(
            onRefresh: provider.fetchFeeds,
            child: ListView.builder(
              controller: _scrollController,
              itemCount: provider.items.length,
              itemBuilder: (context, index) {
                return NewsCard(item: provider.items[index]);
              },
            ),
          );
        },
      ),
    );
  }


  Widget _buildSearchOption(FeedProvider provider, String field, String label) {
    final isSelected = provider.searchFields.contains(field);
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: FilterChip(
        label: Text(label, style: TextStyle(fontSize: 10, color: isSelected ? Colors.white : Colors.grey)),
        selected: isSelected,
        onSelected: (selected) {
          final fields = Set<String>.from(provider.searchFields);
          if (selected) {
            fields.add(field);
          } else {
            if (fields.length > 1) { // Keep at least one
               fields.remove(field);
            }
          }
          provider.setSearchFields(fields);
        },
        backgroundColor: Colors.grey[900],
        selectedColor: Colors.blue.withOpacity(0.5),
        padding: EdgeInsets.zero,
        visualDensity: VisualDensity.compact,
        checkmarkColor: Colors.white,
      ),
    );
  }

  Widget _buildFilterIcon(
    BuildContext context,
    String id,
    IconData icon,
    String tooltip,
    bool isSelected,
    VoidCallback onTap, {
    Color? color,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isSelected ? (color ?? Colors.blue) : Colors.grey[600],
              size: 24, // Slightly reduced size to fit better if needed
            ),
            const SizedBox(height: 2),
            Container(
              width: 4,
              height: 4,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? (color ?? Colors.blue) : Colors.transparent,
              ),
            )
          ],
        ),
      ),
    );
  }
}
