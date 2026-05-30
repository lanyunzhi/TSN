import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:amap_flutter_map/amap_flutter_map.dart';
import 'package:amap_flutter_base/amap_flutter_base.dart';
import 'package:amap_flutter_location/amap_flutter_location.dart';
import 'package:amap_flutter_location/amap_location_option.dart';
import 'package:permission_handler/permission_handler.dart';
import '../providers/app_provider.dart';
import '../services/location_service.dart';
import '../config/app_config.dart';
import 'routes_screen.dart';
import '../models/route.dart' as TunnelRoute;
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, Marker> _markers = {};
  Map<String, Polyline> _polylines = {};
  bool _isLocating = false;
  AMapController? _mapController;
  LatLng? _initialCenter;
  double? _displayLat;
  double? _displayLng;
  final Map<String, BitmapDescriptor> _facilityIconCache = {};
  int _markerGeneration = 0;

  static const AMapApiKey amapApiKey = AMapApiKey(
    androidKey: AppConfig.amapAndroidKey,
    iosKey: AppConfig.amapIOSKey,
  );

  static const AMapPrivacyStatement amapPrivacyStatement =
      AMapPrivacyStatement(hasContains: true, hasShow: true, hasAgree: true);

  @override
  void initState() {
    super.initState();
    _loadData();
    _getInitialLocation();
  }

  Future<void> _loadData() async {
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    await appProvider.loadData();
  }

  Future<void> _getInitialLocation() async {
    final permissionStatus = await Permission.locationWhenInUse.request();
    if (!permissionStatus.isGranted) return;

    AMapFlutterLocation.updatePrivacyShow(true, true);
    AMapFlutterLocation.updatePrivacyAgree(true);
    AMapFlutterLocation.setApiKey(
      AppConfig.amapAndroidKey,
      AppConfig.amapIOSKey,
    );

    final locationPlugin = AMapFlutterLocation();
    final option = AMapLocationOption();
    option.onceLocation = true;
    option.needAddress = false;
    option.locationMode = AMapLocationMode.Hight_Accuracy;
    locationPlugin.setLocationOption(option);

    final completer = Completer<Map<String, Object>?>();
    StreamSubscription<Map<String, Object>>? subscription;

    subscription = locationPlugin.onLocationChanged().listen((result) {
      if (!completer.isCompleted) {
        completer.complete(result);
        subscription?.cancel();
      }
    });

    locationPlugin.startLocation();

    try {
      final result = await completer.future.timeout(
        const Duration(seconds: 8),
        onTimeout: () => null,
      );
      if (result != null &&
          result['latitude'] != null &&
          result['longitude'] != null) {
        final lat = result['latitude'] as double;
        final lng = result['longitude'] as double;
        if (mounted) {
          setState(() {
            _initialCenter = LatLng(lat, lng);
            _displayLat = lat;
            _displayLng = lng;
          });
        }
        _moveCameraToPosition(lat, lng);
      }
    } catch (_) {}

    locationPlugin.stopLocation();
    locationPlugin.destroy();
  }

  void _moveCameraToPosition(double lat, double lng) {
    if (_mapController != null) {
      _mapController!.moveCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: LatLng(lat, lng),
            zoom: 17,
            tilt: 45,
            bearing: 0,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('隧道养护定位'),
        actions: [
          Consumer<AppProvider>(
            builder: (context, appProvider, _) {
              return Row(
                children: [
                  if (appProvider.isAutoRouteMode)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.green,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.auto_mode, color: Colors.white, size: 16),
                          SizedBox(width: 4),
                          Text(
                            '自动',
                            style: TextStyle(color: Colors.white, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  IconButton(
                    icon: Icon(
                      appProvider.ttsEnabled ? Icons.volume_up : Icons.volume_off,
                      color: appProvider.ttsEnabled ? Colors.blue : Colors.grey,
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const SettingsScreen(autoExpandTts: true)),
                      );
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.route),
                    onPressed: () async {
                      final route = await Navigator.push<TunnelRoute.Route>(
                        context,
                        MaterialPageRoute(builder: (context) => const RoutesScreen()),
                      );
                      if (route != null && mounted) {
                        Provider.of<AppProvider>(context, listen: false).selectRoute(route);
                      }
                    },
                  ),
                ],
              );
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          Consumer<AppProvider>(
            builder: (context, appProvider, _) {
              return Column(
                children: [
                  RefreshIndicator(
                    onRefresh: () async {
                      await appProvider.loadData();
                    },
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: Column(
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            color: Colors.blue[50],
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            appProvider.selectedRoute != null
                                                ? '当前线路: ${appProvider.selectedRoute!.routeName}'
                                                : (appProvider.isAutoRouteMode
                                                    ? '自动匹配线路中...'
                                                    : '请先选择线路'),
                                            style: const TextStyle(
                                                fontWeight: FontWeight.bold),
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            children: [
                                              Icon(
                                                appProvider.isAutoRouteMode
                                                    ? Icons.auto_mode
                                                    : Icons.person,
                                                size: 14,
                                                color: appProvider.isAutoRouteMode
                                                    ? Colors.green
                                                    : Colors.grey,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                appProvider.isAutoRouteMode
                                                    ? '自动匹配模式'
                                                    : '手动选择模式',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: appProvider.isAutoRouteMode
                                                      ? Colors.green
                                                      : Colors.grey,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (appProvider.selectedRoute != null)
                                          Text(
                                            'GPS: ${appProvider.gpsSignalLevel}',
                                            style: TextStyle(
                                              color: _getGpsColor(
                                                  appProvider.gpsSignalLevel),
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                            ),
                                          ),
                                        const SizedBox(width: 4),
                                        Transform.scale(
                                          scale: 0.8,
                                          child: Switch(
                                            value: appProvider.isAutoRouteMode,
                                            onChanged: (value) {
                                              Provider.of<AppProvider>(context, listen: false)
                                                  .setAutoRouteMode(value);
                                            },
                                            activeColor: Colors.green,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      '当前桩号: ${appProvider.currentStation}',
                                      style: const TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.red,
                                      ),
                                    ),
                                    Text(
                                      '精度: ${appProvider.currentAccuracy.toStringAsFixed(0)}m',
                                      style: const TextStyle(
                                          color: Colors.grey),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      _buildLatLngText(appProvider),
                                      style: const TextStyle(fontSize: 13),
                                    ),
                                    Text(
                                      '定位状态: ${_isLocating ? '定位中' : '已停止'}',
                                      style: TextStyle(
                                        color: _isLocating
                                            ? Colors.green
                                            : Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: AMapWidget(
                      apiKey: amapApiKey,
                      privacyStatement: amapPrivacyStatement,
                      onMapCreated: (controller) {
                        _mapController = controller;
                        if (_initialCenter != null) {
                          _moveCameraToPosition(
                            _initialCenter!.latitude,
                            _initialCenter!.longitude,
                          );
                        }
                      },
                      markers: Set<Marker>.of(_markers.values),
                      polylines: Set<Polyline>.of(_polylines.values),
                      myLocationStyleOptions:
                          MyLocationStyleOptions(true),
                      initialCameraPosition: CameraPosition(
                        target: _initialCenter ??
                            (appProvider.currentLocation != null &&
                                    appProvider.currentLocation!.latitude !=
                                        null &&
                                    appProvider.currentLocation!.longitude !=
                                        null
                                ? LatLng(
                                    appProvider.currentLocation!.latitude!,
                                    appProvider.currentLocation!.longitude!,
                                  )
                                : const LatLng(
                                    39.909187, 116.397451)),
                        zoom: 17,
                        tilt: 45,
                        bearing: 0,
                      ),
                      mapType: MapType.normal,
                      buildingsEnabled: true,
                    ),
                  ),
                ],
              );
            },
          ),
          Consumer<AppProvider>(
            builder: (context, appProvider, _) {
              if (kDebugMode) {
                print('侧边栏刷新: nearbyFacilities.length=${appProvider.nearbyFacilities.length}');
              }
              // 始终显示侧边栏，高度随内容自动调整
              return Positioned(
                right: 8,
                top: MediaQuery.of(context).padding.top +
                    kToolbarHeight +
                    100,
                child: Material(
                  elevation: 6,
                  borderRadius: BorderRadius.circular(8),
                  color: Colors.transparent,
                  child: _buildFacilitySideList(appProvider),
                ),
              );
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _toggleLocation,
        child: Icon(_isLocating ? Icons.pause : Icons.play_arrow),
      ),
    );
  }

  Future<void> _toggleLocation() async {
    final appProvider = Provider.of<AppProvider>(context, listen: false);

    // 只有在手动模式下才要求选择线路
    if (appProvider.selectedRoute == null && !appProvider.isAutoRouteMode) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('请先选择线路')),
        );
      }
      return;
    }

    if (_isLocating) {
      await LocationService.instance.stopLocation();
      appProvider.clearAnnouncedHistory();
      if (mounted) {
        setState(() {
          _isLocating = false;
        });
      }
    } else {
      final permissionStatus = await Permission.locationWhenInUse.request();
      if (!permissionStatus.isGranted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('需要定位权限才能使用此功能')),
          );
        }
        return;
      }

      appProvider.clearAnnouncedHistory();
      if (mounted) {
        setState(() {
          _isLocating = true;
        });
      }
      await LocationService.instance.startLocation((location) {
        appProvider.updateLocation(location);
        _updateMarkers(appProvider);
        _animateCameraToLocation(location);
      });
    }
  }

  void _animateCameraToLocation(LocationData location) {
    if (_mapController != null &&
        location.latitude != null &&
        location.longitude != null) {
      final appProvider = Provider.of<AppProvider>(context, listen: false);
      final isMoving =
          location.speed != null && location.speed! > 1.0;
      final bearing = isMoving
          ? (location.course ?? appProvider.routeBearing ?? 0)
          : (appProvider.routeBearing ?? location.course ?? 0);

      final cameraUpdate = CameraUpdate.newCameraPosition(
        CameraPosition(
          target: LatLng(location.latitude!, location.longitude!),
          zoom: 19,
          tilt: 55,
          bearing: bearing,
        ),
      );
      _mapController!.moveCamera(cameraUpdate);
    }
  }

  void _updateMarkers(AppProvider appProvider) async {
    final generation = ++_markerGeneration;
    final newMarkers = <String, Marker>{};
    final newPolylines = <String, Polyline>{};

    if (appProvider.currentLocation != null &&
        appProvider.currentLocation!.latitude != null &&
        appProvider.currentLocation!.longitude != null) {
      final marker = Marker(
        position: LatLng(
          appProvider.currentLocation!.latitude!,
          appProvider.currentLocation!.longitude!,
        ),
        infoWindow: InfoWindow(
          title: '当前位置',
          snippet: appProvider.currentStation,
        ),
        icon: BitmapDescriptor.defaultMarker,
      );
      newMarkers['current'] = marker;
    }

    for (int i = 0; i < appProvider.nearbyStakes.length; i++) {
      final stake = appProvider.nearbyStakes[i];
      final marker = Marker(
        position: LatLng(stake.latitude, stake.longitude),
        infoWindow: InfoWindow(
          title: stake.stakeName ?? '百米桩',
          snippet: stake.stationCode,
        ),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueYellow),
      );
      newMarkers['stake_$i'] = marker;
    }

    for (int i = 0; i < appProvider.nearbyFacilities.length; i++) {
      final facility = appProvider.nearbyFacilities[i];
      if (facility.latitude == null || facility.longitude == null) continue;

      if (generation != _markerGeneration) return;

      final label =
          '${_getFacilityTypeName(facility.type)}${facility.stationCode ?? ""}';
      final color = _getFacilityColor(facility.type);

      BitmapDescriptor icon;
      try {
        icon = await _getOrCreateLabelIcon(label, color);
      } catch (_) {
        icon = _getFallbackIcon(facility.type);
      }

      if (generation != _markerGeneration) return;

      final marker = Marker(
        position: LatLng(facility.latitude!, facility.longitude!),
        infoWindow: InfoWindow(
          title: facility.getTypeName(),
          snippet:
              '${facility.stationCode} - ${facility.distance?.toStringAsFixed(0)}米',
        ),
        icon: icon,
      );
      newMarkers['facility_$i'] = marker;
    }

    if (appProvider.nearbyStakes.length >= 2) {
      final lines = _buildLaneLines(appProvider.nearbyStakes);
      newPolylines.addAll(lines);
    }

    if (mounted && generation == _markerGeneration) {
      setState(() {
        _markers = newMarkers;
        _polylines = newPolylines;
      });
    }
  }

  Map<String, Polyline> _buildLaneLines(List<dynamic> stakes) {
    final result = <String, Polyline>{};
    if (stakes.length < 2) return result;

    final List<LatLng> points = [];
    for (var stake in stakes) {
      points.add(LatLng(stake.latitude, stake.longitude));
    }

    if (points.length >= 2) {
      result['main_lane'] = Polyline(
        points: points,
        color: Colors.white,
        width: 8,
      );
      result['left_lane'] = Polyline(
        points: _offsetPoints(points, 0.00005, true),
        color: Colors.yellow,
        width: 3,
      );
      result['right_lane'] = Polyline(
        points: _offsetPoints(points, -0.00005, false),
        color: Colors.yellow,
        width: 3,
      );
    }
    return result;
  }

  Color _getFacilityColor(String type) {
    switch (type) {
      case 'camera':
        return const Color(0xFFE53935);
      case 'infoBoard':
        return const Color(0xFFFB8C00);
      case 'fireBox':
        return const Color(0xFF00ACC1);
      case 'fan':
        return const Color(0xFF8E24AA);
      case 'light':
        return const Color(0xFF1E88E5);
      case 'phone':
        return const Color(0xFF43A047);
      case 'escape':
        return const Color(0xFF6D4C41);
      default:
        return const Color(0xFF757575);
    }
  }

  String _getFacilityTypeName(String type) {
    switch (type) {
      case 'camera':
        return '摄像头';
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
        return type;
    }
  }

  BitmapDescriptor _getFallbackIcon(String type) {
    switch (type) {
      case 'camera':
        return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed);
      case 'infoBoard':
        return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange);
      case 'fireBox':
        return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueCyan);
      case 'fan':
        return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueMagenta);
      case 'light':
        return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue);
      case 'phone':
        return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen);
      case 'escape':
        return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueViolet);
      default:
        return BitmapDescriptor.defaultMarker;
    }
  }

  Color _getGpsColor(String level) {
    switch (level) {
      case '强':
        return Colors.green;
      case '良好':
        return Colors.lightGreen;
      case '一般':
        return Colors.orange;
      case '弱':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Future<BitmapDescriptor> _getOrCreateLabelIcon(
      String fullLabel, Color bgColor) async {
    final type = _getFacilityTypeFromLabel(fullLabel);
    final key = type;
    if (_facilityIconCache.containsKey(key)) {
      return _facilityIconCache[key]!;
    }

    final assetName = 'assets/icons/$type.png';
    final byteData = await rootBundle.load(assetName);
    final icon = BitmapDescriptor.fromBytes(byteData.buffer.asUint8List());
    _facilityIconCache[key] = icon;
    return icon;
  }

  String _getFacilityTypeFromLabel(String fullLabel) {
    if (fullLabel.startsWith('摄像头')) return 'camera';
    if (fullLabel.startsWith('情报板')) return 'infoBoard';
    if (fullLabel.startsWith('消防箱')) return 'fireBox';
    if (fullLabel.startsWith('风机')) return 'fan';
    if (fullLabel.startsWith('灯具')) return 'light';
    if (fullLabel.startsWith('紧急电话')) return 'phone';
    if (fullLabel.startsWith('逃生')) return 'escape';
    return 'camera';
  }

  List<LatLng> _offsetPoints(List<LatLng> points, double offset, bool isLeft) {
    if (points.length < 2) return points;

    final result = <LatLng>[];
    for (int i = 0; i < points.length; i++) {
      double lateralOffset = offset;

      if (i < points.length - 1) {
        final current = points[i];
        final next = points[i + 1];
        final bearing = _calculateBearing(current, next);
        lateralOffset = offset * (isLeft ? 1 : -1);
        final offsetLat = lateralOffset * cos(bearing * pi / 180);
        final offsetLng = lateralOffset * sin(bearing * pi / 180) / cos(current.latitude * pi / 180);
        result.add(LatLng(current.latitude + offsetLat, current.longitude + offsetLng));
      } else {
        final prev = points[i - 1];
        final current = points[i];
        final bearing = _calculateBearing(prev, current);
        lateralOffset = offset * (isLeft ? 1 : -1);
        final offsetLat = lateralOffset * cos(bearing * pi / 180);
        final offsetLng = lateralOffset * sin(bearing * pi / 180) / cos(current.latitude * pi / 180);
        result.add(LatLng(current.latitude + offsetLat, current.longitude + offsetLng));
      }
    }
    return result;
  }

  double _calculateBearing(LatLng start, LatLng end) {
    final startLat = start.latitude * pi / 180;
    final startLng = start.longitude * pi / 180;
    final endLat = end.latitude * pi / 180;
    final endLng = end.longitude * pi / 180;

    final dLng = endLng - startLng;
    final x = sin(dLng) * cos(endLat);
    final y = cos(startLat) * sin(endLat) - sin(startLat) * cos(endLat) * cos(dLng);
    final bearing = atan2(x, y) * 180 / pi;
    return (bearing + 360) % 360;
  }

  String _buildLatLngText(AppProvider appProvider) {
    final lat = appProvider.currentLocation?.latitude ?? _displayLat;
    final lng = appProvider.currentLocation?.longitude ?? _displayLng;
    if (lat != null && lng != null) {
      return '经度: ${lng.toStringAsFixed(6)}  纬度: ${lat.toStringAsFixed(6)}';
    }
    return '经度: --  纬度: --';
  }

  Widget _buildFacilitySideList(AppProvider appProvider) {
    final hasFacilities = appProvider.nearbyFacilities.isNotEmpty;
    final displayFacilities = appProvider.nearbyFacilities;
    return Container(
      width: 130,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.65),
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF1565C0).withOpacity(0.75),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
            ),
            child: Row(
              children: [
                const Icon(Icons.location_on, color: Colors.white, size: 16),
                const SizedBox(width: 4),
                Text(
                  '前方设施(${displayFacilities.length})',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          if (hasFacilities)
            Container(
              constraints: const BoxConstraints(maxHeight: 500),
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 4),
                shrinkWrap: true,
                itemCount: displayFacilities.length,
                itemBuilder: (context, index) {
                  final f = displayFacilities[index];
                  return _buildFacilityItem(f, index);
                },
              ),
            )
          else
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                '等待定位...',
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFacilityItem(dynamic facility, int index) {
    final color = _getFacilityColor(facility.type);
    final typeName = _getFacilityTypeName(facility.type);
    final stationCode = facility.stationCode ?? '';
    final distance = facility.distance?.toStringAsFixed(0) ?? '--';

    return GestureDetector(
      onTap: () => _locateToFacility(facility),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: Colors.grey.withOpacity(0.2)),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 10,
              height: 10,
              margin: const EdgeInsets.only(top: 3, right: 6),
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.5),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    typeName,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  Text(
                    stationCode,
                    style: const TextStyle(fontSize: 11, color: Colors.black87),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Text(
              '${distance}m',
              style: const TextStyle(
                fontSize: 11,
                color: Colors.red,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _locateToFacility(dynamic facility) {
    if (_mapController != null &&
        facility.latitude != null &&
        facility.longitude != null) {
      _mapController!.moveCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: LatLng(facility.latitude!, facility.longitude!),
            zoom: 20,
            tilt: 45,
            bearing: 0,
          ),
        ),
      );
    }
  }
}
