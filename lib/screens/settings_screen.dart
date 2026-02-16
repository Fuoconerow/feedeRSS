import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/feed_provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = Provider.of<SettingsProvider>(context);
    final feedProvider = Provider.of<FeedProvider>(context, listen: false);

    final languages = {
      'it': 'Italiano',
      'en': 'English',
      'fr': 'Français',
      'de': 'Deutsch',
      'es': 'Español',
    };

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Impostazioni'),
        backgroundColor: Colors.black,
      ),
      body: ListView(
        children: [
          const ListTile(
            title: Text(
              'Traduzione',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
          ...languages.entries.map((entry) {
            return RadioListTile<String>(
              title: Text(entry.value, style: const TextStyle(color: Colors.white)),
              value: entry.key,
              groupValue: settings.defaultLanguage,
              onChanged: (value) {
                if (value != null) {
                  settings.setDefaultLanguage(value);
                }
              },
              activeColor: Colors.white,
            );
          }).toList(),
          const Divider(color: Colors.grey),
          const ListTile(
            title: Text(
              'Esportazione Fonti',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.download, color: Colors.white),
            title: const Text('Esporta Fonti (CSV)', style: TextStyle(color: Colors.white)),
            onTap: () async {
              final csv = feedProvider.generateCsv();
              final tempDir = await getTemporaryDirectory();
              final file = File('${tempDir.path}/fonti_feed.csv');
              await file.writeAsString(csv);
              
              await Share.shareXFiles([XFile(file.path)], text: 'Le mie fonti FeedRSS');
            },
          ),
          ListTile(
            leading: const Icon(Icons.upload, color: Colors.white),
            title: const Text('Importa Fonti (CSV)', style: TextStyle(color: Colors.white)),
            onTap: () async {
              FilePickerResult? result = await FilePicker.platform.pickFiles(
                type: FileType.custom,
                allowedExtensions: ['csv'],
              );

              if (result != null) {
                final file = File(result.files.single.path!);
                final content = await file.readAsString();
                
                if (context.mounted) {
                  _showImportConflictDialog(context, content, feedProvider);
                }
              }
            },
          ),
        ],
      ),
    );
  }

  void _showImportConflictDialog(BuildContext context, String content, FeedProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: const Text('Risoluzione Conflitti'),
        content: const Text(
          'Sono stati trovati URL già esistenti. Come vuoi procedere per i duplicati?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () {
              provider.importCsv(content, replaceDuplicates: false);
              Navigator.pop(context);
              _showCompletionSnackBar(context, 'Importazione completata (duplicati ignorati)');
            },
            child: const Text('Ignora Duplicati', style: TextStyle(color: Colors.white)),
          ),
          ElevatedButton(
            onPressed: () {
              provider.importCsv(content, replaceDuplicates: true);
              Navigator.pop(context);
              _showCompletionSnackBar(context, 'Importazione completata (duplicati sostituiti)');
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black),
            child: const Text('Sostituisci Esistenti'),
          ),
        ],
      ),
    );
  }

  void _showCompletionSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
