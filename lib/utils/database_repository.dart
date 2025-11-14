import 'dart:async';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:flutter/material.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  DatabaseHelper._internal();

  // Usar un Singleton para la clase
  factory DatabaseHelper() => _instance;

  final StreamController<List<Map<String, dynamic>>> _controller  = StreamController.broadcast(); // Stream para datos de la tabla
  Stream<List<Map<String, dynamic>>> get stream => _controller.stream;
  final int queryTableLimit = 100;

  // Nombre de la tabla y columnas
  final String tableData = 'hiri_data';
  final String columnId = 'id';
  final String columnDeviceName = 'nombre_dispositivo';
  final String columnSessionId = 'id_sesion';
  final String columnTime = 'timestamp';
  final String columnLat = 'latitud';
  final String columnLon = 'longitud';
  final String columnBat = 'bateria';
  final String columnPm25 = 'pm25';
  final String columnHum = 'humedad';
  final String columnTemp = 'temperatura';
  final String columnIsValidSession = 'sesion_valida';
  final String columnIsOnCache = 'es_cache';
  final String columnSensorsAssigned = 'sensores_asignados';

  // Nombre de la tabla y columnas
  final String tableActivities = 'hiri_activities';
  final String columnActivityId = 'activity_id';
  final String columnActivityName = 'name';
  final String columnActivityPlace = 'place';
  final String columnActivitySessionId = 'session_id';

  // Nombre de la tabla y columnas
  final String tableSessions = 'hiri_sessions';
  final String columnSessionCacheId = 'session_local_id';
  final String columnSessionServerId = 'session_server_id';
  final String columnSessionDescripcion = 'session_descripcion';
  final String columnSessionUbicacion = 'session_ubicacion';

  final ValueNotifier<int> recordCount = ValueNotifier<int>(0); // Notificador para la cantidad de registros

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    _updateRecordCount();
    updateStreamTable();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'database.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute(
      '''
      CREATE TABLE $tableData (
        $columnId INTEGER PRIMARY KEY AUTOINCREMENT,
        $columnDeviceName TEXT,
        $columnSessionId TEXT,
        $columnTime TEXT,
        $columnLat TEXT,
        $columnLon TEXT,
        $columnBat TEXT,
        $columnPm25 TEXT,
        $columnHum TEXT,
        $columnTemp TEXT,
        $columnIsValidSession TEXT,
        $columnIsOnCache TEXT,
        $columnSensorsAssigned TEXT
      )
      ''',
    );

    await db.execute(
      '''
      CREATE TABLE $tableActivities (
        $columnActivityId INTEGER PRIMARY KEY AUTOINCREMENT,
        $columnActivityName TEXT,
        $columnActivityPlace TEXT,
        $columnActivitySessionId TEXT
      )
      ''',
    );

    await db.execute(
      '''
      CREATE TABLE $tableSessions (
        $columnSessionCacheId INTEGER PRIMARY KEY AUTOINCREMENT,
        $columnSessionServerId TEXT,
        $columnSessionDescripcion TEXT,
        $columnSessionUbicacion TEXT
      )
      ''',
    );
  }

  Future<void> insertData(Map data) async {
    final db = await database;
    await db.insert(
      tableData,
      {
        columnSessionId : data['id_sesion'],
        columnTime : data['timestamp'],
        columnLat : data['latitud'],
        columnLon : data['longitud'],
        columnBat : data['bateria'],
        columnPm25 : data['pm25'],
        columnHum : data['humedad'],
        columnTemp : data['temperatura'],
        columnIsValidSession: data['sesion_valida'],
        columnIsOnCache: data['es_cache'],
        columnSensorsAssigned: data['sensores_asignados']
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    _updateRecordCount();
    updateStreamTable();
  }

  Future<int> insertActivity(List<String> data) async {
    final db = await database;
    return await db.insert(
      tableActivities,
      {
        columnActivityName : data[0],
        columnActivityPlace : data[1],
        columnActivitySessionId : data[2]
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> insertSession(List<String> data) async {
    final db = await database;
    return await db.insert(
      tableSessions,
      {
        columnSessionCacheId : null,
        columnSessionServerId : data[0],
        columnSessionDescripcion : data[1],
        columnSessionUbicacion : data[2],
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateSession(int idSessionLocal, String idSessionServer) async {
    final db = await database;
    await db.update(
      tableSessions,
      {
        columnSessionServerId : idSessionServer,
      },
      where: '$columnSessionCacheId = ?',
      whereArgs: [idSessionLocal],
    );
    await updateInvalidSessions(idSessionLocal.toString());
    updateStreamTable();
  }

  Future<void> updateInvalidSessions(String sessionId) async {
    final db = await database;

    await db.rawUpdate('''
    UPDATE $tableData
    SET 
    $columnSessionId = (
      SELECT $tableSessions.$columnSessionServerId
      FROM $tableSessions
      WHERE $tableSessions.$columnSessionCacheId = $tableData.$columnSessionId
    ), 
    $columnIsValidSession = "1"
    WHERE $tableData.$columnIsValidSession = "0"
    AND EXISTS (
      SELECT 1
      FROM $tableSessions
      WHERE CAST($tableSessions.$columnSessionCacheId AS TEXT) = $tableData.$columnSessionId
    )
    AND $tableData.$columnSessionId = $sessionId
    AND $tableData.$columnIsOnCache = 'Si'
  ''');
  }

  Future<List<Map<String, dynamic>>> getAllData() async {
    final db = await database;
    return await db.query(tableData);
  }

  Future<List<Map<String, dynamic>>> getCacheData() async {
    final db = await database;
    return await db.query(
      tableData,
      where: '$columnIsOnCache = ?',
      whereArgs: ['Si'],);
  }

  Future<List<Map<String, dynamic>>> getAllActivities() async {
    final db = await database;
    return await db.query(tableActivities);
  }

  Future<Map<String, dynamic>?> getActivity(int id) async {
    final db = await database;
    final results = await db.query(tableActivities, where: '$columnActivityId = ?', whereArgs: [id], limit:1);
    return results.isNotEmpty ? results.first : null;
  }

  Future<List<Map<String, dynamic>>> getAllSessions() async {
    final db = await database;
    return await db.query(tableSessions);
  }

  Future<void> deleteData(int id) async {
    final db = await database;
    await db.update(
      tableData,
      {'es_cache': 'No',},
      where: '$columnId = ?',
      whereArgs: [id],);

    _updateRecordCount();
    updateStreamTable();
  }

  Future<void> deleteAllData() async {
    final db = await database;
    await db.delete(tableData);
    _updateRecordCount();
    updateStreamTable();
  }

  Future<void> deleteActivity(int id) async {
    final db = await database;
    await db.delete(
      tableActivities,
      where: '$columnActivityId = ?',
      whereArgs: [id],
    );
  }

  void _updateRecordCount() async {
    final db = await database;
    final count = Sqflite.firstIntValue(await db.rawQuery("SELECT COUNT(*) FROM $tableData WHERE $columnIsOnCache = 'Si' "));
    recordCount.value = count ?? 0;
  }

  void updateStreamTable() async{
    final db = await database;
    final updatedData = await db.query(tableData, limit: queryTableLimit, orderBy: '$columnId DESC');
    _controller.add(updatedData);
  }

  Future<void> close() async {
    final db = await database;
    db.close();
  }

  void dispose() {
    _controller.close();
  }
}
