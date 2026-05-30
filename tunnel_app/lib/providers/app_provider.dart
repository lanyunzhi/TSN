import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/tunnel.dart';
import '../models/route.dart' as TunnelRoute;
import '../models/stake.dart';
import '../models/facility.dart';
import '../services/database_service.dart';
import '../services/location_service.dart';
import '../services/tts_service.dart';
import '../config/app_config.dart';

class AppProvider extends ChangeNotifier {
  List<Tunnel> _tunnels = [];
  List<TunnelRoute.Route> _routes = [];
  List<Stake> _stakes = [];
  List<Facility> _facilities = [];
  TunnelRoute.Route? _selectedRoute;
  bool _isLoading = false;
  bool _isAutoRouteMode = true; // 是否自动匹配线路模式

  // 语音播报配置
  bool _ttsEnabled = true;
  bool _ttsAnnounceStake = true;
  bool _ttsAnnounceFacility = true;
  int _ttsAnnounceDistance = AppConfig.defaultAnnounceDistance;
  double _ttsVolume = 1.0;
  final Set<String> _announcedStakes = {}; // 已播报的桩号
  final Set<String> _announcedFacilities = {}; // 已播报的设施

  LocationData? _currentLocation;
  String _currentStation = '--';
  double _currentAccuracy = 0;
  String _currentDirection = '--';
  int _gpsSatellites = 0;
  String _gpsSignalLevel = '--';
  List<Stake> _nearbyStakes = [];
  List<Facility> _nearbyFacilities = [];
  double? _routeBearing;

  List<Tunnel> get tunnels => _tunnels;
  List<TunnelRoute.Route> get routes => _routes;
  List<Stake> get stakes => _stakes;
  List<Facility> get facilities => _facilities;
  TunnelRoute.Route? get selectedRoute => _selectedRoute;
  bool get isLoading => _isLoading;
  bool get isAutoRouteMode => _isAutoRouteMode;
  LocationData? get currentLocation => _currentLocation;
  String get currentStation => _currentStation;
  double get currentAccuracy => _currentAccuracy;
  String get currentDirection => _currentDirection;
  int get gpsSatellites => _gpsSatellites;
  String get gpsSignalLevel => _gpsSignalLevel;
  List<Stake> get nearbyStakes => _nearbyStakes;
  List<Facility> get nearbyFacilities => _nearbyFacilities;
  double? get routeBearing => _routeBearing;

  // 语音播报相关getter
  bool get ttsEnabled => _ttsEnabled;
  bool get ttsAnnounceStake => _ttsAnnounceStake;
  bool get ttsAnnounceFacility => _ttsAnnounceFacility;
  int get ttsAnnounceDistance => _ttsAnnounceDistance;
  double get ttsVolume => _ttsVolume;

