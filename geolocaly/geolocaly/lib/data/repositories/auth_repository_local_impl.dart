import '../../domain/repositories/auth_repository.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/entities/token_entity.dart';
import '../datasources/local/auth_local_datasource.dart';
import '../datasources/local/secure_storage_datasource.dart';
import '../models/token_model.dart';

/// Implementación del repositorio de autenticación usando SQLite local
class AuthRepositoryLocalImpl implements AuthRepository {
  final AuthLocalDataSource _localDataSource;
  final SecureStorageDataSource _secureStorageDataSource;

  AuthRepositoryLocalImpl({
    required AuthLocalDataSource localDataSource,
    required SecureStorageDataSource secureStorageDataSource,
  }) : _localDataSource = localDataSource,
       _secureStorageDataSource = secureStorageDataSource;

  @override
  Future<UserEntity> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    try {
      final userModel = await _localDataSource.register(
        name: name,
        email: email,
        phone: phone,
        password: password,
      );

      return userModel.toEntity();
    } catch (e) {
      throw Exception('Error en registro: $e');
    }
  }

  @override
  Future<TokenEntity> login({
    required String email,
    required String password,
  }) async {
    try {
      final userModel = await _localDataSource.login(
        email: email,
        password: password,
      );

      // Generar token local
      final token = 'local_token_${DateTime.now().millisecondsSinceEpoch}';
      final expiresAt = DateTime.now().add(const Duration(hours: 24));

      // Almacenar sesión en la base de datos
      await _localDataSource.storeSession(
        userId: userModel.id,
        token: token,
        expiresAt: expiresAt,
      );

      // Almacenar ID del usuario en almacenamiento seguro
      await _secureStorageDataSource.storeUserId(userModel.id);

      // Crear token entity
      final tokenModel = TokenModel(
        accessToken: token,
        tokenType: 'Bearer',
        expiresAt: expiresAt,
        issuedAt: DateTime.now(),
      );

      return tokenModel.toEntity();
    } catch (e) {
      throw Exception('Error en login: $e');
    }
  }

  @override
  Future<void> logout() async {
    try {
      // Obtener ID del usuario actual
      final userId = await _secureStorageDataSource.getUserId();

      if (userId != null) {
        // Invalidar sesiones en la base de datos
        await _localDataSource.logout(userId);
      }

      // Limpiar almacenamiento seguro
      await _secureStorageDataSource.clearSession();
    } catch (e) {
      throw Exception('Error en logout: $e');
    }
  }

  @override
  Future<UserEntity> getUserProfile() async {
    try {
      final userId = await _secureStorageDataSource.getUserId();

      if (userId == null) {
        throw Exception('Usuario no autenticado');
      }

      final userModel = await _localDataSource.getUserProfile(userId);

      if (userModel == null) {
        throw Exception('Usuario no encontrado');
      }

      return userModel.toEntity();
    } catch (e) {
      throw Exception('Error al obtener perfil: $e');
    }
  }

  @override
  Future<TokenEntity?> getStoredToken() async {
    try {
      final userId = await _secureStorageDataSource.getUserId();

      if (userId == null) {
        return null;
      }

      final session = await _localDataSource.getUserActiveSession(userId);

      if (session == null) {
        return null;
      }

      final tokenModel = TokenModel(
        accessToken: session['token'] as String,
        tokenType: 'Bearer',
        expiresAt: DateTime.parse(session['expires_at'] as String),
        issuedAt: DateTime.parse(session['created_at'] as String),
      );

      return tokenModel.toEntity();
    } catch (e) {
      return null;
    }
  }

  @override
  Future<void> storeToken(TokenEntity token) async {
    try {
      final userId = await _secureStorageDataSource.getUserId();

      if (userId == null) {
        throw Exception('Usuario no autenticado');
      }

      // Almacenar sesión en la base de datos
      await _localDataSource.storeSession(
        userId: userId,
        token: token.accessToken,
        expiresAt: token.expiresAt,
      );
    } catch (e) {
      throw Exception('Error al almacenar token: $e');
    }
  }

  @override
  Future<void> clearStoredToken() async {
    try {
      final userId = await _secureStorageDataSource.getUserId();

      if (userId != null) {
        await _localDataSource.invalidateUserSessions(userId);
      }
    } catch (e) {
      throw Exception('Error al limpiar token: $e');
    }
  }

  @override
  Future<bool> isAuthenticated() async {
    try {
      final userId = await _secureStorageDataSource.getUserId();

      if (userId == null) {
        return false;
      }

      final session = await _localDataSource.getUserActiveSession(userId);
      return session != null;
    } catch (e) {
      return false;
    }
  }
}
