import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../models/journal_entry.dart';
import '../models/tag_model.dart';

class EntryFormScreen extends StatefulWidget {
  final JournalEntry? entry;

  const EntryFormScreen({super.key, this.entry});

  @override
  State<EntryFormScreen> createState() => _EntryFormScreenState();
}

class _EntryFormScreenState extends State<EntryFormScreen> {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();

  final List<String> _moods = [
    'Щасливий',
    'Спокійний',
    'Сумний',
    'Злий',
    'Схвильований',
    'Нейтральний',
  ];

  List<TagModel> _allTags = [];
  List<int> _selectedTagIds = [];

  String _selectedMood = 'Нейтральний';
  bool _isFavorite = false;
  bool _isLoading = true;
  bool _isSaving = false;

  int _wordCount = 0;

  bool get _isEditMode => widget.entry != null;

  @override
  void initState() {
    super.initState();
    _initializeForm();
    _contentController.addListener(_updateWordCount);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _initializeForm() async {
    if (_isEditMode) {
      _titleController.text = widget.entry!.title;
      _contentController.text = widget.entry!.content;
      _selectedMood = widget.entry!.mood;
      _isFavorite = widget.entry!.isFavorite == 1;
      _selectedTagIds = List<int>.from(widget.entry!.tagIds);
      _wordCount = widget.entry!.wordCount;
    }

    final tags = await _databaseHelper.getAllTags();

    if (!mounted) return;

    setState(() {
      _allTags = tags;
      _isLoading = false;
      _wordCount = JournalEntry.countWords(_contentController.text);
    });
  }

  void _updateWordCount() {
    setState(() {
      _wordCount = JournalEntry.countWords(_contentController.text);
    });
  }

  Future<void> _saveEntry() async {
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();

    if (title.isEmpty || content.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Назва і текст запису є обов’язковими'),
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final now = DateTime.now().toIso8601String();

    final entry = JournalEntry(
      id: _isEditMode ? widget.entry!.id : null,
      title: title,
      content: content,
      mood: _selectedMood,
      createdAt: _isEditMode ? widget.entry!.createdAt : now,
      updatedAt: now,
      isFavorite: _isFavorite ? 1 : 0,
      wordCount: JournalEntry.countWords(content),
      tagIds: _selectedTagIds,
    );

    if (_isEditMode) {
      await _databaseHelper.updateEntry(entry, _selectedTagIds);
    } else {
      await _databaseHelper.createEntry(entry, _selectedTagIds);
    }

    if (!mounted) return;

    setState(() {
      _isSaving = false;
    });

    Navigator.pop(context, true);
  }

  Future<void> _deleteEntry() async {
    if (!_isEditMode) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Видалення запису'),
          content: Text('Видалити "${widget.entry!.title}"?'),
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

    await _databaseHelper.deleteEntry(widget.entry!.id!);

    if (!mounted) return;

    Navigator.pop(context, true);
  }

  Widget _buildTagSection() {
    if (_allTags.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade400),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Text('Тегів поки немає. Створи їх на екрані тегів.'),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _allTags.map((tag) {
        final isSelected = _selectedTagIds.contains(tag.id);

        return FilterChip(
          label: Text(tag.name),
          selected: isSelected,
          onSelected: (selected) {
            setState(() {
              if (selected) {
                _selectedTagIds.add(tag.id!);
              } else {
                _selectedTagIds.remove(tag.id);
              }
            });
          },
        );
      }).toList(),
    );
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Редагувати запис' : 'Новий запис'),
        actions: [
          if (_isEditMode)
            IconButton(
              onPressed: _deleteEntry,
              icon: const Icon(Icons.delete),
              tooltip: 'Видалити',
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : IgnorePointer(
              ignoring: _isSaving,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _titleController,
                      decoration: const InputDecoration(
                        labelText: 'Назва',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _contentController,
                      maxLines: 8,
                      decoration: const InputDecoration(
                        labelText: 'Текст запису',
                        alignLabelWithHint: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: _selectedMood,
                      decoration: const InputDecoration(
                        labelText: 'Настрій',
                        border: OutlineInputBorder(),
                      ),
                      items: _moods
                          .map(
                            (mood) => DropdownMenuItem(
                              value: mood,
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 6,
                                    backgroundColor: _moodColor(mood),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(mood),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() {
                          _selectedMood = value;
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Улюблений запис'),
                      value: _isFavorite,
                      onChanged: (value) {
                        setState(() {
                          _isFavorite = value;
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Кількість слів: $_wordCount',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Теги',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildTagSection(),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _isSaving ? null : _saveEntry,
                        icon: const Icon(Icons.save),
                        label: Text(_isEditMode ? 'Оновити запис' : 'Зберегти запис'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
