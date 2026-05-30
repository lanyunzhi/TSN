import 'dart:io';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path_provider/path_provider.dart';
import '../models/tunnel.dart';
import '../models/route.dart';
import '../models/stake.dart';
import '../models/facility.dart';
import '../models/facility_type.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._init();
  static Database? _database;

  DatabaseService._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('tunnel.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    Directory appDocDir = await getApplicationDocumentsDirectory();
    String path = join(appDocDir.path, filePath);
    return await openDatabase(
      path,
      version: 6,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE stakes ADD COLUMN stakeName TEXT');
    }
    if (oldVersion < 4) {
      await db.execute('''
        CREATE TABLE stakes_new (
          id TEXT PRIMARY KEY,
          routeId TEXT NOT NULL,
          stationCode TEXT NOT NULL,
          stakeName TEXT,
          totalMeter REAL NOT NULL,
          latitude REAL NOT NULL,
          longitude REAL NOT NULL,
          accuracy REAL,
          createdAt TEXT,
          FOREIGN KEY (routeId) REFERENCES routes (id) ON DELETE CASCADE
        )
      ''');
      await db.execute('INSERT INTO stakes_new SELECT id, routeId, stationCode, stakeName, totalMeter, latitude, longitude, accuracy, createdAt FROM stakes');
      await db.execute('DROP TABLE stakes');
      await db.execute('ALTER TABLE stakes_new RENAME TO stakes');
    }
    if (oldVersion < 5) {
      await db.execute('ALTER TABLE facilities ADD COLUMN name TEXT');
      await db.execute('ALTER TABLE facilities ADD COLUMN remarks TEXT');
    }
    if (oldVersion < 6) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS facilityTypes (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL
        )
      ''');
    }
  }

  Future _createDB(Database db, int version) async {
    // 创建隧道表
    await db.execute('''
      CREATE TABLE tunnels (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        createdAt TEXT
      )
    ''');

    // 创建线路表
    await db.execute('''
      CREATE TABLE routes (
        id TEXT PRIMARY KEY,
        tunnelId TEXT NOT NULL,
        routeName TEXT NOT NULL,
        routeCode TEXT NOT NULL,
        sortNum INTEGER NOT NULL,
        startStation REAL NOT NULL,
        endStation REAL NOT NULL,
        createdAt TEXT,
        FOREIGN KEY (tunnelId) REFERENCES tunnels (id) ON DELETE CASCADE
      )
    ''');

    // 创建百米桩表
    await db.execute('''
      CREATE TABLE stakes (
        id TEXT PRIMARY KEY,
        routeId TEXT NOT NULL,
        stationCode TEXT NOT NULL,
        stakeName TEXT,
        totalMeter REAL NOT NULL,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        accuracy REAL,
        createdAt TEXT,
        FOREIGN KEY (routeId) REFERENCES routes (id) ON DELETE CASCADE
      )
    ''');

    // 创建设施表
    await db.execute('''
      CREATE TABLE facilities (
        id TEXT PRIMARY KEY,
        tunnelId TEXT NOT NULL,
        routeId TEXT NOT NULL,
        type TEXT NOT NULL,
        name TEXT,
        stationCode TEXT NOT NULL,
        latitude REAL,
        longitude REAL,
        remarks TEXT,
        createdAt TEXT,
        FOREIGN KEY (tunnelId) REFERENCES tunnels (id) ON DELETE CASCADE,
        FOREIGN KEY (routeId) REFERENCES routes (id) ON DELETE CASCADE
      )
    ''');

    // 创建设施类型表
    await db.execute('''
      CREATE TABLE IF NOT EXISTS facilityTypes (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL
      )
    ''');
  }

  // 隧道操作
  Future<int> insertTunnel(Tunnel tunnel) async {
    final db = await instance.database;
    return await db.insert('tunnels', tunnel.toMap());
  }

  Future<List<Tunnel>> getAllTunnels() async {
    final db = await instance.database;
    final result = await db.query('tunnels');
    return result.map((map) => Tunnel.fromMap(map)).toList();
  }

  // 线路操作
  Future<int> insertRoute(Route route) async {
    final db = await instance.database;
    return await db.insert('routes', route.toMap());
  }

  Future<List<Route>> getAllRoutes() async {
    final db = await instance.database;
    final result = await db.query('routes', orderBy: 'sortNum');
    return result.map((map) => Route.fromMap(map)).toList();
  }

  Future<List<Route>> getRoutesByTunnelId(String tunnelId) async {
    final db = await instance.database;
    final result = await db.query(
      'routes',
      where: 'tunnelId = ?',
      whereArgs: [tunnelId],
      orderBy: 'sortNum',
    );
    return result.map((map) => Route.fromMap(map)).toList();
  }

  // 百米桩操作
  Future<int> insertStake(Stake stake) async {
    final db = await instance.database;
    return await db.insert('stakes', stake.toMap());
  }

  Future<List<Stake>> getAllStakes() async {
    final db = await instance.database;
    final result = await db.query('stakes', orderBy: 'totalMeter');
    return result.map((map) => Stake.fromMap(map)).toList();
  }

  Future<List<Stake>> getStakesByRouteId(String routeId) async {
    final db = await instance.database;
    final result = await db.query(
      'stakes',
      where: 'routeId = ?',
      whereArgs: [routeId],
      orderBy: 'totalMeter',
    );
    return result.map((map) => Stake.fromMap(map)).toList();
  }

  // 设施操作
  Future<int> insertFacility(Facility facility) async {
    final db = await instance.database;
    return await db.insert('facilities', facility.toMap());
  }

  Future<List<Facility>> getAllFacilities() async {
    final db = await instance.database;
    final result = await db.query('facilities', orderBy: 'stationCode');
    return result.map((map) => Facility.fromMap(map)).toList();
  }

  Future<List<Facility>> getFacilitiesByRouteId(String routeId) async {
    final db = await instance.database;
    final result = await db.query(
      'facilities',
      where: 'routeId = ?',
      whereArgs: [routeId],
      orderBy: 'stationCode',
    );
    return result.map((map) => Facility.fromMap(map)).toList();
  }

  Future<List<Facility>> getFacilitiesByType(String type) async {
    final db = await instance.database;
    final result = await db.query(
      'facilities',
      where: 'type = ?',
      whereArgs: [type],
      orderBy: 'stationCode',
    );
    return result.map((map) => Facility.fromMap(map)).toList();
  }

  // 清空并重新导入数据
  Future<void> clearAndImportData({
    required List<Tunnel> tunnels,
    required List<Route> routes,
    required List<Stake> stakes,
    required List<Facility> facilities,
    List<FacilityType>? facilityTypes,
  }) async {
    final db = await instance.database;
    await db.transaction((txn) async {
      await txn.delete('facilities');
      await txn.delete('stakes');
      await txn.delete('routes');
      await txn.delete('tunnels');
      if (facilityTypes != null) {
        await txn.delete('facilityTypes');
      }

      for (var tunnel in tunnels) {
        await txn.insert('tunnels', tunnel.toMap());
      }
      for (var route in routes) {
        await txn.insert('routes', route.toMap());
      }
      for (var stake in stakes) {
        await txn.insert('stakes', stake.toMap());
      }
      for (var facility in facilities) {
        await txn.insert('facilities', facility.toMap());
      }
      if (facilityTypes != null) {
        for (var ft in facilityTypes) {
          await txn.insert('facilityTypes', ft.toMap());
        }
      }
    });
  }

  // 设施类型操作
  Future<List<FacilityType>> getAllFacilityTypes() async {
    final db = await instance.database;
    final result = await db.query('facilityTypes');
    return result.map((map) => FacilityType.fromMap(map)).toList();
  }

  // 关闭数据库
  Future close() async {
    final db = await instance.database;
    db.close();
  }
}
