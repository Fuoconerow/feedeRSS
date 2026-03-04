import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/feed_provider.dart';
import '../models/feed_search_result.dart';
import 'add_source_dialog.dart';

class FeedDiscoveryDialog extends StatefulWidget {
  const FeedDiscoveryDialog({super.key});

  @override
  State<FeedDiscoveryDialog> createState() => _FeedDiscoveryDialogState();
}

class _FeedDiscoveryDialogState extends State<FeedDiscoveryDialog> {
  final _searchController = TextEditingController();
  List<FeedSearchResult> _results = [];
  bool _isLoading = false;

  void _performSearch() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _isLoading = true;
      _results = [];
    });

    final provider = context.read<FeedProvider>();
    final results = await provider.searchOnlineFeeds(query);

    if (mounted) {
      setState(() {
        _results = results;
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.grey[900],
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      title: const Text('Cerca Nuove Fonti'),
      content: SizedBox(
        width: MediaQuery.of(context).size.width,
        height: MediaQuery.of(context).size.height * 0.7,
        child: Column(
          children: [
            TextField(
              controller: _searchController,
              autofocus: true,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Es. Ansa, Tecnologia, Sport...',
                hintStyle: const TextStyle(color: Colors.grey),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search, color: Colors.blue),
                  onPressed: _performSearch,
                ),
                border: const UnderlineInputBorder(
                  borderSide: BorderSide(color: Colors.blue),
                ),
              ),
              onSubmitted: (_) => _performSearch(),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: Colors.white))
                  : _results.isEmpty
                      ? const Center(
                          child: Text(
                            'Cerca qualcosa per scoprire nuovi feed!',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey),
                          ),
                        )
                      : ListView.builder(
                          itemCount: _results.length,
                          itemBuilder: (context, index) {
                            final result = _results[index];
                            return ListTile(
                              leading: result.iconUrl != null
                                  ? ClipRRect(
                                      borderRadius: BorderRadius.circular(4),
                                      child: Image.network(
                                        result.iconUrl!,
                                        width: 32,
                                        height: 32,
                                        errorBuilder: (_, __, ___) => const Icon(Icons.rss_feed, color: Colors.blue),
                                      ),
                                    )
                                  : const Icon(Icons.rss_feed, color: Colors.blue),
                              title: Text(
                                result.title,
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                result.description ?? result.url,
                                style: const TextStyle(color: Colors.grey, fontSize: 12),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              onTap: () {
                                Navigator.pop(context);
                                showDialog(
                                  context: context,
                                  builder: (context) => AddSourceDialog(
                                    initialUrl: result.url,
                                    initialName: result.title,
                                  ),
                                );
                              },
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Chiudi', style: TextStyle(color: Colors.grey)),
        ),
      ],
    );
  }
}
