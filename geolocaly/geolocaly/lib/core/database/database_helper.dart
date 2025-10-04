import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

/// Gestor de base de datos SQLite local
class DatabaseHelper {
  static const String _databaseName = 'geolocaly.db';
  static const int _databaseVersion = 1;

  // Nombres de tablas
  static const String usersTable = 'users';
  static const String locationsTable = 'locations';
  static const String sessionsTable = 'sessions';

  // Singleton
  static Database? _database;
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  /// Obtiene la instancia de la base de datos
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  /// Inicializa la base de datos
  Future<Database> _initDatabase() async {
    try {
      final documentsDirectory = await getDatabasesPath();
      final path = join(documentsDirectory, _databaseName);

      print('Database path: $path');

      return await openDatabase(
        path,
        version: _databaseVersion,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      );
    } catch (e) {
      print('Error initializing database: $e');
      rethrow;
    }
  }

  /// Crea las tablas de la base de datos
  Future<void> _onCreate(Database db, int version) async {
    try {
      print('Creating database tables...');

      // Tabla de usuarios
      await db.execute('''
        CREATE TABLE $usersTable (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          email TEXT UNIQUE NOT NULL,
          phone TEXT,
          password TEXT NOT NULL,
          created_at TEXT NOT NULL,
          updated_at TEXT
        )
      ''');
      print('Users table created');

      // Tabla de ubicaciones
      await db.execute('''
        CREATE TABLE $locationsTable (
          id TEXT PRIMARY KEY,
          user_id TEXT NOT NULL,
          latitude REAL NOT NULL,
          longitude REAL NOT NULL,
          accuracy REAL,
          altitude REAL,
          speed REAL,
          heading REAL,
          timestamp TEXT NOT NULL,
          pending_sync INTEGER DEFAULT 1,
          created_at TEXT NOT NULL,
          FOREIGN KEY (user_id) REFERENCES $usersTable (id) ON DELETE CASCADE
        )
      ''');
      print('Locations table created');

      // Tabla de sesiones activas
      await db.execute('''
        CREATE TABLE $sessionsTable (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          user_id TEXT NOT NULL,
          token TEXT NOT NULL,
          expires_at TEXT NOT NULL,
          created_at TEXT NOT NULL,
          is_active INTEGER DEFAULT 1,
          FOREIGN KEY (user_id) REFERENCES $usersTable (id) ON DELETE CASCADE
        )
      ''');
      print('Sessions table created');

      // Índices para optimizar consultas
      await db.execute(
        'CREATE INDEX idx_locations_user_id ON $locationsTable (user_id)',
      );
      await db.execute(
        'CREATE INDEX idx_locations_timestamp ON $locationsTable (timestamp)',
      );
      await db.execute(
        'CREATE INDEX idx_sessions_user_id ON $sessionsTable (user_id)',
      );
      await db.execute(
        'CREATE INDEX idx_sessions_token ON $sessionsTable (token)',
      );
      print('Database indexes created');

      print('Database setup completed successfully');
    } catch (e) {
      print('Error creating database tables: $e');
      rethrow;
    }
  }

  /// Maneja actualizaciones de la base de datos
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Implementar migraciones aquí cuando sea necesario
    if (oldVersion < 2) {
      // Ejemplo: agregar nueva columna
      // await db.execute('ALTER TABLE $usersTable ADD COLUMN profile_image TEXT');
    }
  }

  /// Cierra la conexión a la base de datos
  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }

  /// Elimina toda la base de datos (útil para testing)
  Future<void> deleteDatabase() async {
    final documentsDirectory = await getDatabasesPath();
    final path = join(documentsDirectory, _databaseName);
    await databaseFactory.deleteDatabase(path);
    _database = null;
  }

  /// Obtiene información de la base de datos
  Future<Map<String, dynamic>> getDatabaseInfo() async {
    final db = await database;

    final userCount =
        Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM $usersTable'),
        ) ??
        0;

    final locationCount =
        Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM $locationsTable'),
        ) ??
        0;

    final sessionCount =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM $sessionsTable WHERE is_active = 1',
          ),
        ) ??
        0;

    return {
      'version': _databaseVersion,
      'userCount': userCount,
      'locationCount': locationCount,
      'activeSessionCount': sessionCount,
    };
  }
}
