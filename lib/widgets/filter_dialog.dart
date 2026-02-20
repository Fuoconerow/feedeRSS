import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/feed_provider.dart';
import '../providers/settings_provider.dart';
import '../helpers/category_constants.dart';

class FilterDialog extends StatefulWidget {
  const FilterDialog({super.key});

  @override
  State<FilterDialog> createState() => _FilterDialogState();
}

class _FilterDialogState extends State<FilterDialog> {
  String? _selectedCategory;
  String? _selectedLanguage;
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  void initState() {
    super.initState();
    final provider = context.read<FeedProvider>();
    _selectedCategory = provider.filterCategories?.isNotEmpty == true 
        ? provider.filterCategories!.first 
        : null;
    _selectedLanguage = provider.filterLanguage;
    _startDate = provider.filterStartDate;
    _endDate = provider.filterEndDate;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FeedProvider>();
    
    // Get unique categories and languages from active sources
    final categories = provider.sources
        .expand((s) => s.categories)
        .toSet()
        .toList();
    
    final languages = provider.sources
        .where((s) => s.language != null)
        .map((s) => s.language!)
        .toSet()
        .toList();

    final settings = context.watch<SettingsProvider>();
    final customCats = settings.customCategories;

    return AlertDialog(
      backgroundColor: Colors.grey[900],
      title: const Text('Filtra Notizie'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Categoria', style: TextStyle(color: Colors.grey, fontSize: 12)),
            DropdownButton<String>(
              isExpanded: true,
              value: _selectedCategory,
              hint: const Text('Tutte le categorie'),
              dropdownColor: Colors.grey[850],
              style: const TextStyle(color: Colors.white),
              items: [
                const DropdownMenuItem<String>(value: null, child: Text('Tutte')),
                ...categories.map((c) => DropdownMenuItem(value: c, child: Text(CategoryConstants.getCategoryName(c, customCategories: customCats)))),
              ],
              onChanged: (val) => setState(() => _selectedCategory = val),
            ),
            const SizedBox(height: 20),
            
            const Text('Lingua', style: TextStyle(color: Colors.grey, fontSize: 12)),
            DropdownButton<String>(
              isExpanded: true,
              value: _selectedLanguage,
              hint: const Text('Tutte le lingue'),
              dropdownColor: Colors.grey[850],
              style: const TextStyle(color: Colors.white),
              items: [
                const DropdownMenuItem<String>(value: null, child: Text('Tutte')),
                ...languages.map((l) => DropdownMenuItem(value: l, child: Text(l.toUpperCase()))),
              ],
              onChanged: (val) => setState(() => _selectedLanguage = val),
            ),
            const SizedBox(height: 20),
            
            const Text('Intervallo Date', style: TextStyle(color: Colors.grey, fontSize: 12)),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: _startDate ?? DateTime.now(),
                        firstDate: DateTime(2000),
                        lastDate: DateTime.now(),
                      );
                      if (date != null) setState(() => _startDate = date);
                    },
                    child: Text(_startDate == null ? 'Inizio' : DateFormat('dd/MM/yy').format(_startDate!)),
                  ),
                ),
                const Icon(Icons.arrow_forward, size: 16, color: Colors.grey),
                Expanded(
                  child: TextButton(
                    onPressed: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: _endDate ?? DateTime.now(),
                        firstDate: DateTime(2000),
                        lastDate: DateTime.now(),
                      );
                      if (date != null) setState(() => _endDate = date);
                    },
                    child: Text(_endDate == null ? 'Fine' : DateFormat('dd/MM/yy').format(_endDate!)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            provider.clearFilters();
            Navigator.pop(context);
          },
          child: const Text('Cancella Filtri', style: TextStyle(color: Colors.red)),
        ),
        ElevatedButton(
          onPressed: () {
            provider.setFilters(
              categories: _selectedCategory != null ? [_selectedCategory!] : null,
              language: _selectedLanguage,
              startDate: _startDate,
              endDate: _endDate,
            );
            Navigator.pop(context);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: Colors.black,
          ),
          child: const Text('Applica'),
        ),
      ],
    );
  }
}
