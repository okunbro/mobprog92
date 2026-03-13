class TagModel {
  final int? id;
  final String name;
  final String color;
  final String createdAt;
  final int usageCount;

  TagModel({
    this.id,
    required this.name,
    required this.color,
    required this.createdAt,
    this.usageCount = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'color': color,
      'created_at': createdAt,
    };
  }

  factory TagModel.fromMap(Map<String, dynamic> map) {
    return TagModel(
      id: map['id'] as int?,
      name: map['name'] ?? '',
      color: map['color'] ?? '',
      createdAt: map['created_at'] ?? '',
      usageCount: map['usage_count'] ?? 0,
    );
  }

  TagModel copyWith({
    int? id,
    String? name,
    String? color,
    String? createdAt,
    int? usageCount,
  }) {
    return TagModel(
      id: id ?? this.id,
      name: name ?? this.name,
      color: color ?? this.color,
      createdAt: createdAt ?? this.createdAt,
      usageCount: usageCount ?? this.usageCount,
    );
  }
}