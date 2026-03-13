import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/journal_entry.dart';
import '../models/tag_model.dart';

class DatabaseHelper {
  DatabaseHelper._privateConstructor();

  static final DatabaseHelper instance = DatabaseHelper._privateConstructor();

  static Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final databasesPath = await getDatabasesPath();
    final path = join(databasesPath, 'journal_app.db');

    return await openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE journal_entries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        content TEXT NOT NULL,
        mood TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        is_favorite INTEGER NOT NULL DEFAULT 0,
        word_count INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE tags (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        color TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE entry_tags (
        entry_id INTEGER NOT NULL,
        tag_id INTEGER NOT NULL,
        PRIMARY KEY (entry_id, tag_id),
        FOREIGN KEY (entry_id) REFERENCES journal_entries(id) ON DELETE CASCADE,
        FOREIGN KEY (tag_id) REFERENCES tags(id) ON DELETE CASCADE
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_journal_entries_created_at ON journal_entries(created_at)',
    );
    await db.execute(
      'CREATE INDEX idx_journal_entries_mood ON journal_entries(mood)',
    );
    await db.execute('CREATE INDEX idx_tags_name ON tags(name)');
    await db.execute('CREATE INDEX idx_entry_tags_tag_id ON entry_tags(tag_id)');
    await db.execute(
      'CREATE INDEX idx_entry_tags_entry_id ON entry_tags(entry_id)',
    );
  }

  Future<int> createEntry(JournalEntry entry, List<int> tagIds) async {
    final db = await database;

    return await db.transaction((txn) async {
      final entryId = await txn.insert('journal_entries', entry.toMap());

      for (final tagId in tagIds) {
        await txn.insert('entry_tags', {
          'entry_id': entryId,
          'tag_id': tagId,
        });
      }

      return entryId;
    });
  }

  Future<List<JournalEntry>> getEntries({
    String searchQuery = '',
    String? mood,
    int? tagId,
    bool favoritesOnly = false,
  }) async {
    final db = await database;

    final whereParts = <String>[];
    final whereArgs = <dynamic>[];

    if (searchQuery.trim().isNotEmpty) {
      whereParts.add('(title LIKE ? OR content LIKE ?)');
      whereArgs.add('%${searchQuery.trim()}%');
      whereArgs.add('%${searchQuery.trim()}%');
    }

    if (mood != null && mood.isNotEmpty && mood != 'Усі') {
      whereParts.add('mood = ?');
      whereArgs.add(mood);
    }

    if (favoritesOnly) {
      whereParts.add('is_favorite = 1');
    }

    if (tagId != null) {
      whereParts.add(
        'id IN (SELECT entry_id FROM entry_tags WHERE tag_id = ?)',
      );
      whereArgs.add(tagId);
    }

    final result = await db.query(
      'journal_entries',
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: whereArgs,
      orderBy: 'created_at DESC',
    );

    final entries = <JournalEntry>[];

    for (final row in result) {
      final entry = JournalEntry.fromMap(row);
      final tags = await getTagsForEntry(entry.id!);

      entries.add(
        entry.copyWith(
          tagIds: tags.map((tag) => tag.id!).toList(),
          tagNames: tags.map((tag) => tag.name).toList(),
        ),
      );
    }

    return entries;
  }

