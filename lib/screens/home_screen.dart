import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:collection/collection.dart';
import '../providers/feed_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/source_drawer.dart';
import '../widgets/news_card.dart';
import '../widgets/filter_dialog.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ScrollController _scrollController = ScrollController();
  PageController? _pageController;
  int _pageViewId = 0; // Used to force PageView rebuild
  
  // Track previous filter states to detect changes
  List<String>? _lastCategories;
  bool _lastOnlyFavorites = false;
  int? _lastSoloSourceId;
  bool _isInitialized = false;
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();
  int _currentPage = 0; // -1 = no filter (no icon), 0-6 = groups, 7 = favorites
  bool _isInitializing = false; // Flag to prevent listener from firing during initialization
  bool _isNavigating = false; // Flag to prevent listener from firing during programmatic navigation

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    
    // Listen to page changes from swipes ONLY
    _pageController!.addListener(() {
      if (_pageController!.hasClients && !_isInitializing && !_isNavigating) {
        final controllerPage = _pageController!.page?.round() ?? 1;
        final actualPage = controllerPage - 1; // Adjust for no-filter page
        if (actualPage != _currentPage && actualPage >= -1 && actualPage <= 7) {
          setState(() {
            _currentPage = actualPage;
          });
          // Apply filter only on swipe (not on programmatic navigation)
          final provider = context.read<FeedProvider>();
          _applyFilterForPage(actualPage, provider);
        }
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _pageController?.dispose();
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

  // Apply filter for specific page with caching
  void _applyFilterForPage(int page, FeedProvider provider) {
    if (page == -1) {
      // No filter (deselected state)
      provider.clearCategoryFilter();
      if (provider.filterOnlyFavorites) {
        provider.toggleOnlyFavorites();
      }
    } else if (page == 7) {
      // Favorites - use cache if available
      if (!provider.isPageCached(7)) {
        provider.cachePage(7, null, true);
      }
      provider.toggleOnlyFavorites();
    } else {
      // Groups (0-6)
      final settings = context.read<SettingsProvider>();
      if (page >= 0 && page < settings.feedGroups.length) {
        // Use cache if available
        if (!provider.isPageCached(page)) {
          provider.cachePage(page, settings.feedGroups[page].categories, false);
        }
        provider.setFilters(categories: settings.feedGroups[page].categories);
      }
    }
    
    // Pre-load adjacent pages
    final settings = context.read<SettingsProvider>();
    final allCategories = settings.feedGroups.map((g) => g.categories).toList();
    provider.preloadAdjacentPages(page, allCategories, settings.feedGroups.isNotEmpty);
  }

  // Navigate to specific page from filter icon tap (instant jump)
  void _navigateToPage(int page, FeedProvider provider) {
    // If clicking the same page, deselect (go to no-filter page)
    if (page == _currentPage) {
      _navigateToPage(-1, provider);
      return;
    }
    
    setState(() {
      _currentPage = page;
    });
    _isNavigating = true;
    
    // Apply filter IMMEDIATELY for instant transition
    _applyFilterForPage(page, provider);
    
    // Use jumpToPage for instant navigation (no animation)
    _pageController!.jumpToPage(page + 1);
    
    // Reset flag after a brief delay
    Future.delayed(const Duration(milliseconds: 100), () {
      _isNavigating = false;
    });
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
      
      // Determine initial page
      int initialPage = 0;
      if (settings.defaultHomeGroupId != null) {
        final defaultGroup = settings.feedGroups.firstWhereOrNull((g) => g.id == settings.defaultHomeGroupId);
        if (defaultGroup != null && defaultGroup.categories.isNotEmpty) {
          initialPage = settings.feedGroups.indexOf(defaultGroup);
        }
      }
      
      _currentPage = initialPage;
      
      // Apply filter and jump (not animate) to initial page immediately
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _isInitializing = true;
        _applyFilterForPage(initialPage, feedProvider);
        
        // Fetch feeds if not already loaded
        if (feedProvider.items.isEmpty) {
          feedProvider.fetchFeeds();
        }
        
        // Dispose old controller and create new one with correct initial page
        _pageController?.removeListener(() {}); // Remove old listener
        _pageController?.dispose();
        _pageController = PageController(initialPage: initialPage + 1);
        
        // Add listener to new controller
        _pageController!.addListener(() {
          if (_pageController!.hasClients && !_isInitializing && !_isNavigating) {
            final controllerPage = _pageController!.page?.round() ?? 1;
            final actualPage = controllerPage - 1; // Adjust for no-filter page
            if (actualPage != _currentPage && actualPage >= -1 && actualPage <= 7) {
              setState(() {
                _currentPage = actualPage;
              });
              // Apply filter only on swipe (not on programmatic navigation)
              final provider = context.read<FeedProvider>();
              _applyFilterForPage(actualPage, provider);
            }
          }
        });
        
        // Force PageView to rebuild
        setState(() {
          _pageViewId++;
        });
        
        _isInitializing = false;
      });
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
                    // 7 Filter Groups (0-6)
                    ...settings.feedGroups.asMap().entries.map((entry) {
                      final index = entry.key;
                      final group = entry.value;
                      final isSelected = _currentPage == index;
                      return Expanded(
                        child: _buildFilterIcon(
                          context,
                          group.id,
                          group.icon,
                          group.name,
                          isSelected,
                          () => _navigateToPage(index, feedProvider),
                        ),
                      );
                    }),
                    // Favorite Star (8th element - page 7)
                    Expanded(
                      child: _buildFilterIcon(
                        context,
                        'fav',
                        Icons.star,
                        'Preferiti',
                        _currentPage == 7,
                        () => _navigateToPage(7, feedProvider),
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

          // Build list of pages (-1=no filter, 0-6=groups, 7=favorites)
          final totalPages = settings.feedGroups.length + 2; // +1 for no filter, +1 for favorites
          
          return PageView.builder(
            key: ValueKey(_pageViewId),
            controller: _pageController,
            itemCount: totalPages,
            scrollDirection: Axis.horizontal,
            physics: const AlwaysScrollableScrollPhysics(),
            onPageChanged: (controllerPage) {
              // Only update current page if not navigating programmatically
              if (!_isNavigating) {
                final actualPage = controllerPage - 1; // Adjust for no-filter page
                setState(() {
                  _currentPage = actualPage;
                });
                // Pre-load adjacent pages when page changes
                final allCategories = settings.feedGroups.map((g) => g.categories).toList();
                provider.preloadAdjacentPages(actualPage, allCategories, settings.feedGroups.isNotEmpty);
              }
            },
            itemBuilder: (context, page) {
              final actualPage = page - 1; // Adjust for no-filter page
              
              if (provider.isLoading && provider.items.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }

              if (provider.items.isEmpty) {
                // Still show refresh indicator to allow swipe
                return SizedBox(
                  height: MediaQuery.of(context).size.height,
                  child: RefreshIndicator(
                    onRefresh: provider.fetchFeeds,
                    child: ListView(
                      controller: _scrollController,
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        Center(
                          child: Padding(
                            padding: EdgeInsets.all(50.0),
                            child: Text('Nessun feed. Aggiungi una fonte!', style: TextStyle(color: Colors.white)),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              // Get items for this specific page (from cache or apply filters)
              final allCategories = settings.feedGroups.map((g) => g.categories).toList();
              final pageItems = provider.getItemsForPage(actualPage, allCategories, settings.feedGroups.isNotEmpty);

              // If page has no items, still show scrollable area to allow swipe
              if (pageItems.isEmpty) {
                return SizedBox(
                  height: MediaQuery.of(context).size.height,
                  child: RefreshIndicator(
                    onRefresh: provider.fetchFeeds,
                    child: ListView(
                      controller: _scrollController,
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        Center(
                          child: Padding(
                            padding: EdgeInsets.all(50.0),
                            child: Text('Nessuna notizia in questa sezione', style: TextStyle(color: Colors.grey)),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: provider.fetchFeeds,
                child: ListView.builder(
                  controller: _scrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: pageItems.length,
                  itemBuilder: (context, index) {
                    return NewsCard(item: pageItems[index]);
                  },
                ),
              );
            },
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
              size: 24,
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