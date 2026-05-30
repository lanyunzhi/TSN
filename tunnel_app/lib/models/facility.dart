class Facility {
  final String id;
  final String tunnelId;
  final String routeId;
  final String type;
  final String? name;
  final String stationCode;
  final double? latitude;
  final double? longitude;
  final String? remarks;
  final DateTime? createdAt;
  double? distance;

  Facility({
    required this.id,
    required this.tunnelId,
    required this.routeId,
    required this.type,
    this.name,
    required this.stationCode,
    this.latitude,
    this.longitude,
    this.remarks,
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'tunnelId': tunnelId,
      'routeId': routeId,
      'type': type,
      'name': name,
      'stationCode': stationCode,
      'latitude': latitude,
      'longitude': longitude,
      'remarks': remarks,
      'createdAt': createdAt?.toIso8601String(),
    };
  }

  factory Facility.fromMap(Map<String, dynamic> map) {
    return Facility(
      id: map['id'] as String,
      tunnelId: map['tunnelId'] as String,
      routeId: map['routeId'] as String,
      type: map['type'] as String,
      name: map['name'] as String?,
      stationCode: map['stationCode'] as String,
      latitude: map['latitude'] != null ? (map['latitude'] as num).toDouble() : null,
      longitude: map['longitude'] != null ? (map['longitude'] as num).toDouble() : null,
      remarks: map['remarks'] as String?,
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'] as String)
          : null,
    );
  }

  Facility copyWith({
    String? id,
    String? tunnelId,
    String? routeId,
    String? type,
    String? name,
    String? stationCode,
    double? latitude,
    double? longitude,
    String? remarks,
    DateTime? createdAt,
    double? distance,
  }) {
    return Facility(
      id: id ?? this.id,
      tunnelId: tunnelId ?? this.tunnelId,
      routeId: routeId ?? this.routeId,
      type: type ?? this.type,
      name: name ?? this.name,
      stationCode: stationCode ?? this.stationCode,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      remarks: remarks ?? this.remarks,
      createdAt: createdAt ?? this.createdAt,
    )..distance = distance ?? this.distance;
  }

  String getTypeName([Map<String, String>? typeNameMap]) {
    if (typeNameMap != null && typeNameMap.containsKey(type)) {
      return typeNameMap[type]!;
    }
    switch (type) {
      case 'camera':
        return '摄像机';
      case 'infoBoard':
        return '情报板';
      case 'fireBox':
        return '消防箱';
      case 'fan':
        return '风机';
      case 'light':
        return '灯具';
      case 'phone':
        return '紧急电话';
      case 'escape':
        return '逃生通道';
      default:
        return '其他';
    }
  }
}
