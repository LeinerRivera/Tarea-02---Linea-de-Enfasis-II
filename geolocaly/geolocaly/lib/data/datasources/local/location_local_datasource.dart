import 'package:sqflite/sqflite.dart';
import '../../models/location_model.dart';
import '../../../core/database/database_helper.dart';

/// Data source local para operaciones con ubicaciones usando SQLite
abstract class LocationLocalDataSource {
  /// Guarda una ubicación en la base de datos local
  Future<void> saveLocation(LocationModel location);

  /// Guarda múltiples ubicaciones
  Future<void> saveMultipleLocations(List<LocationModel> locations);

  /// Obtiene el historial de ubicaciones del usuario
  Future<List<LocationModel>> getLocationHistory(String userId, {int? limit});

  /// Obtiene ubicaciones pendientes de sincronización
  Future<List<LocationModel>> getPendingLocations(String userId);

  /// Marca ubicaciones como sincronizadas
  Future<void> markLocationsSynced(List<String> locationIds);

  /// Elimina ubicaciones antiguas (limpieza)
  Future<void> deleteOldLocations(String userId, DateTime before);

  /// Obtiene la última ubicación del usuario
  Future<LocationModel?> getLastLocation(String userId);

  /// Obtiene estadísticas de ubicaciones
  Future<Map<String, dynamic>> getLocationStats(String userId);

  /// Elimina todas las ubicaciones del usuario
  Future<void> deleteUserLocations(String userId);
}

/// Implementación del data source local de ubicaciones con SQLite
class LocationLocalDataSourceImpl implements LocationLocalDataSource {
  final DatabaseHelper _databaseHelper;

  LocationLocalDataSourceImpl(this._databaseHelper);

  @override
  Future<void> saveLocation(LocationModel location) async {
    final db = await _databaseHelper.database;

    final locationData = location.toJson();
    locationData['id'] =
        locationData['id'] ?? DateTime.now().millisecondsSinceEpoch.toString();
    locationData['created_at'] = DateTime.now().toIso8601String();

    // Convertir timestamp a string para SQLite
    locationData['timestamp'] = location.timestamp.toIso8601String();

    // Agregar user_id (deberá ser proporcionado desde el cubit/repositorio)
    // locationData['user_id'] = userId; // Se manejará en el repositorio

    await db.insert(
      DatabaseHelper.locationsTable,
      locationData,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> saveMultipleLocations(List<LocationModel> locations) async {
    final db = await _databaseHelper.database;

    final batch = db.batch();
    for (final location in locations) {
      final locationData = location.toJson();
      locationData['id'] =
          locationData['id'] ??
          DateTime.now().millisecondsSinceEpoch.toString();
      locationData['created_at'] = DateTime.now().toIso8601String();
      locationData['timestamp'] = location.timestamp.toIso8601String();

      batch.insert(
        DatabaseHelper.locationsTable,
        locationData,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    await batch.commit(noResult: true);
  }

  @override
  Future<List<LocationModel>> getLocationHistory(
    String userId, {
    int? limit,
  }) async {
    final db = await _databaseHelper.database;

    final maps = await db.query(
      DatabaseHelper.locationsTable,
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'timestamp DESC',
      limit: limit,
    );

    return maps.map((map) {
      // Convertir timestamp string de vuelta a DateTime
      final mapCopy = Map<String, dynamic>.from(map);
      mapCopy['timestamp'] = DateTime.parse(map['timestamp'] as String);
      return LocationModel.fromJson(mapCopy);
    }).toList();
  }

  @override
  Future<List<LocationModel>> getPendingLocations(String userId) async {
    final db = await _databaseHelper.database;

    final maps = await db.query(
      DatabaseHelper.locationsTable,
      where: 'user_id = ? AND pending_sync = 1',
      whereArgs: [userId],
      orderBy: 'timestamp ASC',
    );

    return maps.map((map) {
      final mapCopy = Map<String, dynamic>.from(map);
      mapCopy['timestamp'] = DateTime.parse(map['timestamp'] as String);
      return LocationModel.fromJson(mapCopy);
    }).toList();
  }

  @override
  Future<void> markLocationsSynced(List<String> locationIds) async {
    final db = await _databaseHelper.database;

    if (locationIds.isEmpty) return;

    final placeholders = locationIds.map((_) => '?').join(',');
    await db.update(
      DatabaseHelper.locationsTable,
      {'pending_sync': 0},
      where: 'id IN ($placeholders)',
      whereArgs: locationIds,
    );
  }

  @override
  Future<void> deleteOldLocations(String userId, DateTime before) async {
    final db = await _databaseHelper.database;

    await db.delete(
      DatabaseHelper.locationsTable,
      where: 'user_id = ? AND timestamp < ?',
      whereArgs: [userId, before.toIso8601String()],
    );
  }

  @override
  Future<LocationModel?> getLastLocation(String userId) async {
    final db = await _databaseHelper.database;

    final maps = await db.query(
      DatabaseHelper.locationsTable,
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'timestamp DESC',
      limit: 1,
    );

    if (maps.isEmpty) return null;

    final mapCopy = Map<String, dynamic>.from(maps.first);
    mapCopy['timestamp'] = DateTime.parse(maps.first['timestamp'] as String);
    return LocationModel.fromJson(mapCopy);
  }

  @override
  Future<Map<String, dynamic>> getLocationStats(String userId) async {
    final db = await _databaseHelper.database;

    // Total de ubicaciones
    final totalCount =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM ${DatabaseHelper.locationsTable} WHERE user_id = ?',
            [userId],
          ),
        ) ??
        0;

    // Ubicaciones pendientes de sincronización
    final pendingCount =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM ${DatabaseHelper.locationsTable} WHERE user_id = ? AND pending_sync = 1',
            [userId],
          ),
        ) ??
        0;

    // Ubicaciones sincronizadas
    final syncedCount = totalCount - pendingCount;

    // Primera y última ubicación
    final firstLocation = await db.query(
      DatabaseHelper.locationsTable,
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'timestamp ASC',
      limit: 1,
    );

    final lastLocation = await db.query(
      DatabaseHelper.locationsTable,
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'timestamp DESC',
      limit: 1,
    );

    String? firstTimestamp;
    String? lastTimestamp;

    if (firstLocation.isNotEmpty) {
      firstTimestamp = firstLocation.first['timestamp'] as String;
    }

    if (lastLocation.isNotEmpty) {
      lastTimestamp = lastLocation.first['timestamp'] as String;
    }

    return {
      'totalLocations': totalCount,
      'syncedLocations': syncedCount,
      'pendingLocations': pendingCount,
      'syncPercentage': totalCount > 0 ? (syncedCount / totalCount) * 100 : 0.0,
      'firstTimestamp': firstTimestamp,
      'lastTimestamp': lastTimestamp,
    };
  }

  @override
  Future<void> deleteUserLocations(String userId) async {
    final db = await _databaseHelper.database;

    await db.delete(
      DatabaseHelper.locationsTable,
      where: 'user_id = ?',
      whereArgs: [userId],
    );
  }
}
