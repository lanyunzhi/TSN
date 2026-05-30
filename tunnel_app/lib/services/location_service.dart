import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:amap_flutter_location/amap_flutter_location.dart';
import 'package:amap_flutter_location/amap_location_option.dart';
import '../models/stake.dart';
import '../models/facility.dart';
import '../models/route.dart' as TunnelRoute;

class LocationData {
  final double? latitude;
  final double? longitude;
  final double? accuracy;
  final double? course;
  final double? speed;
  final int? satellites;
  final int? gpsStatus;
  final DateTime? timestamp;

  LocationData({
    this.latitude,
    this.longitude,
    this.accuracy,
    this.course,
    this.speed,
    this.satellites,
    this.gpsStatus,
    this.timestamp,
  });

  factory LocationData.fromMap(Map<String, Object> map) {
    if (kDebugMode) {
      print('定位返回所有字段:');
      map.forEach((key, value) {
        print('  $key: $value (类型: ${value.runtimeType})');
      });
    }
    
    // 辅助函数：安全转换数值
    double? toDouble(Object? value) {
      if (value == null) return null;
      if (value is double) return value;
      if (value is int) return value.toDouble();
      if (value is String) return double.tryParse(value);
      return null;
    }
    
    int? toInt(Object? value) {
      if (value == null) return null;
      if (value is int) return value;
      if (value is double) return value.toInt();
      if (value is String) return int.tryParse(value);
      return null;
    }
    
    return LocationData(
      latitude: toDouble(map['latitude']),
      longitude: toDouble(map['longitude']),
      accuracy: toDouble(map['accuracy']),
      course: toDouble(map['bearing']),
      speed: toDouble(map['speed']),
      satellites: toInt(map['satellites']),
      gpsStatus: toInt(map['gpsStatus']),
      timestamp: DateTime.now(),
    );
  }
}

class LocationService {
  static final LocationService instance = LocationService._init();
  AMapFlutterLocation? _location;
  StreamSubscription<Map<String, Object>>? _locationSubscription;
  Function(LocationData)? _locationCallback;
  DateTime? _lastUpdateTime;
  static const int _throttleInterval = 500;

  LocationService._init();

  // 初始化定位
  Future<void> init() async {
    _location = AMapFlutterLocation();
    _setLocationOption();
  }

  void _setLocationOption() {
    AMapLocationOption locationOption = AMapLocationOption();
    locationOption.onceLocation = false;
    locationOption.needAddress = false;
    locationOption.locationInterval = 1000;
    locationOption.locationMode = AMapLocationMode.Hight_Accuracy;
    _location?.setLocationOption(locationOption);
  }

  Future<void> startLocation(Function(LocationData) callback) async {
    _locationCallback = callback;
    await init();
    _locationSubscription = _location?.onLocationChanged().listen((result) {
      final now = DateTime.now();
      if (_lastUpdateTime != null &&
          now.difference(_lastUpdateTime!).inMilliseconds < _throttleInterval) {
        return;
      }
      _lastUpdateTime = now;

      final locationData = LocationData.fromMap(result);
      if (_locationCallback != null) {
        _locationCallback!(locationData);
      }
    });
    _location?.startLocation();
  }

  Future<void> stopLocation() async {
    _location?.stopLocation();
    await _locationSubscription?.cancel();
    _locationSubscription = null;
    _locationCallback = null;
    _location?.destroy();
    _location = null;
    _lastUpdateTime = null;
  }

