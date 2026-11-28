/// A campus section such as "Lecture Rooms". Stored at `/sections/{id}`.
class Section {
  const Section({
    required this.id,
    required this.name,
    required this.iconKey,
    this.order = 0,
    this.createdAt = 0,
  });

  /// Allowed icon keys (contract 9.2).
  static const iconKeys = [
    'lecture',
    'exam',
    'office',
    'lab',
    'library',
    'facility',
    'other',
  ];

  final String id;
  final String name;
  final String iconKey;
  final int order;

  /// Milliseconds since epoch.
  final int createdAt;

  factory Section.fromMap(String id, Map<dynamic, dynamic> map) {
    final icon = map['iconKey'];
    final name = map['name'];
    return Section(
      id: id,
      name: name == null ? '' : name.toString(),
      iconKey: icon is String && iconKeys.contains(icon) ? icon : 'other',
      order: _int(map['order']),
      createdAt: _int(map['createdAt']),
    );
  }

  Map<String, Object?> toMap() => {
        'name': name.trim(),
        'iconKey': iconKey,
        'order': order,
        'createdAt': createdAt,
      };

  Section copyWith({
    String? id,
    String? name,
    String? iconKey,
    int? order,
    int? createdAt,
  }) =>
      Section(
        id: id ?? this.id,
        name: name ?? this.name,
        iconKey: iconKey ?? this.iconKey,
        order: order ?? this.order,
        createdAt: createdAt ?? this.createdAt,
      );

  @override
  bool operator ==(Object other) =>
      other is Section &&
      other.id == id &&
      other.name == name &&
      other.iconKey == iconKey &&
      other.order == order &&
      other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(id, name, iconKey, order, createdAt);

  @override
  String toString() => 'Section($id, $name, $iconKey)';
}

int _int(Object? v) =>
    v is num ? v.toInt() : (v is String ? int.tryParse(v) ?? 0 : 0);
