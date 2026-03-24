import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import '../providers/settings_provider.dart';
import '../providers/feed_provider.dart';
import '../widgets/group_editor_dialog.dart';
import 'bookmarks_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = Provider.of<SettingsProvider>(context);
    final feedProvider = Provider.of<FeedProvider>(context);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Impostazioni'),
        backgroundColor: Colors.black,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 1. Language Dropdown
          const Text(
            'Lingua Applicazione',
            style: TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.grey[900],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey[800]!),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: settings.defaultLanguage,
                isExpanded: true,
                dropdownColor: Colors.grey[900],
                style: const TextStyle(color: Colors.white),
                icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white),
                items: SettingsProvider.supportedLanguages.entries.map((e) {
                  return DropdownMenuItem(
                    value: e.key,
                    child: Text(e.value),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) settings.setDefaultLanguage(val);
                },
              ),
            ),
          ),
          
          const SizedBox(height: 24),

          // 2. Actions Row
          const Text(
            'Gestione Fonti RSS',
            style: TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildActionButton(
                  context,
                  Icons.download,
                  'Esporta',
                  () => _exportFeeds(context, feedProvider),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildActionButton(
                  context,
                  Icons.upload,
                  'Importa',
                  () => _importFeeds(context, feedProvider),
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // 3. Custom Categories
          const Text(
            'Categorie Personalizzate',
            style: TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey[900],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (settings.customCategories.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Nessuna categoria personalizzata.',
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: settings.customCategories.entries.map((cat) {
                      final usageCount = feedProvider.getCategoryUsageCount(cat.key);
                      return Chip(
                        label: Text('${cat.value} ($usageCount)', style: const TextStyle(fontSize: 12, color: Colors.white)),
                        backgroundColor: Colors.blue.withOpacity(0.3),
                        onDeleted: () => _confirmDeleteCategory(context, settings, cat.key, cat.value, usageCount),
                        deleteIconColor: Colors.redAccent,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                      );
                    }).toList(),
                  ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _showAddCategoryDialog(context, settings),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Aggiungi Categoria'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // 4. Saved Articles
          const Text(
            'Notizie Salvate',
            style: TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.grey[900],
              borderRadius: BorderRadius.circular(8),
            ),
            child: ListTile(
              leading: const Icon(Icons.bookmarks, color: Colors.blue),
              title: const Text('Leggi Segnalibri', style: TextStyle(color: Colors.white)),
              subtitle: Text(
                '${feedProvider.bookmarks.length} notizie salvate',
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
              trailing: const Icon(Icons.chevron_right, color: Colors.grey),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const BookmarksScreen()),
                );
              },
            ),
          ),

          const SizedBox(height: 24),
          
          // 4.1 Image Height Setting
          const Text(
            'Altezza immagini in home',
            style: TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.grey[900],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey[800]!),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: settings.imageHeight,
                isExpanded: true,
                dropdownColor: Colors.grey[900],
                style: const TextStyle(color: Colors.white),
                icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white),
                items: [
                  {'value': 'none', 'label': 'Nessuna immagine'},
                  {'value': 'small', 'label': 'Stretta'},
                  {'value': 'medium', 'label': 'Media'},
                  {'value': 'full', 'label': 'Intera'},
                ].map((item) {
                  return DropdownMenuItem(
                    value: item['value'],
                    child: Text(item['label']!),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) settings.setImageHeight(val);
                },
              ),
            ),
          ),

          const SizedBox(height: 24),
          
          // 4.5 Default Home Setting
          const Text(
            'Home di Default',
            style: TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.bold),
          ),
          const Text(
            'Scegli quale raggruppamento deve essere selezionato all\'apertura.',
            style: TextStyle(color: Colors.grey, fontSize: 11),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.grey[900],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey[800]!),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String?>(
                value: settings.defaultHomeGroupId,
                isExpanded: true,
                dropdownColor: Colors.grey[900],
                style: const TextStyle(color: Colors.white),
                icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white),
                hint: const Text('Nessuno (Tutte)', style: TextStyle(color: Colors.grey)),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Nessuno (Mostra tutte)'),
                  ),
                  ...settings.feedGroups.map((group) {
                    return DropdownMenuItem<String?>(
                      value: group.id,
                      child: Row(
                        children: [
                          Icon(group.icon, size: 18, color: Colors.blue),
                          const SizedBox(width: 8),
                          Text(group.name),
                        ],
                      ),
                    );
                  }),
                ],
                onChanged: (val) {
                  settings.setDefaultHomeGroupId(val);
                },
              ),
            ),
          ),

          const SizedBox(height: 24),

          // 5. Groups Configuration
          const Text(
            'Raggruppamenti Home',
            style: TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.bold),
          ),
          const Text(
            'Configura i 7 gruppi rapidi visualizzati nella Home.',
            style: TextStyle(color: Colors.grey, fontSize: 11),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
               color: Colors.grey[900],
               borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: settings.feedGroups.map((group) {
                 return Column(
                   children: [
                     ListTile(
                       leading: Icon(group.icon, color: Colors.blue),
                       title: Text(group.name, style: const TextStyle(color: Colors.white)),
                       subtitle: Text(
                         '${group.categories.length} categorie incluse',
                         style: const TextStyle(color: Colors.grey, fontSize: 12),
                       ),
                       trailing: const Icon(Icons.edit, color: Colors.grey, size: 20),
                       onTap: () {
                         showDialog(
                           context: context,
                           builder: (ctx) => GroupEditorDialog(
                             group: group,
                             onSave: (updatedGroup) {
                               settings.updateFeedGroup(updatedGroup);
                             },
                           ),
                         );
                       },
                     ),
                     if (group != settings.feedGroups.last)
                       Divider(height: 1, color: Colors.grey[800]!),
                   ],
                 );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  void _showAddCategoryDialog(BuildContext context, SettingsProvider settings) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: const Text('Nuova Categoria'),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Nome categoria (es. Architettura)',
            hintStyle: TextStyle(color: Colors.grey),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annulla'),
          ),
          ElevatedButton(
            onPressed: () {
              final name = controller.text.trim();
              if (name.isNotEmpty) {
                settings.addCustomCategory(name);
                Navigator.pop(ctx);
              }
            },
            child: const Text('Aggiungi'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteCategory(BuildContext context, SettingsProvider settings, String id, String name, int usageCount) {
    if (usageCount > 0) {
      final feedProvider = Provider.of<FeedProvider>(context, listen: false);
      final sourcesUsingCat = feedProvider.getSourcesByCategory(id);
      
      // Get names of up to 3 sources
      final displayNames = sourcesUsingCat.take(3).map((s) => '• ${s.name}').toList();
      String sourcesListText = displayNames.join('\n');
      if (sourcesUsingCat.length > 3) {
        sourcesListText += '\n...';
      }

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: Colors.grey[900],
          title: const Row(
            children: [
              Icon(Icons.warning_amber, color: Colors.orange),
              SizedBox(width: 8),
              Text('Eliminazione Protetta'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('La categoria "$name" è utilizzata da $usageCount fonti RSS:'),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.only(left: 8.0),
                child: Text(
                  sourcesListText,
                  style: const TextStyle(height: 1.5),
                ),
              ),
              const SizedBox(height: 16),
              const Text('Per eliminarla, devi prima rimuoverla da queste fonti.'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Ho capito'),
            ),
          ],
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: const Text('Elimina Categoria'),
        content: Text('Sicuro di voler eliminare "$name"? Verrà rimossa anche dai raggruppamenti Home.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annulla'),
          ),
          ElevatedButton(
            onPressed: () {
              settings.removeCustomCategory(id);
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
            child: const Text('Elimina'),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(BuildContext context, IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: Colors.grey[900],
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey[800]!),
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 24),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Future<void> _exportFeeds(BuildContext context, FeedProvider provider) async {
      // Show dialog to ask what to export
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: Colors.grey[900],
          title: const Text('Esporta'),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Cosa vuoi esportare?'),
              SizedBox(height: 8),
              Text('• Solo fonti feed: file CSV con URL delle fonti', style: TextStyle(fontSize: 11, color: Colors.grey)),
              Text('• Tutto: file JSON completo con fonti, impostazioni, categorie e raggruppamenti', style: TextStyle(fontSize: 11, color: Colors.grey)),
              SizedBox(height: 16),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await _exportFeedsOnly(context, provider);
              },
              child: const Text('Solo fonti feed'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await _exportEverything(context, provider);
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
              child: const Text('Tutto'),
            ),
          ],
        ),
      );
  }

  Future<void> _exportFeedsOnly(BuildContext context, FeedProvider provider) async {
      final csv = provider.generateCsv();
      if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
        String? outputFile = await FilePicker.platform.saveFile(
          dialogTitle: 'Salva fonti come...',
          fileName: 'fonti_feed.csv',
          type: FileType.custom,
          allowedExtensions: ['csv'],
        );
        if (outputFile != null) {
          final file = File(outputFile);
          await file.writeAsString(csv);
          if (context.mounted) _showSnack(context, 'File salvato!');
        }
      } else {
        final tempDir = await getTemporaryDirectory();
        final file = File('${tempDir.path}/fonti_feed.csv');
        await file.writeAsString(csv);
        await Share.shareXFiles([XFile(file.path)], text: 'Le mie fonti FeedRSS');
      }
  }

  Future<void> _exportEverything(BuildContext context, FeedProvider provider) async {
      final settings = Provider.of<SettingsProvider>(context, listen: false);
      final json = provider.generateFullExport(settings);
      
      if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
        String? outputFile = await FilePicker.platform.saveFile(
          dialogTitle: 'Salva backup come...',
          fileName: 'backup_feederss.json',
          type: FileType.custom,
          allowedExtensions: ['json'],
        );
        if (outputFile != null) {
          final file = File(outputFile);
          await file.writeAsString(json);
          if (context.mounted) _showSnack(context, 'Backup completo salvato!');
        }
      } else {
        final tempDir = await getTemporaryDirectory();
        final file = File('${tempDir.path}/backup_feederss.json');
        await file.writeAsString(json);
        await Share.shareXFiles([XFile(file.path)], text: 'Backup completo FeedRSS');
      }
  }

  Future<void> _importFeeds(BuildContext context, FeedProvider provider) async {
      // Show dialog to ask import source
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: Colors.grey[900],
          title: const Text('Importa'),
          content: const Text('Come vuoi importare i dati?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                _importFromFile(context, provider);
              },
              child: const Text('Da file'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                _importFromUrl(context, provider);
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
              child: const Text('Da URL'),
            ),
          ],
        ),
      );
  }

  Future<void> _importFromFile(BuildContext context, FeedProvider provider) async {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv', 'json'],
      );
      if (result != null) {
        final file = File(result.files.single.path!);
        final content = await file.readAsString();
        if (context.mounted) {
           await _processImportContent(context, provider, content);
        }
      }
  }

  Future<void> _importFromUrl(BuildContext context, FeedProvider provider) async {
      final controller = TextEditingController();
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: Colors.grey[900],
          title: const Text('Importa da URL'),
          content: TextField(
            controller: controller,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: 'https://example.com/backup.json',
              hintStyle: TextStyle(color: Colors.grey),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annulla'),
            ),
            ElevatedButton(
              onPressed: () async {
                final url = controller.text.trim();
                if (url.isNotEmpty) {
                  Navigator.pop(ctx);
                  await _downloadAndImport(context, provider, url);
                }
              },
              child: const Text('Scarica'),
            ),
          ],
        ),
      );
  }

  Future<void> _downloadAndImport(BuildContext context, FeedProvider provider, String url) async {
      try {
        final response = await http.get(Uri.parse(url));
        if (response.statusCode == 200) {
          if (context.mounted) {
            await _processImportContent(context, provider, response.body);
          }
        } else {
          if (context.mounted) {
            _showSnack(context, 'Errore: ${response.statusCode}');
          }
        }
      } catch (e) {
        if (context.mounted) {
          _showSnack(context, 'Errore di download: $e');
        }
      }
  }

  Future<void> _processImportContent(BuildContext context, FeedProvider provider, String content) async {
      // Detect format: JSON or CSV
      if (content.trim().startsWith('{')) {
        // It's JSON - full backup, show warning first
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: Colors.grey[900],
            title: const Row(
              children: [
                Icon(Icons.warning_amber, color: Colors.orange),
                SizedBox(width: 8),
                Text('Attenzione'),
              ],
            ),
            content: const Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Stai per importare un backup completo.'),
                SizedBox(height: 8),
                Text('⚠️ I settaggi verranno SOSTITUITI', style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
                SizedBox(height: 4),
                Text('✓ Le fonti feed verranno AGGIUNTE', style: TextStyle(color: Colors.green)),
                SizedBox(height: 8),
                Text('Vuoi continuare?', style: TextStyle(color: Colors.grey)),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Annulla'),
              ),
              ElevatedButton(
                onPressed: () async {
                  Navigator.pop(ctx);
                  final settings = Provider.of<SettingsProvider>(context, listen: false);
                  final result = await provider.importFullExport(content, settings);
                  if (context.mounted) {
                    if (result.success) {
                      _showSnack(context, 'Backup importato con successo!');
                    } else {
                      _showSnack(context, 'Errore: ${result.message}');
                    }
                  }
                },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                child: const Text('Continua'),
              ),
            ],
          ),
        );
      } else {
        // It's CSV - feeds only, show confirmation
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: Colors.grey[900],
            title: const Text('Importa fonti'),
            content: const Text('Le fonti feed verranno AGGIUNTE a quelle esistenti. Vuoi continuare?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Annulla'),
              ),
              ElevatedButton(
                onPressed: () async {
                  Navigator.pop(ctx);
                  final result = await provider.importCsv(content, replaceDuplicates: false);
                  if (context.mounted) {
                    _showSnack(context, 'Importate ${result.success} fonti. ${result.failed} errori.');
                  }
                },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                child: const Text('Continua'),
              ),
            ],
          ),
        );
      }
  }

  void _showSnack(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }
}
