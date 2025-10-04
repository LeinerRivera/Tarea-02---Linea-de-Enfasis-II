import 'package:sqflite/sqflite.dart';
import '../../models/user_model.dart';
import '../../models/token_model.dart';
import '../../../core/database/database_helper.dart';

/// Data source local para operaciones de autenticación con SQLite
abstract class AuthLocalDataSource {
  /// Registra un nuevo usuario en la base de datos local
  Future<UserModel> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  });

  /// Inicia sesión verificando credenciales en la base de datos local
  Future<UserModel> login({required String email, required String password});

  /// Cierra la sesión del usuario
  Future<void> logout(String userId);

  /// Obtiene el perfil del usuario por ID
  Future<UserModel?> getUserProfile(String userId);

  /// Obtiene el usuario por email
  Future<UserModel?> getUserByEmail(String email);

  /// Verifica si un email ya está registrado
  Future<bool> emailExists(String email);

  /// Actualiza la información del usuario
  Future<void> updateUser(UserModel user);

  /// Elimina un usuario
  Future<void> deleteUser(String userId);

  /// Almacena un token de sesión
  Future<void> storeSession({
    required String userId,
    required String token,
    required DateTime expiresAt,
  });

  /// Obtiene la sesión activa por token
  Future<Map<String, dynamic>?> getActiveSession(String token);

  /// Obtiene la sesión activa por usuario
  Future<Map<String, dynamic>?> getUserActiveSession(String userId);

  /// Invalida todas las sesiones del usuario
  Future<void> invalidateUserSessions(String userId);
}

/// Implementación del data source local de autenticación con SQLite
class AuthLocalDataSourceImpl implements AuthLocalDataSource {
  final DatabaseHelper _databaseHelper;

  AuthLocalDataSourceImpl(this._databaseHelper);

  @override
  Future<UserModel> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    try {
      final db = await _databaseHelper.database;
      print('Database instance obtained for registration');

      // Verificar si el email ya existe
      final existing = await db.query(
        DatabaseHelper.usersTable,
        where: 'email = ?',
        whereArgs: [email],
      );

      if (existing.isNotEmpty) {
        throw Exception('El email ya está registrado');
      }

      // Crear nuevo usuario
      final userId = DateTime.now().millisecondsSinceEpoch.toString();
      final now = DateTime.now().toIso8601String();

      final userData = {
        'id': userId,
        'name': name,
        'email': email,
        'phone': phone,
        'password': password, // En producción: hashear con bcrypt o similar
        'created_at': now,
        'updated_at': now,
      };

      print('Inserting user data: $userData');
      await db.insert(DatabaseHelper.usersTable, userData);
      print('User inserted successfully');

      final userModel = UserModel.fromJson(userData);
      print('UserModel created: ${userModel.toJson()}');

      return userModel;
    } catch (e) {
      print('Error in register: $e');
      rethrow;
    }
  }

  @override
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    try {
      final db = await _databaseHelper.database;
      print('Attempting login for email: $email');

      final users = await db.query(
        DatabaseHelper.usersTable,
        where: 'email = ? AND password = ?',
        whereArgs: [email, password],
      );

      if (users.isEmpty) {
        print('No user found with email: $email');
        throw Exception('Credenciales inválidas');
      }

      print('User found: ${users.first}');
      return UserModel.fromJson(users.first);
    } catch (e) {
      print('Error in login: $e');
      rethrow;
    }
  }

  @override
  Future<void> logout(String userId) async {
    final db = await _databaseHelper.database;

    // Marcar todas las sesiones del usuario como inactivas
    await db.update(
      DatabaseHelper.sessionsTable,
      {'is_active': 0},
      where: 'user_id = ?',
      whereArgs: [userId],
    );
  }

  @override
  Future<UserModel?> getUserProfile(String userId) async {
    final db = await _databaseHelper.database;

    final users = await db.query(
      DatabaseHelper.usersTable,
      where: 'id = ?',
      whereArgs: [userId],
    );

    if (users.isEmpty) {
      return null;
    }

    // Remover contraseña del perfil por seguridad
    final userData = Map<String, dynamic>.from(users.first);
    userData.remove('password');

    return UserModel.fromJson(userData);
  }

  @override
  Future<UserModel?> getUserByEmail(String email) async {
    final db = await _databaseHelper.database;

    final users = await db.query(
      DatabaseHelper.usersTable,
      where: 'email = ?',
      whereArgs: [email],
    );

    if (users.isEmpty) {
      return null;
    }

    return UserModel.fromJson(users.first);
  }

  @override
  Future<bool> emailExists(String email) async {
    final db = await _databaseHelper.database;

    final count = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM ${DatabaseHelper.usersTable} WHERE email = ?',
        [email],
      ),
    );

    return (count ?? 0) > 0;
  }

  @override
  Future<void> updateUser(UserModel user) async {
    final db = await _databaseHelper.database;

    final userData = user.toJson();
    userData['updated_at'] = DateTime.now().toIso8601String();

    await db.update(
      DatabaseHelper.usersTable,
      userData,
      where: 'id = ?',
      whereArgs: [user.id],
    );
  }

  @override
  Future<void> deleteUser(String userId) async {
    final db = await _databaseHelper.database;

    // Eliminar usuario (las ubicaciones y sesiones se eliminan por CASCADE)
    await db.delete(
      DatabaseHelper.usersTable,
      where: 'id = ?',
      whereArgs: [userId],
    );
  }

  @override
  Future<void> storeSession({
    required String userId,
    required String token,
    required DateTime expiresAt,
  }) async {
    final db = await _databaseHelper.database;

    // Invalidar sesiones anteriores del usuario
    await invalidateUserSessions(userId);

    // Crear nueva sesión
    final sessionData = {
      'user_id': userId,
      'token': token,
      'expires_at': expiresAt.toIso8601String(),
      'created_at': DateTime.now().toIso8601String(),
      'is_active': 1,
    };

    await db.insert(DatabaseHelper.sessionsTable, sessionData);
  }

  @override
  Future<Map<String, dynamic>?> getActiveSession(String token) async {
    final db = await _databaseHelper.database;

    final sessions = await db.query(
      DatabaseHelper.sessionsTable,
      where: 'token = ? AND is_active = 1 AND expires_at > ?',
      whereArgs: [token, DateTime.now().toIso8601String()],
    );

    return sessions.isNotEmpty ? sessions.first : null;
  }

  @override
  Future<Map<String, dynamic>?> getUserActiveSession(String userId) async {
    final db = await _databaseHelper.database;

    final sessions = await db.query(
      DatabaseHelper.sessionsTable,
      where: 'user_id = ? AND is_active = 1 AND expires_at > ?',
      whereArgs: [userId, DateTime.now().toIso8601String()],
      orderBy: 'created_at DESC',
      limit: 1,
    );

    return sessions.isNotEmpty ? sessions.first : null;
  }

  @override
  Future<void> invalidateUserSessions(String userId) async {
    final db = await _databaseHelper.database;

    await db.update(
      DatabaseHelper.sessionsTable,
      {'is_active': 0},
      where: 'user_id = ?',
      whereArgs: [userId],
    );
  }
}
