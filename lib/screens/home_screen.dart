import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/feed_provider.dart';
import '../widgets/source_drawer.dart';
import '../widgets/news_card.dart';
import '../widgets/add_source_dialog.dart';
import '../widgets/filter_dialog.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('FeedRSS'),
        backgroundColor: Colors.black,
        actions: [
          Consumer<FeedProvider>(
            builder: (context, provider, child) {
              return IconButton(
                icon: Icon(
                  provider.filterOnlyFavorites ? Icons.star : Icons.star_border,
                  color: provider.filterOnlyFavorites ? Colors.yellow : Colors.white,
                ),
                tooltip: 'Soli Preferiti',
                onPressed: () => provider.toggleOnlyFavorites(),
              );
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
      ),
      drawer: const SourceDrawer(),
      body: Consumer<FeedProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading && provider.items.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.items.isEmpty) {
            return const Center(
              child: Text('Nessun feed. Aggiungi una fonte!'),
            );
          }

          return RefreshIndicator(
            onRefresh: provider.fetchFeeds,
            child: ListView.builder(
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
}