  Future<JournalEntry?> getEntryById(int id) async {
    final db = await database;

    final result = await db.query(
      'journal_entries',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (result.isEmpty) {
      return null;
    }

    final entry = JournalEntry.fromMap(result.first);
    final tags = await getTagsForEntry(id);

    return entry.copyWith(
      tagIds: tags.map((tag) => tag.id!).toList(),
      tagNames: tags.map((tag) => tag.name).toList(),
    );
  }

  Future<int> updateEntry(JournalEntry entry, List<int> tagIds) async {
    final db = await database;

    return await db.transaction((txn) async {
      final result = await txn.update(
        'journal_entries',
        entry.toMap(),
        where: 'id = ?',
        whereArgs: [entry.id],
      );

      await txn.delete(
        'entry_tags',
        where: 'entry_id = ?',
        whereArgs: [entry.id],
      );

      for (final tagId in tagIds) {
        await txn.insert('entry_tags', {
          'entry_id': entry.id,
          'tag_id': tagId,
        });
      }

      return result;
    });
  }

  Future<int> deleteEntry(int id) async {
    final db = await database;

    return await db.delete(
      'journal_entries',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> toggleFavorite(int id, int newValue) async {
    final db = await database;

    return await db.update(
      'journal_entries',
      {'is_favorite': newValue},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> createTag(TagModel tag) async {
    final db = await database;
    return await db.insert('tags', tag.toMap());
  }

  Future<List<TagModel>> getAllTags() async {
    final db = await database;

    final result = await db.rawQuery('''
      SELECT 
        t.id,
        t.name,
        t.color,
        t.created_at,
        COUNT(et.entry_id) AS usage_count
      FROM tags t
      LEFT JOIN entry_tags et ON t.id = et.tag_id
      GROUP BY t.id, t.name, t.color, t.created_at
      ORDER BY t.name ASC
    ''');

    return result.map((row) => TagModel.fromMap(row)).toList();
  }

  Future<TagModel?> getTagById(int id) async {
    final db = await database;

    final result = await db.query(
      'tags',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (result.isEmpty) {
      return null;
    }

    return TagModel.fromMap(result.first);
  }

  Future<int> updateTag(TagModel tag) async {
    final db = await database;

    return await db.update(
      'tags',
      tag.toMap(),
      where: 'id = ?',
      whereArgs: [tag.id],
    );
  }

  Future<int> deleteTag(int id) async {
    final db = await database;

    return await db.delete(
      'tags',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<TagModel>> getTagsForEntry(int entryId) async {
    final db = await database;

    final result = await db.rawQuery('''
      SELECT 
        t.id,
        t.name,
        t.color,
        t.created_at
      FROM tags t
      INNER JOIN entry_tags et ON t.id = et.tag_id
      WHERE et.entry_id = ?
      ORDER BY t.name ASC
    ''', [entryId]);

    return result.map((row) => TagModel.fromMap(row)).toList();
  }

  Future<List<Map<String, dynamic>>> getEntriesWithTagsJoin() async {
    final db = await database;

    return await db.rawQuery('''
      SELECT
        je.id,
        je.title,
        je.content,
        je.mood,
        je.created_at,
        je.updated_at,
        je.is_favorite,
        je.word_count,
        t.id AS tag_id,
        t.name AS tag_name,
        t.color AS tag_color
      FROM journal_entries je
      LEFT JOIN entry_tags et ON je.id = et.entry_id
      LEFT JOIN tags t ON et.tag_id = t.id
      ORDER BY je.created_at DESC
    ''');
  }

  Future<List<Map<String, dynamic>>> getMoodBreakdown() async {
    final db = await database;

    return await db.rawQuery('''
      SELECT mood, COUNT(*) AS total
      FROM journal_entries
      GROUP BY mood
      ORDER BY total DESC
    ''');
  }

  Future<List<Map<String, dynamic>>> getEntriesPerMonth() async {
    final db = await database;

    return await db.rawQuery('''
      SELECT 
        substr(created_at, 1, 7) AS month,
        COUNT(*) AS total
      FROM journal_entries
      GROUP BY substr(created_at, 1, 7)
      ORDER BY month DESC
    ''');
  }

  Future<int> getTotalEntriesCount() async {
    final db = await database;

    final result = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM journal_entries',
    );

    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> getFavoriteEntriesCount() async {
    final db = await database;

    final result = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM journal_entries WHERE is_favorite = 1',
    );

    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> getTotalWordsCount() async {
    final db = await database;

    final result = await db.rawQuery(
      'SELECT SUM(word_count) AS total FROM journal_entries',
    );

    return (result.first['total'] as int?) ?? 0;
  }

  Future<int> getWritingStreak() async {
    final db = await database;

    final result = await db.rawQuery('''
      SELECT DISTINCT substr(created_at, 1, 10) AS day
      FROM journal_entries
      ORDER BY day DESC
    ''');

    if (result.isEmpty) {
      return 0;
    }

    final uniqueDays = result
        .map((row) => DateTime.parse(row['day'] as String))
        .toList();

    int streak = 0;
    DateTime currentDay = DateTime.now();

    currentDay = DateTime(currentDay.year, currentDay.month, currentDay.day);

    final firstDay = uniqueDays.first;
    final normalizedFirstDay =
        DateTime(firstDay.year, firstDay.month, firstDay.day);

    final yesterday = currentDay.subtract(const Duration(days: 1));

    if (normalizedFirstDay != currentDay && normalizedFirstDay != yesterday) {
      return 0;
    }

    DateTime expectedDay = normalizedFirstDay;

    for (final day in uniqueDays) {
      final normalizedDay = DateTime(day.year, day.month, day.day);

      if (normalizedDay == expectedDay) {
        streak++;
        expectedDay = expectedDay.subtract(const Duration(days: 1));
      } else if (normalizedDay.isBefore(expectedDay)) {
        break;
      }
    }

    return streak;
  }

  Future<List<Map<String, dynamic>>> getCalendarEntriesForMonth(
    int year,
    int month,
  ) async {
    final db = await database;

    final monthString = month.toString().padLeft(2, '0');
    final prefix = '$year-$monthString';

    return await db.rawQuery('''
      SELECT 
        substr(created_at, 1, 10) AS day,
        mood,
        COUNT(*) AS total
      FROM journal_entries
      WHERE created_at LIKE ?
      GROUP BY substr(created_at, 1, 10), mood
      ORDER BY day ASC
    ''', ['$prefix%']);
  }
}
