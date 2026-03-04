import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:html/parser.dart' as html_parser;
import '../models/feed_item.dart';
import '../models/feed_source.dart';
import '../providers/feed_provider.dart';
import '../providers/settings_provider.dart';
import '../screens/article_screen.dart';
import 'add_source_dialog.dart';

class NewsCard extends StatelessWidget {
  final FeedItem item;
  const NewsCard({super.key, required this.item});

  String _unescapeHtml(String html) {
    if (html.isEmpty) return html;
    return html
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#039;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('&amp;', '&');
  }

  @override
  Widget build(BuildContext context) {
    final decodedTitle = _unescapeHtml(item.title);
    final decodedDescription = _unescapeHtml(item.description);
    final previewText = _stripHtml(decodedDescription);

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => ArticleScreen(item: item)),
      ),
      onLongPress: () => _showSourceActionMenu(context),
      child: Card(
        color: Colors.grey[900],
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1st Row: Source (Left) / Date (Right)
              Row(
                children: [
                  Expanded(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (item.sourceIconUrl != null) ...[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: Image.network(
                              item.sourceIconUrl!,
                              width: 16,
                              height: 16,
                              errorBuilder: (context, error, stackTrace) => 
                                  const Icon(Icons.rss_feed, size: 16, color: Colors.grey),
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Flexible(
                          child: Text(
                            item.sourceName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.grey[400],
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    DateFormat('dd/MM HH:mm').format(item.pubDate),
                    style: TextStyle(color: Colors.grey[500], fontSize: 11),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              
              // 2nd Row: Title (max 2 lines)
              Text(
                decodedTitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 5),
              
              // 3rd Row: Image (height dynamic)
              if (item.imageUrl != null && item.imageUrl!.isNotEmpty)
                Consumer<SettingsProvider>(
                  builder: (context, settings, child) {
                    double height;
                    switch (settings.imageHeight) {
                      case 'none':
                        return const SizedBox.shrink();
                      case 'small':
                        height = 80;
                        break;
                      case 'full':
                        height = 240;
                        break;
                      case 'medium':
                      default:
                        height = 160;
                    }

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: Container(
                          width: double.infinity,
                          height: height,
                          color: Colors.black12,
                          child: Image.network(
                            item.imageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              debugPrint('Error loading image ${item.imageUrl}: $error');
                              return Container(
                                color: Colors.grey[800],
                                child: const Center(
                                  child: Icon(
                                    Icons.broken_image_outlined,
                                    color: Colors.grey,
                                    size: 40,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    );
                  },
                ),
              
              // 4th Row: Preview (max 2 lines)
              if (previewText.isNotEmpty) ...[
                Text(
                  previewText,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[300],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showSourceActionMenu(BuildContext context) {
    final provider = context.read<FeedProvider>();
    final source = provider.sources.firstWhere((s) => s.name == item.sourceName);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              source.name,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          const Divider(color: Colors.grey, height: 1),
          ListTile(
            leading: Icon(
              provider.isBookmarked(item.link) ? Icons.bookmark : Icons.bookmark_border,
              color: provider.isBookmarked(item.link) ? Colors.blue : Colors.white,
            ),
            title: Text(
              provider.isBookmarked(item.link) ? 'Rimuovi Notizia dai Segnalibri' : 'Salva Notizia nei Segnalibri',
              style: const TextStyle(color: Colors.white),
            ),
            onTap: () {
              provider.toggleBookmark(item);
              Navigator.pop(context);
            },
          ),
          const Divider(color: Colors.grey, height: 1),
          ListTile(
            leading: Icon(
              source.isFavorite ? Icons.star : Icons.star_border,
              color: Colors.yellow,
            ),
            title: Text(source.isFavorite ? 'Rimuovi Fonte RSS dai Preferiti' : 'Aggiungi Fonte RSS ai Preferiti',
                style: const TextStyle(color: Colors.white)),
            onTap: () {
              provider.toggleFavorite(source);
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.edit, color: Colors.blue),
            title: const Text('Modifica Fonte RSS', style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context);
              showDialog(
                context: context,
                builder: (context) => AddSourceDialog(source: source),
              );
            },
          ),
          ListTile(
            leading: Icon(
              source.isEnabled ? Icons.visibility_off : Icons.visibility,
              color: Colors.grey,
            ),
            title: Text(source.isEnabled ? 'Disattiva Fonte RSS' : 'Attiva Fonte RSS',
                style: const TextStyle(color: Colors.white)),
            onTap: () {
              provider.toggleSource(source);
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete, color: Colors.red),
            title: const Text('Elimina Fonte RSS', style: TextStyle(color: Colors.red)),
            onTap: () {
              Navigator.pop(context);
              _showDeleteConfirmDialog(context, source);
            },
          ),
          const SizedBox(height: 16),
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
        content: Text('Vuoi eliminare definitivamente "${source.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annulla'),
          ),
          ElevatedButton(
            onPressed: () {
              context.read<FeedProvider>().deleteSource(source.id!);
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Elimina'),
          ),
        ],
      ),
    );
  }

  String _stripHtml(String htmlString) {
    return htmlString.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), ' ').trim();
  }
}