  // 计算两点间距离（米）
  double calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const R = 6371000;
    final dLat = (lat2 - lat1) * (pi / 180);
    final dLon = (lon2 - lon1) * (pi / 180);
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1 * (pi / 180)) *
            cos(lat2 * (pi / 180)) *
            sin(dLon / 2) *
            sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return R * c;
  }

  // 计算当前桩号
  String calculateStation(
    LocationData location,
    List<Stake> stakes,
    TunnelRoute.Route route,
  ) {
    if (stakes.isEmpty || location.latitude == null || location.longitude == null) {
      return '--';
    }

    // 按总米数排序
    List<Stake> sortedStakes = List.from(stakes);
    sortedStakes.sort((a, b) => a.totalMeter.compareTo(b.totalMeter));

    // 找到最近的两个桩
    Stake? nearest1;
    Stake? nearest2;
    double minDist1 = double.infinity;
    double minDist2 = double.infinity;

    for (var stake in sortedStakes) {
      final dist = calculateDistance(
        location.latitude!,
        location.longitude!,
        stake.latitude,
        stake.longitude,
      );
      if (dist < minDist1) {
        minDist2 = minDist1;
        nearest2 = nearest1;
        minDist1 = dist;
        nearest1 = stake;
      } else if (dist < minDist2) {
        minDist2 = dist;
        nearest2 = stake;
      }
    }

    if (nearest1 == null) return '--';

    // 如果距离很近，直接用桩号
    if (minDist1 <= 10) {
      return nearest1.stationCode;
    }

    // 线性插值计算
    if (nearest2 != null) {
      final totalDist = minDist1 + minDist2;
      double estimatedMeter;
      if (nearest1.totalMeter < nearest2.totalMeter) {
        estimatedMeter = nearest1.totalMeter + (minDist1 / totalDist) * (nearest2.totalMeter - nearest1.totalMeter);
      } else {
        estimatedMeter = nearest2.totalMeter + (minDist2 / totalDist) * (nearest1.totalMeter - nearest2.totalMeter);
      }
      final km = (estimatedMeter / 1000).floor();
      final m = (estimatedMeter % 1000).toStringAsFixed(0).padLeft(3, '0');
      return '$km+$m';
    }

    return nearest1.stationCode;
  }

  /// 从桩号字符串中解析总米数
  double? _parseTotalMeterFromStationCode(String stationCode) {
    try {
      // 格式如 "CK0+003" 或 "RK1+234"
      final parts = stationCode.split('+');
      if (parts.length != 2) return null;
      
      // 提取数字部分
      String kmPart = '';
      String mPart = '';
      
      // 提取公里部分（忽略前面的字母）
      for (int i = 0; i < parts[0].length; i++) {
        if (parts[0][i].contains(RegExp(r'[0-9]'))) {
          kmPart = parts[0].substring(i);
          break;
        }
      }
      
      mPart = parts[1];
      
      final km = double.tryParse(kmPart) ?? 0;
      final m = double.tryParse(mPart) ?? 0;
      
      return km * 1000 + m;
    } catch (e) {
      if (kDebugMode) print('解析桩号失败: $stationCode, 错误: $e');
      return null;
    }
  }

  /// 在两个桩号之间插值计算位置
  Map<String, double>? _interpolateLocation(
    Stake stake1,
    Stake stake2,
    double targetMeter,
  ) {
    final meter1 = stake1.totalMeter;
    final meter2 = stake2.totalMeter;
    
    if (meter1 == meter2) {
      return {
        'latitude': stake1.latitude,
        'longitude': stake1.longitude,
      };
    }
    
    final ratio = (targetMeter - meter1) / (meter2 - meter1);
    final lat = stake1.latitude + (stake2.latitude - stake1.latitude) * ratio;
    final lng = stake1.longitude + (stake2.longitude - stake1.longitude) * ratio;
    
    return {
      'latitude': lat,
      'longitude': lng,
    };
  }

  /// 根据桩号获取设施的经纬度
  Facility? _getFacilityWithStakeLocation(
    Facility facility,
    List<Stake> stakes,
  ) {
    // 1. 先尝试找到与设施桩号完全匹配的桩号
    Stake? matchingStake;
    for (var stake in stakes) {
      if (stake.stationCode == facility.stationCode) {
        matchingStake = stake;
        break;
      }
    }

    if (matchingStake != null) {
      // 找到完全匹配的桩号
      return Facility(
        id: facility.id,
        tunnelId: facility.tunnelId,
        routeId: facility.routeId,
        type: facility.type,
        name: facility.name,
        stationCode: facility.stationCode,
        latitude: matchingStake.latitude,
        longitude: matchingStake.longitude,
        remarks: facility.remarks,
        createdAt: facility.createdAt,
      );
    }

    // 2. 没有完全匹配的桩号，尝试从桩号字符串解析米数并插值计算位置
    final facilityMeter = _parseTotalMeterFromStationCode(facility.stationCode);
    if (facilityMeter == null) {
      if (kDebugMode) print('设施 ${facility.stationCode} 无法解析米数');
      return null;
    }

    // 对桩号按米数排序
    List<Stake> sortedStakes = List.from(stakes);
    sortedStakes.sort((a, b) => a.totalMeter.compareTo(b.totalMeter));
    
    if (sortedStakes.isEmpty) {
      if (kDebugMode) print('没有可用的桩号数据');
      return null;
    }

    // 找到设施米数所在的区间
    Stake? stakeBefore;
    Stake? stakeAfter;
    
    for (var stake in sortedStakes) {
      if (stake.totalMeter <= facilityMeter) {
        stakeBefore = stake;
      }
      if (stake.totalMeter >= facilityMeter && stakeAfter == null) {
        stakeAfter = stake;
      }
    }

    Map<String, double>? location;
    
    if (stakeBefore != null && stakeAfter != null) {
      // 在两个桩号之间，插值计算
      location = _interpolateLocation(stakeBefore, stakeAfter, facilityMeter);
    } else if (stakeBefore != null) {
      // 超出最后一个桩号，使用最后一个桩号的位置
      location = {
        'latitude': stakeBefore.latitude,
        'longitude': stakeBefore.longitude,
      };
    } else if (stakeAfter != null) {
      // 在第一个桩号之前，使用第一个桩号的位置
      location = {
        'latitude': stakeAfter.latitude,
        'longitude': stakeAfter.longitude,
      };
    }

    if (location == null) {
      if (kDebugMode) print('设施 ${facility.stationCode} 无法计算位置');
      return null;
    }

    // 返回带有计算出的经纬度的设施
    return Facility(
      id: facility.id,
      tunnelId: facility.tunnelId,
      routeId: facility.routeId,
      type: facility.type,
      name: facility.name,
      stationCode: facility.stationCode,
      latitude: location['latitude'],
      longitude: location['longitude'],
      remarks: facility.remarks,
      createdAt: facility.createdAt,
    );
  }

  /// 根据线路方向查找前方范围内的设施
  List<Facility> findNearbyFacilities(
    LocationData location,
    List<Facility> facilities,
    List<Stake> stakes,
    double range,
    double currentMeter,
  ) {
    if (location.latitude == null || location.longitude == null) {
      return [];
    }

    if (kDebugMode) {
      print('查找设施: 当前位置=$currentMeter, 范围=$range, 总设施数=${facilities.length}');
    }

    final result = <Facility>[];
    for (var facility in facilities) {
      // 通过桩号获取设施位置
      final facilityWithLocation = _getFacilityWithStakeLocation(facility, stakes);
      if (facilityWithLocation == null) {
        if (kDebugMode) print('设施 ${facility.stationCode} 无法获取位置');
        continue;
      }

      // 尝试找到设施对应的桩号，获取其总米数
      double? facilityMeter;
      Stake? facilityStake;
      for (var stake in stakes) {
        if (stake.stationCode == facility.stationCode) {
          facilityStake = stake;
          facilityMeter = stake.totalMeter;
          break;
        }
      }
      
      // 如果找不到对应的桩号，尝试从桩号字符串解析米数
      facilityMeter ??= _parseTotalMeterFromStationCode(facility.stationCode);
      
      if (facilityMeter == null) {
        if (kDebugMode) print('设施 ${facility.stationCode} 无法获取米数');
        continue;
      }

      // 计算设施相对于当前位置的距离（米）
      final distanceToFacility = facilityMeter - currentMeter;

      if (kDebugMode) {
        print('设施 ${facility.getTypeName()} ${facility.stationCode}: 桩号米数=$facilityMeter, 当前=$currentMeter, 距离=$distanceToFacility');
      }

      // 取前方及当前位置500米内的设施（包含当前位置）
      if (distanceToFacility >= 0 && distanceToFacility <= range) {
        result.add(facilityWithLocation.copyWith(distance: distanceToFacility));
        if (kDebugMode) print('  → 添加到列表');
      }
    }

    // 按距离排序
    result.sort((a, b) => (a.distance ?? double.infinity).compareTo(b.distance ?? double.infinity));
    if (kDebugMode) print('找到 ${result.length} 个前方设施');
    return result;
  }

  // 查找附近桩
  List<Stake> findNearbyStakes(
    LocationData location,
    List<Stake> stakes,
    double range,
  ) {
    if (location.latitude == null || location.longitude == null) {
      return [];
    }

    final result = <Stake>[];
    for (var stake in stakes) {
      final dist = calculateDistance(
        location.latitude!,
        location.longitude!,
        stake.latitude,
        stake.longitude,
      );
      if (dist <= range) {
        result.add(stake);
      }
    }

    return result;
  }

  // 释放资源
  void dispose() {
    _location?.destroy();
    _locationSubscription?.cancel();
  }

  double calculateBearing(double lat1, double lon1, double lat2, double lon2) {
    final startLat = lat1 * pi / 180;
    final startLng = lon1 * pi / 180;
    final endLat = lat2 * pi / 180;
    final endLng = lon2 * pi / 180;

    final dLng = endLng - startLng;
    final x = sin(dLng) * cos(endLat);
    final y = cos(startLat) * sin(endLat) - sin(startLat) * cos(endLat) * cos(dLng);
    final bearing = atan2(x, y) * 180 / pi;
    return (bearing + 360) % 360;
  }

  // 计算位置到某条线路的最近距离（单位：米）
  double calculateDistanceToRoute(
    LocationData location,
    List<dynamic> routeStakes,
  ) {
    if (routeStakes.isEmpty || location.latitude == null || location.longitude == null) {
      return double.infinity;
    }

    double minDistance = double.infinity;
    for (var stake in routeStakes) {
      final distance = calculateDistance(
        location.latitude!,
        location.longitude!,
        stake.latitude,
        stake.longitude,
      );
      if (distance < minDistance) {
        minDistance = distance;
      }
    }
    return minDistance;
  }
}
