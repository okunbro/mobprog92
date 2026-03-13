import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../models/journal_entry.dart';
import '../models/tag_model.dart';
import 'calendar_screen.dart';
import 'entry_form_screen.dart';
import 'stats_screen.dart';
import 'tags_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;
  final TextEditingController _searchController = TextEditingController();

  List<JournalEntry> _entries = [];
  List<TagModel> _tags = [];

  bool _isLoading = true;
  bool _favoritesOnly = false;

  String _searchQuery = '';
  String _selectedMood = 'Усі';
  int? _selectedTagId;

  final List<String> _moods = [
    'Усі',
    'Щасливий',
    'Спокійний',
    'Сумний',
    'Злий',
    'Схвильований',
    'Нейтральний',
  ];

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAllData() async {
    setState(() {
      _isLoading = true;
    });

    final tags = await _databaseHelper.getAllTags();
    final entries = await _databaseHelper.getEntries(
      searchQuery: _searchQuery,
      mood: _selectedMood,
      tagId: _selectedTagId,
      favoritesOnly: _favoritesOnly,
    );

    if (!mounted) return;

    setState(() {
      _tags = tags;
      _entries = entries;
      _isLoading = false;
    });
  }

  Future<void> _refreshEntriesOnly() async {
    final entries = await _databaseHelper.getEntries(
      searchQuery: _searchQuery,
      mood: _selectedMood,
      tagId: _selectedTagId,
      favoritesOnly: _favoritesOnly,
    );

    if (!mounted) return;

    setState(() {
      _entries = entries;
    });
  }

  Future<void> _toggleFavorite(JournalEntry entry) async {
    final newValue = entry.isFavorite == 1 ? 0 : 1;
    await _databaseHelper.toggleFavorite(entry.id!, newValue);
    await _refreshEntriesOnly();
  }

  Future<void> _deleteEntry(JournalEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Видалення запису'),
          content: Text('Видалити "${entry.title}"?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Скасувати'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Видалити'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    await _databaseHelper.deleteEntry(entry.id!);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Запис видалено')),
    );

    await _loadAllData();
  }

  Future<void> _openEntryForm([JournalEntry? entry]) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EntryFormScreen(entry: entry),
      ),
    );

    await _loadAllData();
  }

  Future<void> _openTagsScreen() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const TagsScreen(),
      ),
    );

    await _loadAllData();
  }

  Future<void> _openStatsScreen() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const StatsScreen(),
      ),
    );

    await _loadAllData();
  }

  Future<void> _openCalendarScreen() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const CalendarScreen(),
      ),
    );

    await _loadAllData();
  }

  void _clearFilters() {
    _searchController.clear();

    setState(() {
      _searchQuery = '';
      _selectedMood = 'Усі';
      _selectedTagId = null;
      _favoritesOnly = false;
    });

    _loadAllData();
  }

  String _formatDateTime(String value) {
    try {
      final date = DateTime.parse(value);
      final day = date.day.toString().padLeft(2, '0');
      final month = date.month.toString().padLeft(2, '0');
      final year = date.year.toString();
      final hour = date.hour.toString().padLeft(2, '0');
      final minute = date.minute.toString().padLeft(2, '0');

      return '$day.$month.$year  $hour:$minute';
    } catch (_) {
      return value;
    }
  }

  String _formatDayOnly(String value) {
    try {
      final date = DateTime.parse(value);
      final day = date.day.toString().padLeft(2, '0');
      final month = date.month.toString().padLeft(2, '0');
      final year = date.year.toString();

      return '$day.$month.$year';
    } catch (_) {
      return value;
    }
  }

  Color _moodColor(String mood) {
    switch (mood) {
      case 'Щасливий':
        return Colors.green;
      case 'Спокійний':
        return Colors.blue;
      case 'Сумний':
        return Colors.indigo;
      case 'Злий':
        return Colors.red;
      case 'Схвильований':
        return Colors.orange;
      case 'Нейтральний':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  String _shortContent(String text) {
    if (text.length <= 100) return text;
    return '${text.substring(0, 100)}...';
  }

  List<Widget> _buildGroupedEntryWidgets() {
    final Map<String, List<JournalEntry>> grouped = {};

    for (final entry in _entries) {
      final key = _formatDayOnly(entry.createdAt);
      grouped.putIfAbsent(key, () => []);
      grouped[key]!.add(entry);
    }

    final List<Widget> widgets = [];

    grouped.forEach((date, entries) {
      widgets.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              date,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      );

      for (final entry in entries) {
        widgets.add(
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          entry.title,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => _toggleFavorite(entry),
                        icon: Icon(
                          entry.isFavorite == 1
                              ? Icons.favorite
                              : Icons.favorite_border,
                          color: entry.isFavorite == 1 ? Colors.red : null,
                        ),
                      ),
                      IconButton(
                        onPressed: () => _openEntryForm(entry),
                        icon: const Icon(Icons.edit),
                      ),
                      IconButton(
                        onPressed: () => _deleteEntry(entry),
                        icon: const Icon(Icons.delete),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(_shortContent(entry.content)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Chip(
                        label: Text(entry.mood),
                        backgroundColor: _moodColor(entry.mood).withOpacity(0.15),
                        side: BorderSide(
                          color: _moodColor(entry.mood),
                        ),
                      ),
                      Chip(
                        label: Text('Слів: ${entry.wordCount}'),
                      ),
                      ...entry.tagNames.map(
                        (tag) => Chip(label: Text(tag)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Створено: ${_formatDateTime(entry.createdAt)}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  Text(
                    'Оновлено: ${_formatDateTime(entry.updatedAt)}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        );
      }
    });

    return widgets;
  }

  @override
  Widget build(BuildContext context) {
    final totalEntries = _entries.length;
    final favoriteEntries = _entries.where((e) => e.isFavorite == 1).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Особистий щоденник'),
        actions: [
          IconButton(
            onPressed: _openCalendarScreen,
            icon: const Icon(Icons.calendar_month),
            tooltip: 'Календар',
          ),
          IconButton(
            onPressed: _openStatsScreen,
            icon: const Icon(Icons.bar_chart),
            tooltip: 'Статистика',
          ),
          IconButton(
            onPressed: _openTagsScreen,
            icon: const Icon(Icons.label),
            tooltip: 'Теги',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openEntryForm(),
        child: const Icon(Icons.add),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  color: Colors.blue.shade50,
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      Text('Записів: $totalEntries'),
                      Text('Улюблених: $favoriteEntries'),
                      Text('Тегів: ${_tags.length}'),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          labelText: 'Пошук за назвою або текстом',
                          border: const OutlineInputBorder(),
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() {
                                      _searchQuery = '';
                                    });
                                    _loadAllData();
                                  },
                                  icon: const Icon(Icons.clear),
                                )
                              : null,
                        ),
                        onChanged: (value) {
                          setState(() {
                            _searchQuery = value.trim();
                          });
                          _loadAllData();
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _selectedMood,
                        decoration: const InputDecoration(
                          labelText: 'Фільтр за настроєм',
                          border: OutlineInputBorder(),
                        ),
                        items: _moods
                            .map(
                              (mood) => DropdownMenuItem(
                                value: mood,
                                child: Text(mood),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() {
                            _selectedMood = value;
                          });
                          _loadAllData();
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int?>(
                        value: _selectedTagId,
                        decoration: const InputDecoration(
                          labelText: 'Фільтр за тегом',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          const DropdownMenuItem<int?>(
                            value: null,
                            child: Text('Усі теги'),
                          ),
                          ..._tags.map(
                            (tag) => DropdownMenuItem<int?>(
                              value: tag.id,
                              child: Text(tag.name),
                            ),
                          ),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _selectedTagId = value;
                          });
                          _loadAllData();
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: FilterChip(
                              label: const Text('Лише улюблені'),
                              selected: _favoritesOnly,
                              onSelected: (value) {
                                setState(() {
                                  _favoritesOnly = value;
                                });
                                _loadAllData();
                              },
                            ),
                          ),
                          TextButton(
                            onPressed: _clearFilters,
                            child: const Text('Скинути фільтри'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _loadAllData,
                    child: _entries.isEmpty
                        ? ListView(
                            children: const [
                              SizedBox(height: 120),
                              Center(
                                child: Text('Записів не знайдено'),
                              ),
                            ],
                          )
                        : ListView(
                            children: _buildGroupedEntryWidgets(),
                          ),
                  ),
                ),
              ],
            ),
    );
  }
}
