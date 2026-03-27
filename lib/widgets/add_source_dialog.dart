import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/feed_provider.dart';
import '../providers/settings_provider.dart';
import '../models/feed_source.dart';
import '../helpers/category_constants.dart';

class AddSourceDialog extends StatefulWidget {
  final FeedSource? source;
  final String? initialUrl;
  final String? initialName;
  const AddSourceDialog({super.key, this.source, this.initialUrl, this.initialName});

  @override
  State<AddSourceDialog> createState() => _AddSourceDialogState();
}

class _AddSourceDialogState extends State<AddSourceDialog> {
  final _nameController = TextEditingController();
  final _urlController = TextEditingController();
  final _searchController = TextEditingController();
  List<String> _selectedCategories = [];
  bool _isBulk = false;
  bool _isFavorite = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.source != null) {
      _nameController.text = widget.source!.name;
      _urlController.text = widget.source!.url;
      _selectedCategories = List.from(widget.source!.categories);
      _isFavorite = widget.source!.isFavorite;
    } else {
      if (widget.initialName != null) _nameController.text = widget.initialName!;
      if (widget.initialUrl != null) _urlController.text = widget.initialUrl!;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _removeCategory(String id) {
    setState(() {
      _selectedCategories.remove(id);
    });
  }

  void _addCategory(String id) {
    if (!_selectedCategories.contains(id)) {
      setState(() {
        _selectedCategories.add(id);
      });
    }
  }

  void _showMacroGroupPicker() {
    _searchController.clear();
    final settings = context.read<SettingsProvider>();
    final customCats = settings.customCategories;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.grey[900],
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final query = _searchController.text.toLowerCase();
            
            List<MapEntry<String, String>> categoriesToShow = [];
            
            // Standard categories
            CategoryConstants.categories.forEach((key, group) {
              if (!key.startsWith('g') && key != 'fav') {
                final name = group['name'] as String;
                if (query.isEmpty || name.toLowerCase().contains(query)) {
                  categoriesToShow.add(MapEntry(key, name));
                }
              }
            });

            // Custom categories
            customCats.forEach((key, name) {
              if (query.isEmpty || name.toLowerCase().contains(query)) {
                categoriesToShow.add(MapEntry(key, name));
              }
            });
            
            // Sort alphabetically for better UX
            categoriesToShow.sort((a, b) => a.value.compareTo(b.value));

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 16),
                  const Text(
                    'Scegli Categorie',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      controller: _searchController,
                      autofocus: true,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                      decoration: InputDecoration(
                        hintText: 'Cerca categoria (es. calcio)...',
                        hintStyle: const TextStyle(color: Colors.grey),
                        prefixIcon: const Icon(Icons.search, color: Colors.blue),
                        filled: true,
                        fillColor: Colors.black,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                      ),
                      onChanged: (val) => setModalState(() {}),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Divider(color: Colors.grey, height: 1),
                  Flexible(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.6),
                      child: categoriesToShow.isEmpty 
                        ? const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('Nessun risultato', style: TextStyle(color: Colors.grey))))
                        : ListView.builder(
                            shrinkWrap: true,
                            itemCount: categoriesToShow.length,
                            itemBuilder: (context, index) {
                              final item = categoriesToShow[index];
                              final isSel = _selectedCategories.contains(item.key);
                              return ListTile(
                                dense: true,
                                title: Text(item.value, style: const TextStyle(color: Colors.white)),
                                trailing: isSel ? const Icon(Icons.check_circle, color: Colors.blue) : null,
                                onTap: () {
                                  if (isSel) {
                                    _removeCategory(item.key);
                                  } else {
                                    _addCategory(item.key);
                                  }
                                  setModalState(() {});
                                  setState(() {});
                                  Navigator.pop(context); // Close dialog after selection
                                },
                              );
                            },
                          ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showDeleteConfirmDialog(BuildContext context, FeedSource source) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: const Text('Conferma Eliminazione'),
        content: Text('Vuoi eliminare definitivamente "${source.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annulla'),
          ),
          ElevatedButton(
            onPressed: () async {
              final provider = context.read<FeedProvider>();
              await provider.deleteSource(source.id!);
              if (mounted) {
                Navigator.pop(ctx); // Close confirm
                Navigator.pop(context); // Close edit dialog
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Fonte eliminata.')),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Elimina'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isEdit = widget.source != null;
    final customCats = context.watch<SettingsProvider>().customCategories;

    return AlertDialog(
      backgroundColor: Colors.grey[900],
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      title: Text(isEdit ? 'Modifica Fonte' : 'Aggiungi Fonte'),
      content: SizedBox(
        width: MediaQuery.of(context).size.width,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_isLoading)
                const Center(child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: CircularProgressIndicator(color: Colors.white),
                ))
              else ...[
                if (!isEdit)
                  SwitchListTile(
                    title: const Text('Aggiunta Multipla',
                        style: TextStyle(fontSize: 14, color: Colors.white)),
                    value: _isBulk,
                    onChanged: (val) => setState(() => _isBulk = val),
                    contentPadding: EdgeInsets.zero,
                  ),
                
                if (isEdit || !_isBulk) ...[
                  // Name Field (Optional) - Now on TOP
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Nome (Facoltativo)', 
                      labelStyle: TextStyle(color: Colors.grey),
                      hintText: 'Verrà usato il titolo del feed se vuoto',
                      hintStyle: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                    style: const TextStyle(color: Colors.white),
                  ),
                  const SizedBox(height: 16),
                ],

                // URL Field - Now BELOW name
                TextField(
                  controller: _urlController,
                  decoration: InputDecoration(
                    labelText: _isBulk ? 'URL (uno per riga)' : 'URL RSS',
                    labelStyle: const TextStyle(color: Colors.grey),
                    hintText: _isBulk
                        ? 'https://example.com/feed\nhttps://test.com/rss'
                        : null,
                    hintStyle: const TextStyle(color: Colors.grey),
                  ),
                  maxLines: _isBulk ? 5 : 1,
                  style: const TextStyle(color: Colors.white),
                ),
                const SizedBox(height: 16),

                if (isEdit || !_isBulk) ...[
                  // Categories Section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Categorie:', style: TextStyle(color: Colors.grey, fontSize: 14, fontWeight: FontWeight.bold)),
                      IconButton(
                        onPressed: _showMacroGroupPicker,
                        icon: const Icon(Icons.add_circle_outline, color: Colors.blue),
                        tooltip: 'Aggiungi categoria',
                      ),
                    ],
                  ),
                  if (_selectedCategories.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 16),
                      child: Text('Nessuna categoria selezionata (verrà usata Varie)', style: TextStyle(color: Colors.grey, fontSize: 12, fontStyle: FontStyle.italic)),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: _selectedCategories.map((id) {
                          final isValid = CategoryConstants.isValidCategory(id, customCategories: customCats);
                          return Chip(
                            label: Text(CategoryConstants.getCategoryName(id, customCategories: customCats), style: const TextStyle(fontSize: 11)),
                            onDeleted: () => _removeCategory(id),
                            avatar: isValid ? null : const Icon(Icons.warning_amber, size: 14, color: Colors.orange),
                            deleteIcon: const Icon(Icons.close, size: 14),
                            backgroundColor: isValid ? Colors.blue.withOpacity(0.2) : Colors.orange.withOpacity(0.2),
                            labelStyle: TextStyle(color: isValid ? Colors.white : Colors.orange),
                            padding: EdgeInsets.zero,
                          );
                        }).toList(),
                      ),
                    ),
                ],
              ],
            ],
          ),
        ),
      ),
      actionsPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      actions: [
        Row(
          children: [
            if (isEdit)
              ElevatedButton(
                onPressed: _isLoading ? null : () => _showDeleteConfirmDialog(context, widget.source!),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                child: const Text('Cancella Fonte', style: TextStyle(fontSize: 12)),
              ),
            const Spacer(),
            TextButton(
              onPressed: _isLoading ? null : () => Navigator.pop(context),
              child: const Text('Annulla', style: TextStyle(color: Colors.grey)),
            ),
            const SizedBox(width: 8),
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

                          if (url.isNotEmpty) {
                            final updatedSource = widget.source!.copyWith(
                              name: name.isEmpty ? widget.source!.name : name,
                              url: url,
                              categories: _selectedCategories.isEmpty
                                  ? ['a062']
                                  : _selectedCategories,
                            );
                            await provider.updateSource(updatedSource);
                            
                            // Only repair language if URL changed
                            if (url != widget.source!.url && (updatedSource.language == null || updatedSource.language!.isEmpty)) {
                              provider.tryRepairLanguage(updatedSource);
                            }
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
                              final result = await provider.addSource('', url.trim(),
                                  categories: _selectedCategories);
                              if (result.status == AddSourceStatus.success) {
                                successCount++;
                              }
                            }
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                    content: Text('Aggiunte $successCount fonti.')),
                              );
                              Navigator.pop(context);
                            }
                          } else {
                            final url = _urlController.text.trim();
                            if (url.isNotEmpty) {
                              final result = await provider.addSource(
                                  _nameController.text.trim(), url,
                                  categories: _selectedCategories);

                              if (context.mounted) {
                                if (result.status == AddSourceStatus.success) {
                                  Navigator.pop(context);
                                } else {
                                  setState(() => _isLoading = false);
                                  String message = 'Impossibile aggiungere la fonte.';

                                  switch (result.status) {
                                    case AddSourceStatus.duplicate:
                                      message =
                                          'Questa fonte è già presente nel tuo elenco.';
                                      break;
                                    case AddSourceStatus.invalidUrl:
                                      message = 'L\'URL inserito non è valido.';
                                      break;
                                    case AddSourceStatus.networkError:
                                      message =
                                          'Errore di rete: controlla la tua connessione o l\'URL.';
                                      break;
                                    case AddSourceStatus.unsupportedFormat:
                                      message =
                                          'Formato feed non supportato (non è un feed RSS o Atom valido).';
                                      break;
                                    case AddSourceStatus.unknownError:
                                      message = result.message ??
                                          'Errore sconosciuto durante l\'aggiunta.';
                                      break;
                                    default:
                                      break;
                                  }

                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(message)),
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
              child: Text(isEdit ? 'Salva' : 'Aggiungi'),
            ),
          ],
        ),
      ],
    );
  }
}