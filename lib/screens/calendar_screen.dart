import 'package:flutter/material.dart';

import '../database/database_helper.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  DateTime _focusedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime? _selectedDay;

  bool _isLoading = true;
  List<Map<String, dynamic>> _monthData = [];

  final List<String> _weekdays = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Нд'];

  @override
  void initState() {
    super.initState();
    _selectedDay = DateTime.now();
    _loadMonthData();
  }

  Future<void> _loadMonthData() async {
    setState(() {
      _isLoading = true;
    });

    final data = await _databaseHelper.getCalendarEntriesForMonth(
      _focusedMonth.year,
      _focusedMonth.month,
    );

    if (!mounted) return;

    setState(() {
      _monthData = data;
      _isLoading = false;
    });
  }

  void _previousMonth() {
    setState(() {
      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month - 1);
      _selectedDay = null;
    });
    _loadMonthData();
  }

  void _nextMonth() {
    setState(() {
      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1);
      _selectedDay = null;
    });
    _loadMonthData();
  }

  String _monthTitle(DateTime date) {
    const months = [
      'Січень',
      'Лютий',
      'Березень',
      'Квітень',
      'Травень',
      'Червень',
      'Липень',
      'Серпень',
      'Вересень',
      'Жовтень',
      'Листопад',
      'Грудень',
    ];

    return '${months[date.month - 1]} ${date.year}';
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

  String _normalizeDate(DateTime date) {
    final year = date.year.toString();
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  List<Map<String, dynamic>> _getDayData(DateTime date) {
    final key = _normalizeDate(date);

    return _monthData
        .where((item) => (item['day']?.toString() ?? '') == key)
        .toList();
  }

  int _getDayTotal(DateTime date) {
    final items = _getDayData(date);

    int total = 0;
    for (final item in items) {
      final value = item['total'];
      if (value is int) {
        total += value;
      } else if (value is num) {
        total += value.toInt();
      } else {
        total += int.tryParse(value.toString()) ?? 0;
      }
    }

    return total;
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  List<Widget> _buildMoodDots(DateTime date) {
    final items = _getDayData(date);
    final moods = items.map((e) => e['mood']?.toString() ?? '').where((e) => e.isNotEmpty).toList();

    final uniqueMoods = <String>[];
    for (final mood in moods) {
      if (!uniqueMoods.contains(mood)) {
        uniqueMoods.add(mood);
      }
    }

    return uniqueMoods.take(3).map((mood) {
      return Container(
        width: 7,
        height: 7,
        margin: const EdgeInsets.symmetric(horizontal: 1),
        decoration: BoxDecoration(
          color: _moodColor(mood),
          shape: BoxShape.circle,
        ),
      );
    }).toList();
  }

  Widget _buildCalendarGrid() {
    final firstDayOfMonth = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final lastDayOfMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0);
    final daysInMonth = lastDayOfMonth.day;

    final int leadingEmptyCells = firstDayOfMonth.weekday - 1;

    final List<Widget> cells = [];

    for (int i = 0; i < leadingEmptyCells; i++) {
      cells.add(const SizedBox());
    }

    for (int day = 1; day <= daysInMonth; day++) {
      final currentDate = DateTime(_focusedMonth.year, _focusedMonth.month, day);
      final isToday = _isSameDay(currentDate, DateTime.now());
      final isSelected = _selectedDay != null && _isSameDay(currentDate, _selectedDay!);
      final dayTotal = _getDayTotal(currentDate);
      final moodDots = _buildMoodDots(currentDate);

      cells.add(
        GestureDetector(
          onTap: () {
            setState(() {
              _selectedDay = currentDate;
            });
          },
          child: Container(
            margin: const EdgeInsets.all(4),
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            decoration: BoxDecoration(
              color: isSelected
                  ? Colors.blue.withOpacity(0.15)
                  : isToday
                      ? Colors.orange.withOpacity(0.12)
                      : Colors.transparent,
              border: Border.all(
                color: isSelected
                    ? Colors.blue
                    : isToday
                        ? Colors.orange
                        : Colors.grey.shade300,
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  day.toString(),
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: isSelected
                        ? Colors.blue.shade800
                        : isToday
                            ? Colors.orange.shade800
                            : null,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: moodDots,
                ),
                const SizedBox(height: 4),
                Text(
                  dayTotal > 0 ? '$dayTotal' : '',
                  style: const TextStyle(fontSize: 11),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 0.9,
      children: cells,
    );
  }

  Widget _buildSelectedDayInfo() {
    if (_selectedDay == null) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(12),
          child: Text('Оберіть день, щоб побачити деталі'),
        ),
      );
    }

    final items = _getDayData(_selectedDay!);
    final total = _getDayTotal(_selectedDay!);

    final dayText =
        '${_selectedDay!.day.toString().padLeft(2, '0')}.${_selectedDay!.month.toString().padLeft(2, '0')}.${_selectedDay!.year}';

    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Обраний день: $dayText',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text('Усього записів: $total'),
            const SizedBox(height: 10),
            if (items.isEmpty)
              const Text('Для цього дня записів немає')
            else
              ...items.map((item) {
                final mood = item['mood']?.toString() ?? 'Невідомо';
                final value = item['total']?.toString() ?? '0';

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 7,
                        backgroundColor: _moodColor(mood),
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text(mood)),
                      Text(
                        value,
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
        title: const Text('Календар'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadMonthData,
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: _previousMonth,
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            _monthTitle(_focusedMonth),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _nextMonth,
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: _weekdays
                        .map(
                          (day) => Expanded(
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                child: Text(
                                  day,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  _buildCalendarGrid(),
                  _buildSelectedDayInfo(),
                ],
              ),
            ),
    );
  }
}
