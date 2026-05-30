import 'dart:async';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/facility.dart';
import '../models/facility_type.dart';
import '../models/stake.dart';
import '../services/database_service.dart';
import '../services/location_service.dart';
import 'package:amap_flutter_location/amap_flutter_location.dart';
import 'package:amap_flutter_location/amap_location_option.dart';
import 'package:flutter/foundation.dart';

class FacilitiesScreen extends StatefulWidget {
  const FacilitiesScreen({super.key});

  @override
  State<FacilitiesScreen> createState() => _FacilitiesScreenState();
}

class _FacilitiesScreenState extends State<FacilitiesScreen> {
  List<Facility> _facilities = [];
  List<FacilityType> _facilityTypes = [];
  List<Stake> _stakes = [];
  Map<String, String> _typeNameMap = {};
  Map<String, double> _facilityDistances = {};
  String? _selectedType;
  bool _isLoading = true;
  LocationData? _currentLocation;
  AMapFlutterLocation? _locationPlugin;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _locationPlugin?.destroy();
    super.dispose();
  }

  Future<LocationData?> _getCurrentLocation() async {
    // 先销毁之前的定位插件实例
    _locationPlugin?.destroy();
    _locationPlugin = null;

    // 检查权限
    final permissionStatus = await Permission.locationWhenInUse.request();
    if (!permissionStatus.isGranted) {
      if (kDebugMode) {
        print('定位权限被拒绝');
      }
      return null;
    }

    // 获取定位
    _locationPlugin = AMapFlutterLocation();
    AMapLocationOption locationOption = AMapLocationOption();
    locationOption.onceLocation = true;
    locationOption.needAddress = false;
    locationOption.locationMode = AMapLocationMode.Hight_Accuracy;
    _locationPlugin!.setLocationOption(locationOption);

    final completer = Completer<LocationData?>();
    StreamSubscription<Map<String, Object>>? subscription;
    
    subscription = _locationPlugin!.onLocationChanged().listen((result) {
      if (kDebugMode) {
        print('收到定位结果: $result');
      }
      subscription?.cancel();
      completer.complete(LocationData.fromMap(result));
    });

    _locationPlugin!.startLocation();

    // 超时处理
    return completer.future.timeout(
      const Duration(seconds: 10),
      onTimeout: () {
        if (kDebugMode) {
          print('定位超时');
        }
        subscription?.cancel();
        return null;
      },
    );
  }

  double? _calculateFacilityDistance(Facility facility) {
    if (_currentLocation == null || _currentLocation!.latitude == null || _currentLocation!.longitude == null) {
      return null;
    }

    // 先尝试直接使用设施的经纬度
    if (facility.latitude != null && facility.longitude != null) {
      return LocationService.instance.calculateDistance(
        _currentLocation!.latitude!,
        _currentLocation!.longitude!,
        facility.latitude!,
        facility.longitude!,
      );
    }

    // 如果设施没有经纬度，通过桩号查找
    if (facility.stationCode != null) {
      // 先找完全匹配的桩号
      Stake? matchingStake;
      for (var stake in _stakes) {
        if (stake.stationCode == facility.stationCode) {
          matchingStake = stake;
          break;
        }
      }

      if (matchingStake != null) {
        return LocationService.instance.calculateDistance(
          _currentLocation!.latitude!,
          _currentLocation!.longitude!,
          matchingStake.latitude,
          matchingStake.longitude,
        );
      }
    }

    return null;
  }

  String _formatDistance(double distance) {
    if (distance < 1000) {
      // 小于1公里，只显示米
      return '${distance.toStringAsFixed(0)}米';
    } else {
      // 大于等于1公里，显示公里+米
      final km = (distance / 1000).floor();
      final m = (distance % 1000).round();
      if (m == 0) {
        return '${km}公里';
      }
      return '${km}公里${m}米';
    }
  }

  Future<void> _loadData() async {
    if (kDebugMode) {
      print('开始加载设施列表数据...');
    }
    
    // 先获取当前位置
    _currentLocation = await _getCurrentLocation();
    
    if (kDebugMode) {
      if (_currentLocation != null) {
        print('获取到位置: lat=${_currentLocation!.latitude}, lng=${_currentLocation!.longitude}');
      } else {
        print('未能获取到位置');
      }
    }

    List<Facility> facilities;
    if (_selectedType == null || _selectedType == 'all') {
      facilities = await DatabaseService.instance.getAllFacilities();
    } else {
      facilities = await DatabaseService.instance.getFacilitiesByType(_selectedType!);
    }
    final types = await DatabaseService.instance.getAllFacilityTypes();
    final stakes = await DatabaseService.instance.getAllStakes();
    final typeMap = <String, String>{};
    for (var t in types) {
      typeMap[t.id] = t.name;
    }
    
    if (kDebugMode) {
      print('加载到 ${facilities.length} 个设施, ${stakes.length} 个桩号');
    }

    // 计算设施距离
    final distances = <String, double>{};
    setState(() {
      _stakes = stakes; // 先保存桩号数据供计算使用
    });
    
    if (_currentLocation != null) {
      for (var facility in facilities) {
        final distance = _calculateFacilityDistance(facility);
        if (distance != null) {
          distances[facility.id] = distance;
          if (kDebugMode) {
            print('设施 ${facility.stationCode} 距离: $distance 米');
          }
        }
      }
    }

    // 按设施名称和桩号排序
    facilities.sort((a, b) {
      final nameA = typeMap[a.type] ?? a.type;
      final nameB = typeMap[b.type] ?? b.type;
      
      // 先按设施名称排序
      if (nameA != nameB) {
        return nameA.compareTo(nameB);
      }
      
      // 再按桩号排序
      return (a.stationCode ?? '').compareTo(b.stationCode ?? '');
    });

    if (mounted) {
      setState(() {
        _facilities = facilities;
        _facilityTypes = types;
        _typeNameMap = typeMap;
        _facilityDistances = distances;
        _isLoading = false;
      });
      if (kDebugMode) {
        print('设施列表加载完成，计算了 ${distances.length} 个设施的距离');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('设施列表'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              setState(() {
                _selectedType = value == 'all' ? null : value;
              });
              _loadData();
            },
            itemBuilder: (context) {
              final items = <PopupMenuItem<String>>[
                const PopupMenuItem(value: 'all', child: Text('全部')),
              ];
              for (var ft in _facilityTypes) {
                items.add(PopupMenuItem(value: ft.id, child: Text(ft.name)));
              }
              return items;
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _facilities.isEmpty
              ? const Center(child: Text('暂无设施数据'))
              : RefreshIndicator(
                  onRefresh: _loadData,
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: _facilities.length,
                    itemBuilder: (context, index) {
                      final facility = _facilities[index];
                      final distance = _facilityDistances[facility.id];
                      return ListTile(
                        leading: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: Colors.blue,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Center(
                            child: Text(
                              '${index + 1}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                        title: Text(
                            '${facility.getTypeName(_typeNameMap)} ${facility.stationCode}'),
                        trailing: distance != null
                            ? Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.blue.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  _formatDistance(distance),
                                  style: const TextStyle(
                                    color: Colors.blue,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              )
                            : _currentLocation == null
                                ? Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.grey.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Text(
                                      '下拉刷新',
                                      style: TextStyle(
                                        color: Colors.grey,
                                        fontSize: 10,
                                      ),
                                    ),
                                  )
                                : null,
                      );
                    },
                  ),
                ),
    );
  }
}
