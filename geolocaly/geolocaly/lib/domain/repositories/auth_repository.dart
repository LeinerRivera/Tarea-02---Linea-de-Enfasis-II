import '../entities/user_entity.dart';
import '../entities/token_entity.dart';
import '../../core/errors/app_errors.dart';

/// Repositorio de autenticación - Define contratos para operaciones de auth
abstract class AuthRepository {
  /// Registra un nuevo usuario
  ///
  /// Parámetros:
  /// - [name]: Nombre completo del usuario
  /// - [email]: Correo electrónico único
  /// - [phone]: Número de teléfono
  /// - [password]: Contraseña del usuario
  ///
  /// Retorna:
  /// - [UserEntity] si el registro es exitoso
  /// - Lanza [AppError] si hay algún problema
  Future<UserEntity> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  });

  /// Inicia sesión con credenciales de usuario
  ///
  /// Parámetros:
  /// - [email]: Correo electrónico del usuario
  /// - [password]: Contraseña del usuario
  ///
  /// Retorna:
  /// - [TokenEntity] si el login es exitoso
  /// - Lanza [AppError] si las credenciales son inválidas
  Future<TokenEntity> login({required String email, required String password});

  /// Cierra sesión del usuario actual
  ///
  /// Limpia todos los tokens almacenados y notifica al servidor
  ///
  /// Retorna:
  /// - [void] si el logout es exitoso
  /// - Lanza [AppError] si hay problemas de red
  Future<void> logout();

  /// Obtiene el perfil del usuario autenticado
  ///
  /// Retorna:
  /// - [UserEntity] con los datos del usuario
  /// - Lanza [AuthError] si el token es inválido
  /// - Lanza [NetworkError] si hay problemas de conectividad
  Future<UserEntity> getUserProfile();

  /// Obtiene el token almacenado localmente
  ///
  /// Retorna:
  /// - [TokenEntity] si hay un token válido almacenado
  /// - [null] si no hay token o ha expirado
  Future<TokenEntity?> getStoredToken();

  /// Almacena un token de forma segura
  ///
  /// Parámetros:
  /// - [token]: Token a almacenar
  ///
  /// Lanza [StorageError] si no se puede almacenar
  Future<void> storeToken(TokenEntity token);

  /// Elimina el token almacenado
  ///
  /// Lanza [StorageError] si hay problemas al eliminar
  Future<void> clearStoredToken();

  /// Verifica si el usuario está autenticado
  ///
  /// Retorna:
  /// - [true] si hay un token válido
  /// - [false] si no hay token o ha expirado
  Future<bool> isAuthenticated();
}
