/// One visitor entry. Stored at `/visits/{id}`.
class Visit {
  const Visit({
    required this.id,
    required this.name,
    required this.at,
    this.navigations = const [],
  });

  final String id;
  final String name;
  final DateTime at;

  /// Oldest first.
  final List<VisitNavigation> navigations;

  /// Most recent navigation, if any.
  VisitNavigation? get lastNavigation =>
      navigations.isEmpty ? null : navigations.last;

  factory Visit.fromMap(String id, Map<dynamic, dynamic> map) {
    final raw = map['navigations'];
    final Iterable<Object?> items = raw is Map
        ? raw.values
        : raw is List
            ? raw
            : const [];
    final navs = [
      for (final n in items)
        if (n is Map) VisitNavigation.fromMap(n),
    ]..sort((a, b) => a.at.compareTo(b.at));
    final name = map['name'];
    return Visit(
      id: id,
      name: name is String && name.trim().isNotEmpty ? name.trim() : 'Guest',
      at: _time(map['at']),
      navigations: navs,
    );
  }

  /// Navigations are pushed separately, so they are not included here.
  Map<String, Object?> toMap() => {
        'name': name,
        'at': at.millisecondsSinceEpoch,
      };

  Visit copyWith({
    String? id,
    String? name,
    DateTime? at,
    List<VisitNavigation>? navigations,
  }) =>
      Visit(
        id: id ?? this.id,
        name: name ?? this.name,
        at: at ?? this.at,
        navigations: navigations ?? this.navigations,
      );

  @override
  String toString() => 'Visit($id, $name, $at)';
}

/// A "navigated to X" event inside a visit.
class VisitNavigation {
  const VisitNavigation({
    required this.locationId,
    required this.locationName,
    required this.at,
  });

  final String locationId;
  final String locationName;
  final DateTime at;

  /// Navigations are keyed by push id, which is not kept.
  factory VisitNavigation.fromMap(Map<dynamic, dynamic> map) =>
      VisitNavigation(
        locationId: map['locationId']?.toString() ?? '',
        locationName: map['locationName']?.toString() ?? '',
        at: _time(map['at']),
      );

  Map<String, Object?> toMap() => {
        'locationId': locationId,
        'locationName': locationName,
        'at': at.millisecondsSinceEpoch,
      };

  VisitNavigation copyWith({
    String? locationId,
    String? locationName,
    DateTime? at,
  }) =>
      VisitNavigation(
        locationId: locationId ?? this.locationId,
        locationName: locationName ?? this.locationName,
        at: at ?? this.at,
      );

  @override
  String toString() => 'VisitNavigation($locationName, $at)';
}

DateTime _time(Object? v) =>
    DateTime.fromMillisecondsSinceEpoch(v is num ? v.toInt() : 0);
