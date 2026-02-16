import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/feed_provider.dart';
import '../models/feed_source.dart';
import 'add_source_dialog.dart';

class SourceDrawer extends StatelessWidget {
  const SourceDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      width: MediaQuery.of(context).size.width,
      backgroundColor: Colors.black,
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          title: const Text('Fonti RSS'),
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: () => showDialog(
                context: context,
                builder: (context) => const AddSourceDialog(),
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            const Divider(color: Colors.grey, height: 1),
            Expanded(
              child: Consumer<FeedProvider>(
                builder: (context, provider, child) {
                  return ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: provider.sources.length,
                    separatorBuilder: (context, index) => const Divider(color: Colors.grey, height: 1),
                    itemBuilder: (context, index) {
                      final source = provider.sources[index];
                      return InkWell(
                        onTap: () {
                          showDialog(
                            context: context,
                            builder: (context) => AddSourceDialog(source: source),
                          );
                        },
                        onLongPress: () => _showSourceOptions(context, source),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
                          child: Row(
                            children: [
                              // Radio Button for Solo Mode
                              Radio<int?>(
                                value: source.id,
                                groupValue: provider.soloSourceId,
                                toggleable: true,
                                activeColor: Colors.blue,
                                onChanged: (val) => provider.toggleSoloSource(source.id),
                              ),
                              Checkbox(
                                value: source.isEnabled,
                                onChanged: (val) => provider.toggleSource(source),
                                activeColor: Colors.white,
                                checkColor: Colors.black,
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Row 1: Name, Category, Language
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            source.name,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        if (source.category != null)
                                          _buildTag(source.category!, Colors.grey[800]!),
                                        if (source.language != null)
                                          _buildTag(source.language!.toUpperCase(), Colors.transparent, isBorder: true),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    // Row 2: URL
                                    Text(
                                      source.url,
                                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: Icon(
                                  source.isFavorite ? Icons.star : Icons.star_border,
                                  color: source.isFavorite ? Colors.yellow : Colors.grey,
                                ),
                                onPressed: () => provider.toggleFavorite(source),
                              ),
                            ],
                          ),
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
    );
  }

  Widget _buildTag(String label, Color bgColor, {bool isBorder = false}) {
    return Container(
      margin: const EdgeInsets.only(left: 6),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(4),
        border: isBorder ? Border.all(color: Colors.grey, width: 0.5) : null,
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 10, color: Colors.white70),
      ),
    );
  }

  void _showSourceOptions(BuildContext context, FeedSource source) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      builder: (bottomSheetContext) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.delete, color: Colors.red),
            title: const Text('Elimina', style: TextStyle(color: Colors.red)),
            onTap: () {
              Navigator.pop(bottomSheetContext); // Close bottom sheet
              _showDeleteConfirmDialog(context, source);
            },
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  void _showDeleteConfirmDialog(BuildContext context, FeedSource source) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: const Text('Conferma Eliminazione'),
        content: Text(
          'Sei sicuro di voler eliminare la fonte "${source.name}"?',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annulla', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              context.read<FeedProvider>().deleteSource(source.id!);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Fonte "${source.name}" eliminata')),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Elimina'),
          ),
        ],
      ),
    );
  }
}
