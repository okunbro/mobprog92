import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../models/tag_model.dart';

class TagsScreen extends StatefulWidget {
  const TagsScreen({super.key});

  @override
  State<TagsScreen> createState() => _TagsScreenState();
}

class _TagsScreenState extends State<TagsScreen> {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  List<TagModel> _tags = [];
  bool _isLoading = true;

  final List<String> _availableColors = [
    '#F44336',
    '#E91E63',
    '#9C27B0',
    '#673AB7',
    '#3F51B5',
    '#2196F3',
    '#009688',
    '#4CAF50',
    '#FF9800',
    '#795548',
    '#607D8B',
    '#9E9E9E',
  ];

  @override
  void initState() {
    super.initState();
    _loadTags();
  }

  Future<void> _loadTags() async {
    setState(() {
      _isLoading = true;
    });

    final tags = await _databaseHelper.getAllTags();

    if (!mounted) return;

    setState(() {
      _tags = tags;
      _isLoading = false;
    });
  }

  Color _colorFromHex(String hex) {
    final value = hex.replaceAll('#', '');
    return Color(int.parse('FF$value', radix: 16));
  }

  Future<void> _showTagDialog({TagModel? tag}) async {
    final nameController = TextEditingController(text: tag?.name ?? '');
    String selectedColor = tag?.color ?? _availableColors.first;

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(tag == null ? 'Новий тег' : 'Редагувати тег'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Назва тегу',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Оберіть колір',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _availableColors.map((colorHex) {
                        final isSelected = selectedColor == colorHex;

                        return GestureDetector(
                          onTap: () {
                            setDialogState(() {
                              selectedColor = colorHex;
                            });
                          },
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: _colorFromHex(colorHex),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected
                                    ? Colors.black
                                    : Colors.grey.shade400,
                                width: isSelected ? 3 : 1,
                              ),
                            ),
                            child: isSelected
                                ? const Icon(
                                    Icons.check,
                                    color: Colors.white,
                                    size: 18,
                                  )
                                : null,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        const Text('Обрано: '),
                        Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            color: _colorFromHex(selectedColor),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(selectedColor),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Скасувати'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final name = nameController.text.trim();

                    if (name.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Назва тегу є обов’язковою'),
                        ),
                      );
                      return;
                    }

                    try {
                      if (tag == null) {
                        final newTag = TagModel(
                          name: name,
                          color: selectedColor,
                          createdAt: DateTime.now().toIso8601String(),
                        );

                        await _databaseHelper.createTag(newTag);
                      } else {
                        final updatedTag = tag.copyWith(
                          name: name,
                          color: selectedColor,
                        );

                        await _databaseHelper.updateTag(updatedTag);
                      }

                      if (!mounted) return;

                      Navigator.pop(context);
                      await _loadTags();
                    } catch (_) {
                      if (!mounted) return;

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Не вдалося зберегти тег. Можливо, така назва вже існує.',
                          ),
                        ),
                      );
                    }
                  },
                  child: Text(tag == null ? 'Зберегти' : 'Оновити'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _deleteTag(TagModel tag) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Видалення тегу'),
          content: Text(
            'Видалити "${tag.name}"?\nКількість використань: ${tag.usageCount}',
          ),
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

    await _databaseHelper.deleteTag(tag.id!);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Тег "${tag.name}" видалено'),
      ),
    );

    await _loadTags();
  }

  String _formatDate(String value) {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Теги'),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showTagDialog(),
        child: const Icon(Icons.add),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _tags.isEmpty
              ? const Center(
                  child: Text('Тегів поки немає'),
                )
              : RefreshIndicator(
                  onRefresh: _loadTags,
                  child: ListView.builder(
                    itemCount: _tags.length,
                    itemBuilder: (context, index) {
                      final tag = _tags[index];

                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: _colorFromHex(tag.color),
                          ),
                          title: Text(tag.name),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Колір: ${tag.color}'),
                              Text('Кількість використань: ${tag.usageCount}'),
                              Text('Створено: ${_formatDate(tag.createdAt)}'),
                            ],
                          ),
                          trailing: Wrap(
                            spacing: 4,
                            children: [
                              IconButton(
                                onPressed: () => _showTagDialog(tag: tag),
                                icon: const Icon(Icons.edit),
                              ),
                              IconButton(
                                onPressed: () => _deleteTag(tag),
                                icon: const Icon(Icons.delete),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
