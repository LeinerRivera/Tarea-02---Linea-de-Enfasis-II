import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Servicio de almacenamiento seguro para tokens y datos sensibles
class SecureStorageService {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  // Claves para el almacenamiento
  static const String _accessTokenKey = 'access_token';
  static const String _expiresInKey = 'expires_in';
  static const String _userIdKey = 'user_id';

  /// Guardar token de acceso
  Future<void> saveAccessToken(String token) async {
    try {
      await _storage.write(key: _accessTokenKey, value: token);
    } catch (e) {
      throw Exception('Error guardando token de acceso: $e');
    }
  }

  /// Obtener token de acceso
  Future<String?> getAccessToken() async {
    try {
      return await _storage.read(key: _accessTokenKey);
    } catch (e) {
      return null;
    }
  }

  /// Eliminar token de acceso
  Future<void> deleteAccessToken() async {
    try {
      await _storage.delete(key: _accessTokenKey);
    } catch (e) {
      // Ignorar errores al eliminar
    }
  }

  /// Guardar tiempo de expiración
  Future<void> saveExpiresIn(int expiresIn) async {
    try {
      final expirationTime =
          DateTime.now()
              .add(Duration(seconds: expiresIn))
              .millisecondsSinceEpoch;
      await _storage.write(
        key: _expiresInKey,
        value: expirationTime.toString(),
      );
    } catch (e) {
      throw Exception('Error guardando expiración del token: $e');
    }
  }

  /// Obtener tiempo de expiración
  Future<DateTime?> getTokenExpiration() async {
    try {
      final expirationString = await _storage.read(key: _expiresInKey);
      if (expirationString == null) return null;

      final expirationMillis = int.tryParse(expirationString);
      if (expirationMillis == null) return null;

      return DateTime.fromMillisecondsSinceEpoch(expirationMillis);
    } catch (e) {
      return null;
    }
  }

  /// Eliminar tiempo de expiración
  Future<void> deleteExpiresIn() async {
    try {
      await _storage.delete(key: _expiresInKey);
    } catch (e) {
      // Ignorar errores al eliminar
    }
  }

  /// Verificar si el token está expirado
  Future<bool> isTokenExpired() async {
    try {
      final expiration = await getTokenExpiration();
      if (expiration == null) return true;

      return DateTime.now().isAfter(expiration);
    } catch (e) {
      return true;
    }
  }

  /// Guardar ID del usuario
  Future<void> saveUserId(String userId) async {
    try {
      await _storage.write(key: _userIdKey, value: userId);
    } catch (e) {
      throw Exception('Error guardando ID del usuario: $e');
    }
  }

  /// Obtener ID del usuario
  Future<String?> getUserId() async {
    try {
      return await _storage.read(key: _userIdKey);
    } catch (e) {
      return null;
    }
  }

  /// Eliminar ID del usuario
  Future<void> deleteUserId() async {
    try {
      await _storage.delete(key: _userIdKey);
    } catch (e) {
      // Ignorar errores al eliminar
    }
  }

  /// Verificar si hay sesión válida
  Future<bool> hasValidSession() async {
    try {
      final token = await getAccessToken();
      if (token == null || token.isEmpty) return false;

      return !(await isTokenExpired());
    } catch (e) {
      return false;
    }
  }

  /// Limpiar toda la sesión
  Future<void> clearSession() async {
    try {
      await Future.wait([
        deleteAccessToken(),
        deleteExpiresIn(),
        deleteUserId(),
      ]);
    } catch (e) {
      // Ignorar errores al limpiar
    }
  }

  /// Obtener toda la información de la sesión
  Future<Map<String, dynamic>?> getSessionInfo() async {
    try {
      final token = await getAccessToken();
      final userId = await getUserId();
      final expiration = await getTokenExpiration();

      if (token == null || userId == null) return null;

      return {
        'access_token': token,
        'user_id': userId,
        'expires_at': expiration?.toIso8601String(),
        'is_expired': await isTokenExpired(),
      };
    } catch (e) {
      return null;
    }
  }
}
