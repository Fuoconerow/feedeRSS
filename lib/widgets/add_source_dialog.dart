import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/feed_provider.dart';
import '../models/feed_source.dart';

class AddSourceDialog extends StatefulWidget {
  final FeedSource? source;
  const AddSourceDialog({super.key, this.source});

  @override
  State<AddSourceDialog> createState() => _AddSourceDialogState();
}

class _AddSourceDialogState extends State<AddSourceDialog> {
  final _nameController = TextEditingController();
  final _urlController = TextEditingController();
  final _langController = TextEditingController();
  final _categoryController = TextEditingController();
  bool _isBulk = false;
  bool _isFavorite = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.source != null) {
      _nameController.text = widget.source!.name;
      _urlController.text = widget.source!.url;
      _langController.text = widget.source!.language ?? '';
      _categoryController.text = widget.source!.category ?? '';
      _isFavorite = widget.source!.isFavorite;
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isEdit = widget.source != null;

    return AlertDialog(
      backgroundColor: Colors.grey[900],
      title: Text(isEdit ? 'Modifica Fonte' : 'Aggiungi Fonte'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: CircularProgressIndicator(color: Colors.white),
              )
            else ...[
              if (!isEdit)
                SwitchListTile(
                  title: const Text('Aggiunta Multipla',
                      style: TextStyle(fontSize: 14)),
                  value: _isBulk,
                  onChanged: (val) => setState(() => _isBulk = val),
                ),
              if (isEdit) ...[
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Nome'),
                  style: const TextStyle(color: Colors.white),
                ),
                TextField(
                  controller: _langController,
                  decoration:
                      const InputDecoration(labelText: 'Lingua (es. it, en)'),
                  style: const TextStyle(color: Colors.white),
                ),
                TextField(
                  controller: _categoryController,
                  decoration: const InputDecoration(labelText: 'Categoria'),
                  style: const TextStyle(color: Colors.white),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Preferito',
                      style: TextStyle(color: Colors.white, fontSize: 14)),
                  value: _isFavorite,
                  onChanged: (val) => setState(() => _isFavorite = val),
                  activeColor: Colors.yellow,
                ),
              ],
              TextField(
                controller: _urlController,
                decoration: InputDecoration(
                  labelText: _isBulk ? 'URL (uno per riga)' : 'URL RSS',
                  hintText: _isBulk
                      ? 'https://example.com/feed\nhttps://test.com/rss'
                      : null,
                ),
                maxLines: _isBulk ? 5 : 1,
                style: const TextStyle(color: Colors.white),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.pop(context),
          child: const Text('Annulla', style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          onPressed: _isLoading
              ? null
              : () async {
                  final provider = context.read<FeedProvider>();
                  setState(() => _isLoading = true);

                  try {
                    if (isEdit) {
                      final name = _nameController.text.trim();
                      final url = _urlController.text.trim();
                      final lang = _langController.text.trim();
                      final cat = _categoryController.text.trim();

                      if (url.isNotEmpty) {
                        await provider.updateSource(widget.source!.copyWith(
                          name: name.isEmpty ? widget.source!.name : name,
                          url: url,
                          language: lang.isEmpty ? null : lang,
                          category: cat.isEmpty ? 'MISC' : cat,
                          isFavorite: _isFavorite,
                        ));
                      }
                      if (context.mounted) Navigator.pop(context);
                    } else {
                      if (_isBulk) {
                        final urls = _urlController.text
                            .split('\n')
                            .where((u) => u.trim().isNotEmpty)
                            .toList();
                        int successCount = 0;
                        for (var url in urls) {
                          bool success =
                              await provider.addSource('', url.trim());
                          if (success) successCount++;
                        }
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content:
                                    Text('Aggiunte $successCount fonti.')),
                          );
                          Navigator.pop(context);
                        }
                      } else {
                        final url = _urlController.text.trim();
                        if (url.isNotEmpty) {
                          bool success = await provider.addSource('', url);
                          if (context.mounted) {
                            if (success) {
                              Navigator.pop(context);
                            } else {
                              setState(() => _isLoading = false);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text(
                                        'Impossibile trovare un feed valido a questo URL.')),
                              );
                            }
                          }
                        } else {
                          setState(() => _isLoading = false);
                        }
                      }
                    }
                  } catch (e) {
                    if (context.mounted) {
                      setState(() => _isLoading = false);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Errore: $e')),
                      );
                    }
                  }
                },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: Colors.black,
          ),
          child: const Text('Salva'),
        ),
      ],
    );
  }
}
