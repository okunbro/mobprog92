import 'package:flutter/material.dart';

import '../database/database_helper.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  bool _isLoading = true;

  int _totalEntries = 0;
  int _favoriteEntries = 0;
  int _totalWords = 0;
  int _writingStreak = 0;

  List<Map<String, dynamic>> _moodBreakdown = [];
  List<Map<String, dynamic>> _entriesPerMonth = [];

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString()) ?? 0;
  }

  Future<void> _loadStats() async {
    setState(() {
      _isLoading = true;
    });

    final totalEntries = await _databaseHelper.getTotalEntriesCount();
    final favoriteEntries = await _databaseHelper.getFavoriteEntriesCount();
    final totalWords = await _databaseHelper.getTotalWordsCount();
    final writingStreak = await _databaseHelper.getWritingStreak();
    final moodBreakdown = await _databaseHelper.getMoodBreakdown();
    final entriesPerMonth = await _databaseHelper.getEntriesPerMonth();

    if (!mounted) return;

    setState(() {
      _totalEntries = totalEntries;
      _favoriteEntries = favoriteEntries;
      _totalWords = totalWords;
      _writingStreak = writingStreak;
      _moodBreakdown = moodBreakdown;
      _entriesPerMonth = entriesPerMonth;
      _isLoading = false;
    });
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

  String _formatMonth(String value) {
    try {
      final parts = value.split('-');
      if (parts.length != 2) return value;

      final year = parts[0];
      final month = parts[1];

      return '$month.$year';
    } catch (_) {
      return value;
    }
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(icon, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMoodSection() {
    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Розподіл за настроєм',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            if (_moodBreakdown.isEmpty)
              const Text('Даних поки немає')
            else
              ..._moodBreakdown.map((item) {
                final mood = item['mood']?.toString() ?? 'Невідомо';
                final total = _toInt(item['total']);

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 8,
                        backgroundColor: _moodColor(mood),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(mood),
                      ),
                      Text(
                        total.toString(),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildEntriesPerMonthSection() {
    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Записи по місяцях',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            if (_entriesPerMonth.isEmpty)
              const Text('Даних поки немає')
            else
              ..._entriesPerMonth.map((item) {
                final month = item['month']?.toString() ?? '';
                final total = _toInt(item['total']);

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(_formatMonth(month)),
                      ),
                      Text(
                        total.toString(),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Статистика'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadStats,
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  _buildStatCard(
                    title: 'Загальна кількість записів',
                    value: _totalEntries.toString(),
                    icon: Icons.menu_book,
                  ),
                  _buildStatCard(
                    title: 'Кількість улюблених записів',
                    value: _favoriteEntries.toString(),
                    icon: Icons.favorite,
                  ),
                  _buildStatCard(
                    title: 'Загальна кількість слів',
                    value: _totalWords.toString(),
                    icon: Icons.text_fields,
                  ),
                  _buildStatCard(
                    title: 'Безперервна серія записів',
                    value: '$_writingStreak дн.',
                    icon: Icons.local_fire_department,
                  ),
                  _buildMoodSection(),
                  _buildEntriesPerMonthSection(),
                ],
              ),
            ),
    );
  }
}
