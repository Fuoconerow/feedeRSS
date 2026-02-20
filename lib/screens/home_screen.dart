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

  @override
  void dispose() {
    _scrollController.dispose();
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

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('feedeRSS'),
        backgroundColor: Colors.black,
        actions: [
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
          preferredSize: const Size.fromHeight(50),
          child: Container(
            height: 50,
            padding: const EdgeInsets.symmetric(vertical: 4),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: Colors.grey[800]!, width: 0.5)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ...settings.feedGroups.map((group) {
                  final isSelected = feedProvider.filterCategories == group.categories;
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
        ),
      ),
      drawer: const SourceDrawer(),
      body: Consumer<FeedProvider>(
        builder: (context, provider, child) {
          if (provider.sources.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                   const Text('Nessuna fonte configurata.', style: TextStyle(color: Colors.white70)),
                   const SizedBox(height: 16),
                   ElevatedButton.icon(
                     onPressed: () => _showLoadDefaultDialog(context, provider),
                     icon: const Icon(Icons.download),
                     label: const Text('Carica Fonti Predefinite'),
                     style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black),
                   ),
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

  void _showLoadDefaultDialog(BuildContext context, FeedProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: const Text('Carica Fonti Predefinite'),
        content: const Text('Vuoi caricare un elenco suggerito di fonti RSS?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annulla'),
          ),
          ElevatedButton(
            onPressed: () {
              // Placeholder URL - change to actual URL when available
              provider.loadDefaultFeeds('https://pastebin.com/raw/S6fRZxXq'); // Esempio temporaneo
              Navigator.pop(context);
            },
            child: const Text('Carica'),
          ),
        ],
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
