import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/tunnel.dart';
import '../models/route.dart';
import '../models/stake.dart';
import '../models/facility.dart';
import '../models/facility_type.dart';
import 'database_service.dart';
import '../config/app_config.dart';

class SyncService {
  static final SyncService instance = SyncService._init();
  static const String _keyServerUrl = 'serverUrl';
  static const String _keyLastSyncTime = 'lastSyncTime';
  static const String defaultServerUrl = 'http://120.76.244.173:90';

  SyncService._init();

  String getServerUrl() {
    return defaultServerUrl;
  }

  Future<String?> getServerUrlAsync() async {
    return defaultServerUrl;
  }

  Future<void> setServerUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyServerUrl, url);
  }

  Future<DateTime?> getLastSyncTime() async {
    final prefs = await SharedPreferences.getInstance();
    final timestamp = prefs.getInt(_keyLastSyncTime);
    if (timestamp != null) {
      return DateTime.fromMillisecondsSinceEpoch(timestamp);
    }
    return null;
  }

  Future<void> setLastSyncTime(DateTime time) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyLastSyncTime, time.millisecondsSinceEpoch);
  }

  // 下载并同步数据
  Future<bool> syncData() async {
    try {
      final serverUrl = getServerUrl();
      final serverUrlClean = serverUrl.endsWith('/') ? serverUrl.substring(0, serverUrl.length - 1) : serverUrl;

      // 下载数据
      final futures = <Future<dynamic>>[
        _downloadData('$serverUrlClean/data/tunnels.json'),
        _downloadData('$serverUrlClean/data/routes.json'),
        _downloadData('$serverUrlClean/data/stakes.json'),
        _downloadData('$serverUrlClean/data/facilities.json'),
        _downloadData('$serverUrlClean/data/facilityTypes.json'),
      ];

      final results = await Future.wait(futures);

      // 解析数据
      final tunnels = (results[0] as List).map((e) => Tunnel.fromMap(e)).toList();
      final routes = (results[1] as List).map((e) => Route.fromMap(e)).toList();
      final stakes = (results[2] as List).map((e) => Stake.fromMap(e)).toList();
      final facilities = (results[3] as List).map((e) => Facility.fromMap(e)).toList();
      final facilityTypes = (results[4] as List).map((e) => FacilityType.fromMap(e)).toList();

      // 保存到数据库
      await DatabaseService.instance.clearAndImportData(
        tunnels: tunnels,
        routes: routes,
        stakes: stakes,
        facilities: facilities,
        facilityTypes: facilityTypes,
      );

      // 更新最后同步时间
      await setLastSyncTime(DateTime.now());

      return true;
    } catch (e) {
      throw Exception('同步失败: $e');
    }
  }

  Future<List<dynamic>> _downloadData(String url) async {
    try {
      final response = await http.get(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
      ).timeout(Duration(milliseconds: AppConfig.httpTimeout));

      if (response.statusCode == 200) {
        return json.decode(utf8.decode(response.bodyBytes)) as List;
      } else {
        throw Exception('下载失败: ${response.statusCode}');
      }
    } catch (e) {
      if (e.toString().contains('TimeoutException')) {
        throw Exception('请求超时，请检查网络连接');
      }
      rethrow;
    }
  }

  // 检查是否有数据
  Future<bool> hasData() async {
    final tunnels = await DatabaseService.instance.getAllTunnels();
    return tunnels.isNotEmpty;
  }

  // 获取本地数据版本（通过统计各表数量）
  Future<Map<String, int>> _getLocalDataStats() async {
    final tunnels = await DatabaseService.instance.getAllTunnels();
    final routes = await DatabaseService.instance.getAllRoutes();
    final stakes = await DatabaseService.instance.getAllStakes();
    final facilities = await DatabaseService.instance.getAllFacilities();
    final facilityTypes = await DatabaseService.instance.getAllFacilityTypes();
    
    return {
      'tunnels': tunnels.length,
      'routes': routes.length,
      'stakes': stakes.length,
      'facilities': facilities.length,
      'facilityTypes': facilityTypes.length,
    };
  }

  // 获取服务器数据版本
  Future<Map<String, int>?> _getServerDataStats() async {
    try {
      final serverUrl = getServerUrl();
      final serverUrlClean = serverUrl.endsWith('/') ? serverUrl.substring(0, serverUrl.length - 1) : serverUrl;
      
      final response = await http.get(
        Uri.parse('$serverUrlClean/data/stats.json'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 10));
      
      if (response.statusCode == 200) {
        final data = json.decode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
        return data.map((key, value) => MapEntry(key, value as int));
      }
    } catch (e) {
      // 如果获取服务器统计失败，返回null
    }
    return null;
  }

  // 检查数据是否需要同步
  Future<bool> shouldSync() async {
    final localStats = await _getLocalDataStats();
    final serverStats = await _getServerDataStats();
    
    if (serverStats == null) {
      // 无法获取服务器统计，检查是否有本地数据
      return !await hasData();
    }
    
    // 比较统计数据
    for (final key in ['tunnels', 'routes', 'stakes', 'facilities', 'facilityTypes']) {
      if (localStats[key] != serverStats[key]) {
        return true;
      }
    }
    
    return false;
  }

  // 自动同步（如果需要）
  Future<bool> autoSyncIfNeeded() async {
    if (await shouldSync()) {
      return await syncData();
    }
    return false; // 不需要同步
  }
}