  Future<void> loadData() async {
    _isLoading = true;
    notifyListeners();

    try {
      _tunnels = await DatabaseService.instance.getAllTunnels();
      _routes = await DatabaseService.instance.getAllRoutes();
      _stakes = await DatabaseService.instance.getAllStakes();
      _facilities = await DatabaseService.instance.getAllFacilities();
      await _loadTtsSettings();
    } catch (e) {
      if (kDebugMode) {
        print('加载数据失败: $e');
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadTtsSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _ttsEnabled = prefs.getBool('tts_enabled') ?? true;
    _ttsAnnounceStake = prefs.getBool('tts_announce_stake') ?? true;
    _ttsAnnounceFacility = prefs.getBool('tts_announce_facility') ?? true;
    _ttsAnnounceDistance = prefs.getInt('tts_announce_distance') ?? AppConfig.defaultAnnounceDistance;
    _ttsVolume = prefs.getDouble('tts_volume') ?? 1.0;
  }

  Future<void> _saveTtsSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('tts_enabled', _ttsEnabled);
    await prefs.setBool('tts_announce_stake', _ttsAnnounceStake);
    await prefs.setBool('tts_announce_facility', _ttsAnnounceFacility);
    await prefs.setInt('tts_announce_distance', _ttsAnnounceDistance);
    await prefs.setDouble('tts_volume', _ttsVolume);
  }

  Future<void> setTtsEnabled(bool value) async {
    _ttsEnabled = value;
    await _saveTtsSettings();
    notifyListeners();
  }

  Future<void> setTtsAnnounceStake(bool value) async {
    _ttsAnnounceStake = value;
    await _saveTtsSettings();
    notifyListeners();
  }

  Future<void> setTtsAnnounceFacility(bool value) async {
    _ttsAnnounceFacility = value;
    await _saveTtsSettings();
    notifyListeners();
  }

  Future<void> setTtsAnnounceDistance(int value) async {
    _ttsAnnounceDistance = value;
    await _saveTtsSettings();
    notifyListeners();
  }

  Future<void> setTtsVolume(double value) async {
    _ttsVolume = value;
    await TtsService.instance.setVolume(value);
    await _saveTtsSettings();
    notifyListeners();
  }

  void clearAnnouncedHistory() {
    _announcedStakes.clear();
    _announcedFacilities.clear();
  }

  Future<void> handleAnnouncement() async {
    if (!_ttsEnabled || _currentLocation == null || _selectedRoute == null) {
      return;
    }

    await TtsService.instance.init();
    await TtsService.instance.setVolume(_ttsVolume);

    List<String> announcements = [];

    // 播报百米桩号
    if (_ttsAnnounceStake) {
      final routeStakes = _stakes.where((s) => s.routeId == _selectedRoute!.id).toList();
      for (var stake in routeStakes) {
        final distance = LocationService.instance.calculateDistance(
          _currentLocation!.latitude!,
          _currentLocation!.longitude!,
          stake.latitude,
          stake.longitude,
        );

        if (distance <= _ttsAnnounceDistance && !_announcedStakes.contains(stake.id)) {
          announcements.add('当前桩号 ${stake.stationCode}');
          _announcedStakes.add(stake.id);
          break; // 只播报最近的一个桩号
        }
      }
    }

    // 播报周边设施
    if (_ttsAnnounceFacility && _nearbyFacilities.isNotEmpty) {
      List<String> facilityAnnouncements = [];
      for (var facility in _nearbyFacilities) {
        if (facility.distance != null &&
            facility.distance! <= _ttsAnnounceDistance &&
            !_announcedFacilities.contains(facility.id)) {
          facilityAnnouncements.add('前方${facility.distance!.toStringAsFixed(0)}米有${facility.getTypeName()}');
          _announcedFacilities.add(facility.id);
        }
      }
      if (facilityAnnouncements.isNotEmpty) {
        announcements.add(facilityAnnouncements.join('，'));
      }
    }

    // 合并并播报
    if (announcements.isNotEmpty) {
      final announcement = announcements.join('，');
      if (kDebugMode) {
        print('播报内容: $announcement');
      }
      await TtsService.instance.speak(announcement);
    }
  }

  void selectRoute(TunnelRoute.Route route) {
    _selectedRoute = route;
    _isAutoRouteMode = false; // 手动选择后，关闭自动匹配
    _calculateRouteBearing();
    clearAnnouncedHistory(); // 切换线路时清除播报历史
    notifyListeners();
  }

  // 设置自动匹配线路模式
  void setAutoRouteMode(bool isAuto) {
    _isAutoRouteMode = isAuto;
    notifyListeners();
  }

  // 自动匹配当前位置最近的线路
  void autoMatchRoute(LocationData location) {
    if (!_isAutoRouteMode) return;

    TunnelRoute.Route? bestRoute;
    double bestDistance = double.infinity;

    // 遍历所有线路，找到距离最近的
    for (var route in _routes) {
      final routeStakes = _stakes.where((s) => s.routeId == route.id).toList();
      if (routeStakes.isEmpty) continue;

      final distance = LocationService.instance.calculateDistanceToRoute(
        location,
        routeStakes,
      );

      if (distance < bestDistance && distance <= AppConfig.autoMatchRouteRange) {
        bestDistance = distance;
        bestRoute = route;
      }
    }

    // 如果找到了更合适的线路，自动切换
    if (bestRoute != null && bestRoute.id != _selectedRoute?.id) {
      _selectedRoute = bestRoute;
      _calculateRouteBearing();
      if (kDebugMode) {
        print('自动切换到线路: ${bestRoute.routeName}, 距离: $bestDistance米');
      }
      notifyListeners();
    }
  }

  void _calculateRouteBearing() {
    if (_selectedRoute == null) {
      _routeBearing = null;
      return;
    }
    final routeStakes =
        _stakes.where((s) => s.routeId == _selectedRoute!.id).toList();
    if (routeStakes.length < 2) {
      _routeBearing = null;
      return;
    }
    routeStakes.sort((a, b) => a.totalMeter.compareTo(b.totalMeter));
    final first = routeStakes.first;
    final last = routeStakes.last;
    _routeBearing = LocationService.instance
        .calculateBearing(first.latitude, first.longitude, last.latitude, last.longitude);
  }

  void updateLocation(LocationData location) {
    _currentLocation = location;
    _currentAccuracy = location.accuracy ?? 0;
    _currentDirection = location.course?.toStringAsFixed(0) ?? '--';
    _gpsSatellites = location.satellites ?? 0;
    _gpsSignalLevel = _calculateGpsSignalLevel(_gpsSatellites, location.accuracy);

    // 自动匹配线路
    autoMatchRoute(location);

    // 查找前方设施
    if (_selectedRoute != null) {
      final routeStakes =
          _stakes.where((s) => s.routeId == _selectedRoute!.id).toList();
      final station = LocationService.instance.calculateStation(
          location, routeStakes, _selectedRoute!);
      _currentStation = station;

      // 计算当前位置在路线上的总米数
      final currentMeter = _calculateCurrentMeter(location, routeStakes);

      // 获取当前线路的设施
      final routeFacilities =
          _facilities.where((f) => f.routeId == _selectedRoute!.id).toList();

      // 查找前方500米内的设施
      _nearbyFacilities = LocationService.instance.findNearbyFacilities(
        location,
        routeFacilities,
        routeStakes,
        AppConfig.nearbyFacilityRange.toDouble(),
        currentMeter,
      );

      _nearbyStakes = LocationService.instance.findNearbyStakes(
        location,
        routeStakes,
        AppConfig.nearbyStakeRange.toDouble(),
      );
    } else {
      // 没有选择线路，清空附近设施
      _nearbyFacilities = [];
      _nearbyStakes = [];
    }
    
    if (kDebugMode) {
      print('找到 ${_nearbyFacilities.length} 个附近设施');
      for (var f in _nearbyFacilities) {
        print('  - ${f.getTypeName()} ${f.stationCode}, 距离: ${f.distance?.toStringAsFixed(0)}米');
      }
    }

    notifyListeners();

    // 处理语音播报
    handleAnnouncement();
  }

  /// 计算当前位置在路线上的总米数
  double _calculateCurrentMeter(LocationData location, List<Stake> stakes) {
    if (stakes.isEmpty || location.latitude == null || location.longitude == null) {
      if (kDebugMode) print('计算当前米数: 无桩号或无定位');
      return 0;
    }

    double minDistance = double.infinity;
    double nearestMeter = 0;
    String? nearestStakeCode;

    // 找到最近的桩号
    for (var stake in stakes) {
      final distance = LocationService.instance.calculateDistance(
        location.latitude!,
        location.longitude!,
        stake.latitude,
        stake.longitude,
      );
      if (distance < minDistance) {
        minDistance = distance;
        nearestMeter = stake.totalMeter;
        nearestStakeCode = stake.stationCode;
      }
    }

    if (kDebugMode) {
      print('计算当前米数: 最近桩号=$nearestStakeCode, 米数=$nearestMeter, 距离=$minDistance');
    }

    return nearestMeter;
  }

  String _calculateGpsSignalLevel(int satellites, double? accuracy) {
    // 优先使用卫星数量判断
    if (satellites > 0) {
      if (satellites <= 4) return '弱';
      if (satellites <= 8) return '一般';
      if (satellites <= 12) return '良好';
      return '强';
    }
    
    // 如果没有卫星数量信息，使用定位精度判断
    if (accuracy != null && accuracy > 0) {
      if (accuracy <= 10) return '强';
      if (accuracy <= 30) return '良好';
      if (accuracy <= 100) return '一般';
      return '弱';
    }
    
    // 都没有的话返回默认值
    return '无信号';
  }
}
