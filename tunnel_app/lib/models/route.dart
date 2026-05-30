class Route {
  final String id;
  final String tunnelId;
  final String routeName;
  final String routeCode;
  final int sortNum;
  final double startStation;
  final double endStation;
  final DateTime? createdAt;

  Route({
    required this.id,
    required this.tunnelId,
    required this.routeName,
    required this.routeCode,
    required this.sortNum,
    required this.startStation,
    required this.endStation,
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'tunnelId': tunnelId,
      'routeName': routeName,
      'routeCode': routeCode,
      'sortNum': sortNum,
      'startStation': startStation,
      'endStation': endStation,
      'createdAt': createdAt?.toIso8601String(),
    };
  }

  factory Route.fromMap(Map<String, dynamic> map) {
    return Route(
      id: map['id'] as String,
      tunnelId: map['tunnelId'] as String,
      routeName: map['routeName'] as String,
      routeCode: map['routeCode'] as String,
      sortNum: map['sortNum'] as int,
      startStation: (map['startStation'] as num).toDouble(),
      endStation: (map['endStation'] as num).toDouble(),
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'] as String)
          : null,
    );
  }

  Route copyWith({
    String? id,
    String? tunnelId,
    String? routeName,
    String? routeCode,
    int? sortNum,
    double? startStation,
    double? endStation,
    DateTime? createdAt,
  }) {
    return Route(
      id: id ?? this.id,
      tunnelId: tunnelId ?? this.tunnelId,
      routeName: routeName ?? this.routeName,
      routeCode: routeCode ?? this.routeCode,
      sortNum: sortNum ?? this.sortNum,
      startStation: startStation ?? this.startStation,
      endStation: endStation ?? this.endStation,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
