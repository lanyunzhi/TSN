class Stake {
  final String id;
  final String routeId;
  final String stationCode;
  final String? stakeName;
  final double totalMeter;
  final double latitude;
  final double longitude;
  final double? accuracy;
  final DateTime? createdAt;

  Stake({
    required this.id,
    required this.routeId,
    required this.stationCode,
    this.stakeName,
    required this.totalMeter,
    required this.latitude,
    required this.longitude,
    this.accuracy,
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'routeId': routeId,
      'stationCode': stationCode,
      'stakeName': stakeName,
      'totalMeter': totalMeter,
      'latitude': latitude,
      'longitude': longitude,
      'accuracy': accuracy,
      'createdAt': createdAt?.toIso8601String(),
    };
  }

  factory Stake.fromMap(Map<String, dynamic> map) {
    return Stake(
      id: map['id'] as String,
      routeId: map['routeId'] as String,
      stationCode: map['stationCode'] as String,
      stakeName: map['stakeName'] as String?,
      totalMeter: (map['totalMeter'] as num).toDouble(),
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
      accuracy: map['accuracy'] != null ? (map['accuracy'] as num).toDouble() : null,
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'] as String)
          : null,
    );
  }

  Stake copyWith({
    String? id,
    String? routeId,
    String? stationCode,
    String? stakeName,
    double? totalMeter,
    double? latitude,
    double? longitude,
    double? accuracy,
    DateTime? createdAt,
  }) {
    return Stake(
      id: id ?? this.id,
      routeId: routeId ?? this.routeId,
      stationCode: stationCode ?? this.stationCode,
      stakeName: stakeName ?? this.stakeName,
      totalMeter: totalMeter ?? this.totalMeter,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      accuracy: accuracy ?? this.accuracy,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
