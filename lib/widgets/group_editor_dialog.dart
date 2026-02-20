import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../helpers/category_constants.dart';

class GroupEditorDialog extends StatefulWidget {
  final FeedGroup group;
  final Function(FeedGroup) onSave;

  const GroupEditorDialog({
    super.key,
    required this.group,
    required this.onSave,
  });

  @override
  State<GroupEditorDialog> createState() => _GroupEditorDialogState();
}

class _GroupEditorDialogState extends State<GroupEditorDialog> {
  late TextEditingController _nameController;
  late TextEditingController _categorySearchController;
  late int _selectedIconCode;
  late List<String> _selectedCategories;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.group.name);
    _categorySearchController = TextEditingController();
    _selectedIconCode = widget.group.iconCodePoint;
    _selectedCategories = List.from(widget.group.categories);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _categorySearchController.dispose();
    super.dispose();
  }

  void _toggleCategory(String id) {
    setState(() {
      if (_selectedCategories.contains(id)) {
        _selectedCategories.remove(id);
      } else {
        _selectedCategories.add(id);
      }
    });
  }

  bool _isCategorySelected(String id) => _selectedCategories.contains(id);

  // Helper: if all sub-categories are selected, maybe select parent? 
  // For now, simple independent selection as per "posso scegliere per ogni raggruppamento quali categorie vedere"

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.grey[900],
      insetPadding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Text('Modifica Gruppo', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.grey),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Colors.grey),
          
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Name Input
                TextField(
                  controller: _nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Nome Gruppo',
                    labelStyle: TextStyle(color: Colors.grey),
                    enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey)),
                    focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.blue)),
                  ),
                ),
                const SizedBox(height: 20),

                // Icon Picker
                Row(
                  children: [
                    const Text('Icona:', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    const SizedBox(width: 16),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.blue,
                        shape: BoxShape.rectangle,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: Icon(
                        CategoryConstants.getIconByCodePoint(_selectedIconCode),
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                    const SizedBox(width: 16),
                    ElevatedButton.icon(
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (context) => AlertDialog(
                            backgroundColor: Colors.grey[900],
                            title: const Text('Scegli Icona'),
                            content: SizedBox(
                              width: double.maxFinite,
                              child: GridView.builder(
                                shrinkWrap: true,
                                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 7, // 7 Columns as requested
                                  crossAxisSpacing: 8,
                                  mainAxisSpacing: 8,
                                ),
                                itemCount: CategoryConstants.availableIcons.length,
                                itemBuilder: (context, index) {
                                  final icon = CategoryConstants.availableIcons.values.elementAt(index);
                                  final isSelected = _selectedIconCode == icon.codePoint;
                                  return InkWell(
                                    onTap: () {
                                      setState(() => _selectedIconCode = icon.codePoint);
                                      Navigator.pop(context);
                                    },
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: isSelected ? Colors.blue : Colors.grey[800],
                                        borderRadius: BorderRadius.circular(8),
                                        border: isSelected ? Border.all(color: Colors.white) : null,
                                      ),
                                      child: Icon(icon, color: Colors.white, size: 24),
                                    ),
                                  );
                                },
                              ),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('Chiudi'),
                              ),
                            ],
                          ),
                        );
                      },
                      icon: const Icon(Icons.grid_view),
                      label: const Text('Sfoglia Icone'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey[800],
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                const SizedBox(height: 20),

                // Category Selection
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Categorie Incluse', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    if (_categorySearchController.text.isNotEmpty)
                       IconButton(
                         icon: const Icon(Icons.clear, color: Colors.grey, size: 18),
                         onPressed: () => setState(() => _categorySearchController.clear()),
                       ),
                  ],
                ),
                const SizedBox(height: 8),
                
                // Search Input for categories
                TextField(
                   controller: _categorySearchController,
                   style: const TextStyle(color: Colors.white, fontSize: 13),
                   decoration: InputDecoration(
                     hintText: 'Cerca categoria...',
                     hintStyle: const TextStyle(color: Colors.grey),
                     prefixIcon: const Icon(Icons.search, color: Colors.blue, size: 18),
                     filled: true,
                     fillColor: Colors.black,
                     isDense: true,
                     contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                     border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                   ),
                   onChanged: (val) => setState(() {}),
                ),
                const SizedBox(height: 12),

                // Flat Category List
                Builder(
                  builder: (context) {
                    final settings = context.watch<SettingsProvider>();
                    final customCats = settings.customCategories;
                    final query = _categorySearchController.text.toLowerCase();
                    List<MapEntry<String, String>> categoriesToShow = [];
                    
                    // Collect standard categories
                    for (var group in CategoryConstants.categories.entries) {
                        if (group.key.startsWith('g') || group.key == 'fav') continue;
                        
                        final name = group.value['name'] as String;
                        if (query.isEmpty || name.toLowerCase().contains(query)) {
                            categoriesToShow.add(MapEntry(group.key, name));
                        }
                    }

                    // Collect custom categories
                    for (var entry in customCats.entries) {
                        if (query.isEmpty || entry.value.toLowerCase().contains(query)) {
                            categoriesToShow.add(MapEntry(entry.key, entry.value));
                        }
                    }
                    
                    categoriesToShow.sort((a, b) => a.value.compareTo(b.value));

                    if (categoriesToShow.isEmpty) {
                        return const Center(child: Text('Nessuna categoria trovata', style: TextStyle(color: Colors.grey, fontSize: 12)));
                    }

                    return Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: categoriesToShow.map((item) {
                        final isSelected = _selectedCategories.contains(item.key);
                        return FilterChip(
                          label: Text(item.value),
                          selected: isSelected,
                          onSelected: (val) => _toggleCategory(item.key),
                          selectedColor: Colors.blue.withOpacity(0.5),
                          checkmarkColor: Colors.white,
                          labelStyle: TextStyle(
                              color: isSelected ? Colors.white : Colors.grey, 
                              fontSize: 11
                          ),
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                        );
                      }).toList(),
                    );
                  },
                ),
              ],
            ),
          ),
          
          // Save Button
          Padding(
            padding: const EdgeInsets.all(16),
            child: ElevatedButton(
              onPressed: () {
                final updatedGroup = FeedGroup(
                  id: widget.group.id,
                  name: _nameController.text.trim().isEmpty ? 'Gruppo' : _nameController.text.trim(),
                  iconCodePoint: _selectedIconCode,
                  categories: _selectedCategories,
                );
                widget.onSave(updatedGroup);
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Colors.blue,
              ),
              child: const Text('SALVA MODIFICHE', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}
