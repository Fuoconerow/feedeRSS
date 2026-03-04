import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:collection/collection.dart';
import '../providers/feed_provider.dart';
import '../models/feed_source.dart';
import '../helpers/category_constants.dart';
import '../providers/settings_provider.dart';
import 'add_source_dialog.dart';
import 'feed_discovery_dialog.dart';

class SourceDrawer extends StatefulWidget {
  const SourceDrawer({super.key});

  @override
  State<SourceDrawer> createState() => _SourceDrawerState();
}

class _SourceDrawerState extends State<SourceDrawer> {
  bool _isSelectionMode = false;
  final Set<int> _selectedIds = {};

  void _toggleSelectionMode() {
    setState(() {
      _isSelectionMode = !_isSelectionMode;
      _selectedIds.clear();
    });
  }

  void _toggleSelection(int id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FeedProvider>();
    final groupedSources = groupBy(provider.sources, (FeedSource s) => s.domain);

    return Drawer(
      width: MediaQuery.of(context).size.width,
      backgroundColor: Colors.black,
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          title: Text(_isSelectionMode ? '${_selectedIds.length} selezionati' : 'Fonti RSS'),
          leading: IconButton(
            icon: Icon(_isSelectionMode ? Icons.close : Icons.arrow_back),
            onPressed: () {
              if (_isSelectionMode) {
                _toggleSelectionMode();
              } else {
                Navigator.pop(context);
              }
            },
          ),
          actions: [
            if (!_isSelectionMode) ...[
              IconButton(
                icon: const Icon(Icons.search),
                tooltip: 'Cerca nuove fonti',
                onPressed: () => showDialog(
                  context: context,
                  builder: (context) => const FeedDiscoveryDialog(),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: _toggleSelectionMode,
              ),
              IconButton(
                icon: const Icon(Icons.add),
                onPressed: () => showDialog(
                  context: context,
                  builder: (context) => const AddSourceDialog(),
                ),
              ),
            ] else 
              IconButton(
                icon: const Icon(Icons.select_all),
                onPressed: () {
                  setState(() {
                    if (_selectedIds.length == provider.sources.length) {
                      _selectedIds.clear();
                    } else {
                      _selectedIds.addAll(provider.sources.map((e) => e.id!));
                    }
                  });
                },
              ),
          ],
        ),
        body: Column(
          children: [
            const Divider(color: Colors.grey, height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: groupedSources.entries.map((entry) {
                  final domain = entry.key;
                  final sources = entry.value;
                  final allEnabled = sources.every((s) => s.isEnabled);

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Domain header
                      Container(
                        color: Colors.grey[900],
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Row(
                          children: [
                            if (!_isSelectionMode)
                              Checkbox(
                                value: allEnabled,
                                onChanged: (val) {
                                  if (val == null) return;
                                  final updatedSources = sources.map((s) {
                                    return s.copyWith(isEnabled: val);
                                  }).toList();
                                  provider.updateSourcesBatch(updatedSources);
                                },
                                activeColor: Colors.white,
                                checkColor: Colors.black,
                              ),
                            Expanded(
                              child: Text(
                                domain.toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.blue,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            Text(
                              '${sources.length} fonti',
                              style: const TextStyle(color: Colors.grey, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      // Sources in domain
                      ...sources.map((source) {
                        final isSelected = _selectedIds.contains(source.id);
                        return InkWell(
                          onTap: () {
                            if (_isSelectionMode) {
                              _toggleSelection(source.id!);
                            } else {
                              showDialog(
                                context: context,
                                builder: (context) => AddSourceDialog(source: source),
                              );
                            }
                          },
                          child: Container(
                            color: isSelected ? Colors.red.withOpacity(0.3) : Colors.transparent,
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                            child: Row(
                              children: [
                                if (!_isSelectionMode) ...[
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
                                ] else 
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                    child: Icon(
                                      isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
                                      color: isSelected ? Colors.red : Colors.grey,
                                    ),
                                  ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          if (source.language != null)
                                            _buildTag(
                                              source.language!.toUpperCase(),
                                              Colors.blueGrey[900]!,
                                              isBorder: true,
                                              isLeading: true,
                                            ),
                                          Expanded(
                                            child: Text(
                                              source.name,
                                              style: TextStyle(
                                                color: source.isEnabled ? Colors.white : Colors.grey,
                                                fontSize: 15,
                                                fontWeight: FontWeight.bold,
                                                decoration: source.isEnabled ? null : TextDecoration.lineThrough,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          ...source.categories.map((catId) {
                                            return _buildTag(
                                              CategoryConstants.getCategoryName(
                                                catId, 
                                                customCategories: context.read<SettingsProvider>().customCategories
                                              ), 
                                              Colors.grey[800]!
                                            );
                                          }).toList(),
                                        ],
                                      ),
                                      Text(
                                        source.url,
                                        style: const TextStyle(fontSize: 11, color: Colors.grey),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                if (!_isSelectionMode)
                                  IconButton(
                                    icon: Icon(
                                      source.isFavorite ? Icons.star : Icons.star_border,
                                      color: source.isFavorite ? Colors.yellow : Colors.grey,
                                      size: 20,
                                    ),
                                    onPressed: () => provider.toggleFavorite(source),
                                  ),
                              ],
                            ),
                          ),
                        );
                      }),
                      const Divider(color: Colors.grey, height: 1),
                    ],
                  );
                }).toList(),
              ),
            ),
            if (_isSelectionMode && _selectedIds.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                color: Colors.grey[900],
                child: ElevatedButton.icon(
                  onPressed: _deleteSelected,
                  icon: const Icon(Icons.delete),
                  label: const Text('ELIMINA SELEZIONATI'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _deleteSelected() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: const Text('Conferma Eliminazione'),
        content: Text('Vuoi davvero eliminare ${_selectedIds.length} fonti?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annulla'),
          ),
          ElevatedButton(
            onPressed: () async {
              final provider = context.read<FeedProvider>();
              await provider.deleteSourcesBatch(_selectedIds.toList());
              if (mounted) {
                Navigator.pop(context);
                _toggleSelectionMode();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Fonti eliminate con successo.')),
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

  Widget _buildTag(String label, Color bgColor, {bool isBorder = false, bool isLeading = false}) {
    return Container(
      margin: isLeading ? const EdgeInsets.only(right: 6) : const EdgeInsets.only(left: 6),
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
}
