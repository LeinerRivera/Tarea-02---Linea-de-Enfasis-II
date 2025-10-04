import '../../domain/repositories/auth_repository.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/entities/token_entity.dart';
import '../datasources/remote/auth_remote_datasource.dart';
import '../datasources/local/secure_storage_datasource.dart';
import '../models/token_model.dart';

/// Implementación del repositorio de autenticación
class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource _remoteDataSource;
  final SecureStorageDataSource _secureStorageDataSource;

  AuthRepositoryImpl({
    required AuthRemoteDataSource remoteDataSource,
    required SecureStorageDataSource secureStorageDataSource,
  }) : _remoteDataSource = remoteDataSource,
       _secureStorageDataSource = secureStorageDataSource;

  @override
  Future<UserEntity> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    try {
      final userModel = await _remoteDataSource.register(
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
      final tokenModel = await _remoteDataSource.login(
        email: email,
        password: password,
      );

      return tokenModel.toEntity();
    } catch (e) {
      throw Exception('Error en login: $e');
    }
  }

  @override
  Future<void> logout() async {
    try {
      // Intentar logout en el servidor
      try {
        await _remoteDataSource.logout();
      } catch (e) {
        // Si hay error en el servidor, continuar con limpieza local
        print('Warning: Error en logout del servidor: $e');
      }

      // Limpiar sesión completa (token, userId, etc.)
      await _secureStorageDataSource.clearSession();
    } catch (e) {
      throw Exception('Error en logout: $e');
    }
  }

  @override
  Future<UserEntity> getUserProfile() async {
    try {
      final userModel = await _remoteDataSource.getUserProfile();
      return userModel.toEntity();
    } catch (e) {
      throw Exception('Error al obtener perfil: $e');
    }
  }

  @override
  Future<TokenEntity?> getStoredToken() async {
    try {
      final tokenModel = await _secureStorageDataSource.getToken();
      return tokenModel?.toEntity();
    } catch (e) {
      return null;
    }
  }

  @override
  Future<void> storeToken(TokenEntity token) async {
    try {
      final tokenModel = TokenModel.fromEntity(token);
      await _secureStorageDataSource.storeToken(tokenModel);
    } catch (e) {
      throw Exception('Error al almacenar token: $e');
    }
  }

  @override
  Future<void> clearStoredToken() async {
    try {
      await _secureStorageDataSource.deleteToken();
    } catch (e) {
      throw Exception('Error al limpiar token: $e');
    }
  }

  @override
  Future<bool> isAuthenticated() async {
    try {
      return await _secureStorageDataSource.hasValidToken();
    } catch (e) {
      return false;
    }
  }
}
