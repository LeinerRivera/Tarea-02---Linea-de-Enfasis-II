import '../../../core/storage/secure_storage_service.dart';
import '../../models/token_model.dart';

/// Data source para almacenamiento seguro con SecureStorageService
abstract class SecureStorageDataSource {
  /// Guarda el token de autenticación con sus campos separados
  Future<void> storeToken(TokenModel token);

  /// Obtiene el token almacenado reconstruyéndolo desde campos separados
  Future<TokenModel?> getToken();

  /// Elimina el token almacenado (access token y expiración)
  Future<void> deleteToken();

  /// Verifica si existe un token válido almacenado
  Future<bool> hasValidToken();

  /// Guarda el ID del usuario
  Future<void> storeUserId(String userId);

  /// Obtiene el ID del usuario
  Future<String?> getUserId();

  /// Limpia toda la sesión
  Future<void> clearSession();
}

/// Implementación del data source usando SecureStorageService
class SecureStorageDataSourceImpl implements SecureStorageDataSource {
  final SecureStorageService _storageService;

  SecureStorageDataSourceImpl(this._storageService);

  @override
  Future<void> storeToken(TokenModel token) async {
    try {
      // Guardar access token
      await _storageService.saveAccessToken(token.accessToken);

      // Calcular expiresIn desde expiresAt
      final now = DateTime.now();
      final expiresInSeconds = token.expiresAt.difference(now).inSeconds;

      // Guardar tiempo de expiración
      await _storageService.saveExpiresIn(expiresInSeconds);
    } catch (e) {
      throw Exception('Error al almacenar token: $e');
    }
  }

  @override
  Future<TokenModel?> getToken() async {
    try {
      final accessToken = await _storageService.getAccessToken();

      if (accessToken == null || accessToken.isEmpty) {
        return null;
      }

      // Obtener expiración del token
      final expiration = await _storageService.getTokenExpiration();

      if (expiration == null) {
        return null;
      }

      // Usar la fecha de emisión aproximada (now - duration original)
      final now = DateTime.now();
      final issuedAt = now.subtract(const Duration(hours: 1)); // Estimación

      return TokenModel(
        accessToken: accessToken,
        tokenType: 'Bearer',
        expiresAt: expiration,
        issuedAt: issuedAt,
      );
    } catch (e) {
      return null;
    }
  }

  @override
  Future<void> deleteToken() async {
    try {
      await Future.wait([
        _storageService.deleteAccessToken(),
        _storageService.deleteExpiresIn(),
      ]);
    } catch (e) {
      throw Exception('Error al eliminar token: $e');
    }
  }

  @override
  Future<bool> hasValidToken() async {
    try {
      return await _storageService.hasValidSession();
    } catch (e) {
      return false;
    }
  }

  @override
  Future<void> storeUserId(String userId) async {
    try {
      await _storageService.saveUserId(userId);
    } catch (e) {
      throw Exception('Error al almacenar ID del usuario: $e');
    }
  }

  @override
  Future<String?> getUserId() async {
    try {
      return await _storageService.getUserId();
    } catch (e) {
      return null;
    }
  }

  @override
  Future<void> clearSession() async {
    try {
      await _storageService.clearSession();
    } catch (e) {
      throw Exception('Error al limpiar sesión: $e');
    }
  }
}
