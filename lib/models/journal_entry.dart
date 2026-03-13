class JournalEntry {
  final int? id;
  final String title;
  final String content;
  final String mood;
  final String createdAt;
  final String updatedAt;
  final int isFavorite;
  final int wordCount;
  final List<int> tagIds;
  final List<String> tagNames;

  JournalEntry({
    this.id,
    required this.title,
    required this.content,
    required this.mood,
    required this.createdAt,
    required this.updatedAt,
    required this.isFavorite,
    required this.wordCount,
    this.tagIds = const [],
    this.tagNames = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'mood': mood,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'is_favorite': isFavorite,
      'word_count': wordCount,
    };
  }

  factory JournalEntry.fromMap(Map<String, dynamic> map) {
    return JournalEntry(
      id: map['id'] as int?,
      title: map['title'] ?? '',
      content: map['content'] ?? '',
      mood: map['mood'] ?? '',
      createdAt: map['created_at'] ?? '',
      updatedAt: map['updated_at'] ?? '',
      isFavorite: map['is_favorite'] ?? 0,
      wordCount: map['word_count'] ?? 0,
    );
  }

  JournalEntry copyWith({
    int? id,
    String? title,
    String? content,
    String? mood,
    String? createdAt,
    String? updatedAt,
    int? isFavorite,
    int? wordCount,
    List<int>? tagIds,
    List<String>? tagNames,
  }) {
    return JournalEntry(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      mood: mood ?? this.mood,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isFavorite: isFavorite ?? this.isFavorite,
      wordCount: wordCount ?? this.wordCount,
      tagIds: tagIds ?? this.tagIds,
      tagNames: tagNames ?? this.tagNames,
    );
  }

  static int countWords(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return 0;
    return trimmed.split(RegExp(r'\s+')).length;
  }
}