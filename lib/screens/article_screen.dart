import 'package:flutter/material.dart';
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:translator/translator.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/feed_item.dart';
import '../providers/settings_provider.dart';

class ArticleScreen extends StatefulWidget {
  final FeedItem item;
  const ArticleScreen({super.key, required this.item});

  @override
  State<ArticleScreen> createState() => _ArticleScreenState();
}

class _ArticleScreenState extends State<ArticleScreen> {
  String? _translatedTitle;
  String? _translatedContent;
  bool _isTranslating = false;
  bool _isTranslated = false;
  final GoogleTranslator _translator = GoogleTranslator();

  Future<void> _translateArticle() async {
    // If already translated, just toggle view
    if (_translatedTitle != null && _translatedContent != null) {
      setState(() {
        _isTranslated = !_isTranslated;
      });
      return;
    }

    final settings = Provider.of<SettingsProvider>(context, listen: false);
    final targetLang = settings.defaultLanguage;

    setState(() {
      _isTranslating = true;
    });

    try {
      final titleTranslation = await _translator.translate(
        widget.item.title,
        to: targetLang,
      );
      
      final contentTranslation = await _translator.translate(
        widget.item.fullContent ?? widget.item.description,
        to: targetLang,
      );

      setState(() {
        _translatedTitle = titleTranslation.text;
        _translatedContent = contentTranslation.text;
        _isTranslating = false;
        _isTranslated = true;
      });
    } catch (e) {
      debugPrint('Translation error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Errore durante la traduzione')),
        );
      }
      setState(() {
        _isTranslating = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(widget.item.sourceName),
        backgroundColor: Colors.black,
        actions: [
          if (_isTranslating)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              ),
            )
          else
            IconButton(
              icon: Icon(
                _isTranslated ? Icons.translate : Icons.g_translate,
                color: _isTranslated ? Colors.blue : Colors.white,
              ),
              tooltip: _isTranslated ? 'Torna all\'originale' : 'Traduci articolo',
              onPressed: _translateArticle,
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Source and Date
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  widget.item.sourceName,
                  style: TextStyle(
                    color: Colors.grey[400],
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  DateFormat('dd/MM/yyyy HH:mm').format(widget.item.pubDate),
                  style: TextStyle(color: Colors.grey[500], fontSize: 13),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // 2. Title
            Text(
              _isTranslated ? (_translatedTitle ?? widget.item.title) : widget.item.title,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 20),

            // 3. Main Image (Full)
            if (widget.item.imageUrl != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  widget.item.imageUrl!,
                  width: double.infinity,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => const SizedBox(),
                ),
              ),
            if (widget.item.imageUrl != null) const SizedBox(height: 24),

            // 4. Content
            HtmlWidget(
              _isTranslated 
                  ? (_translatedContent ?? (widget.item.fullContent ?? widget.item.description))
                  : (widget.item.fullContent ?? widget.item.description),
              textStyle: const TextStyle(color: Colors.white, fontSize: 17, height: 1.5),
              onTapUrl: (url) async {
                final uri = Uri.parse(url);
                if (await canLaunchUrl(uri)) {
                  await launchUrl(uri);
                  return true;
                }
                return false;
              },
            ),
            const SizedBox(height: 40),

            // 5. Link button
            Center(
              child: ElevatedButton.icon(
                onPressed: () => _launchInBrowser(widget.item.link),
                icon: const Icon(Icons.open_in_browser),
                label: const Text('Leggi l\'articolo completo nel browser'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Future<void> _launchInBrowser(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}
