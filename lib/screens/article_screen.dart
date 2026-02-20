import 'package:flutter/material.dart';
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:translator/translator.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/feed_item.dart';
import '../providers/settings_provider.dart';
import '../providers/feed_provider.dart';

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

  String _cleanTextForTranslation(String text) {
    if (text.isEmpty) return text;
    // Use html_parser to decode all entities AND remove tags in one go
    final fragment = html_parser.parseFragment(text);
    String cleanText = fragment.text ?? '';
    // Clean up extra whitespace and newlines
    cleanText = cleanText.replaceAll(RegExp(r'\s+'), ' ').trim();
    return cleanText;
  }

  Future<String> _translateText(String text, String targetLang) async {
    if (text.isEmpty) return text;
    
    final cleanText = _cleanTextForTranslation(text);
    
    debugPrint('--- INIZIO TRADUZIONE (Testo Intero) ---');
    debugPrint('Lingua target: $targetLang');
    debugPrint('Lunghezza originale: ${text.length}, Pulita: ${cleanText.length}');

    // Helper to log the "likely" URI (for comparison)
    void logUri(String query) {
      final encodedQ = Uri.encodeComponent(query);
      debugPrint('Request URI (approx): https://translate.googleapis.com/translate_a/single?client=t&sl=auto&tl=$targetLang&hl=$targetLang&dt=t&ie=UTF-8&oe=UTF-8&q=$encodedQ');
    }

    logUri(cleanText);
    try {
      final translation = await _translator.translate(cleanText, to: targetLang);
      debugPrint('--- TRADUZIONE COMPLETATA CON SUCCESSO ---');
      return translation.text;
    } catch (e) {
      final errStr = e.toString();
      debugPrint('ERRORE TRADUZIONE: $errStr');
      if (errStr.contains('403') || errStr.contains('Vietato')) {
        throw Exception('403');
      }
      rethrow;
    }
  }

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
      debugPrint('Fase 1: Traduzione Titolo');
      final translatedTitle = await _translateText(widget.item.title, targetLang);
      
      // Mandatory delay between title and content even if short
      debugPrint('Pausa tra titolo e contenuto...');
      await Future.delayed(const Duration(milliseconds: 1500));

      debugPrint('Fase 2: Traduzione Contenuto');
      final translatedContent = await _translateText(
        widget.item.fullContent ?? widget.item.description,
        targetLang,
      );

      setState(() {
        _translatedTitle = translatedTitle;
        _translatedContent = translatedContent;
        _isTranslating = false;
        _isTranslated = true;
      });
    } catch (e) {
      debugPrint('Translation error caught in _translateArticle: $e');
      String errorMsg = 'Errore durante la traduzione';
      
      // Catch 403 in various string formats (ClientException or standard Exception)
      final errStr = e.toString();
      if (errStr.contains('403') || errStr.contains('Vietato')) {
        errorMsg = 'Google ha bloccato la richiesta (403 Forbidden). Troppe richieste o testo sospetto. Riprova tra 10-15 minuti.';
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMsg),
            duration: const Duration(seconds: 4),
          ),
        );
      }
      setState(() {
        _isTranslating = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayTitle = _unescapeHtml(_isTranslated ? (_translatedTitle ?? widget.item.title) : widget.item.title);
    final displayContent = _unescapeHtml(
      _isTranslated 
          ? (_translatedContent ?? (widget.item.fullContent ?? widget.item.description))
          : (widget.item.fullContent ?? widget.item.description)
    );

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Row(
          children: [
            if (widget.item.sourceIconUrl != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Image.network(
                  widget.item.sourceIconUrl!,
                  width: 20,
                  height: 20,
                  errorBuilder: (context, error, stackTrace) => 
                      const Icon(Icons.rss_feed, size: 20, color: Colors.grey),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(child: Text(widget.item.sourceName, overflow: TextOverflow.ellipsis)),
          ],
        ),
        backgroundColor: Colors.black,
        actions: [
          Consumer<FeedProvider>(
            builder: (context, provider, child) {
              final isBookmarked = provider.isBookmarked(widget.item.link);
              return IconButton(
                icon: Icon(
                  isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                  color: isBookmarked ? Colors.blue : Colors.white,
                ),
                tooltip: isBookmarked ? 'Rimuovi dai salvati' : 'Salva notizia',
                onPressed: () => provider.toggleBookmark(widget.item),
              );
            },
          ),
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
      body: SelectionArea(
        child: SingleChildScrollView(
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
                displayTitle,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 20),
  
              // 3. Main Image or Video
              if (widget.item.videoUrl != null)
                GestureDetector(
                  onTap: () => _launchInBrowser(widget.item.videoUrl!),
                  child: Container(
                    width: double.infinity,
                    height: 200,
                    decoration: BoxDecoration(
                      color: Colors.grey[900],
                      borderRadius: BorderRadius.circular(12),
                      image: widget.item.imageUrl != null 
                        ? DecorationImage(
                            image: NetworkImage(widget.item.imageUrl!),
                            fit: BoxFit.cover,
                            colorFilter: ColorFilter.mode(
                              Colors.black.withOpacity(0.4),
                              BlendMode.darken,
                            ),
                          )
                        : null,
                    ),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.play_circle_fill, size: 64, color: Colors.blue[400]),
                          const SizedBox(height: 8),
                          const Text(
                            'Riproduci Video',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else if (widget.item.imageUrl != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    widget.item.imageUrl!,
                    width: double.infinity,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => const SizedBox(),
                  ),
                ),
              if (widget.item.imageUrl != null || widget.item.videoUrl != null) 
                const SizedBox(height: 24),
  
              // 4. Content
              HtmlWidget(
                _processContent(displayContent, widget.item.imageUrl),
                textStyle: const TextStyle(color: Colors.white, fontSize: 17, height: 1.5),
                customStylesBuilder: (element) {
                  if (element.localName == 'strong' || element.localName == 'b') {
                    return {'font-weight': 'bold'};
                  }
                  if (element.localName == 'blockquote') {
                    return {
                      'padding': '8px 16px',
                      'margin': '12px 0',
                      'border-left': '4px solid #4a9eff',
                      'background-color': '#1e1e1e',
                      'font-style': 'italic',
                    };
                  }
                  if (element.localName == 'h2') {
                    return {'font-size': '20px', 'font-weight': 'bold', 'margin': '24px 0 12px 0'};
                  }
                  if (element.localName == 'h3') {
                    return {'font-size': '18px', 'font-weight': 'bold', 'margin': '20px 0 10px 0'};
                  }
                  if (element.localName == 'img') {
                    return {'border-radius': '8px', 'margin': '16px 0'};
                  }
                  return null;
                },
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
      ),
    );
  }

  String _processContent(String html, String? mainImageUrl) {
    if (mainImageUrl == null) return html;
    
    // Create a regex to find <img> tags with the same src
    final escapedUrl = RegExp.escape(mainImageUrl);
    final imgRegex = RegExp(
      '<img[^>]+src=["\']' + escapedUrl + '["\'][^>]*>',
      caseSensitive: false,
    );
    
    return html.replaceAll(imgRegex, '');
  }

  Future<void> _launchInBrowser(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}
