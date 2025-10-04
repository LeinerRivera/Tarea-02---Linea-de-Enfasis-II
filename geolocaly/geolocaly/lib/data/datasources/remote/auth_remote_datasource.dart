import '../../models/user_model.dart';
import '../../models/token_model.dart';
import '../local/secure_storage_datasource.dart';

/// Data source remoto para operaciones de autenticación
abstract class AuthRemoteDataSource {
  /// Registra un nuevo usuario
  Future<UserModel> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  });

  /// Inicia sesión con email y contraseña
  Future<TokenModel> login({required String email, required String password});

  /// Cierra la sesión del usuario
  Future<void> logout();

  /// Obtiene el perfil del usuario autenticado
  Future<UserModel> getUserProfile();
}

/// Implementación del data source remoto de autenticación (Mock)
class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final SecureStorageDataSource _secureStorage;

  // Simulamos una base de datos de usuarios registrados
  static final Map<String, Map<String, dynamic>> _users = {};

  AuthRemoteDataSourceImpl(this._secureStorage);

  @override
  Future<UserModel> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    // Simular delay de red
    await Future.delayed(const Duration(seconds: 1));

    // Verificar si el usuario ya existe
    if (_users.containsKey(email)) {
      throw Exception('El email ya está registrado');
    }

    // Crear nuevo usuario
    final userId = DateTime.now().millisecondsSinceEpoch.toString();
    final userData = {
      'id': userId,
      'name': name,
      'email': email,
      'phone': phone,
      'password': password, // En prod esto estaría hasheado
      'createdAt': DateTime.now().toIso8601String(),
    };

    // Almacenar usuario en la "base de datos" mock
    _users[email] = userData;

    return UserModel.fromJson(userData);
  }

  @override
  Future<TokenModel> login({
    required String email,
    required String password,
  }) async {
    // Simular delay de red
    await Future.delayed(const Duration(seconds: 1));

    // Verificar si el usuario existe
    if (!_users.containsKey(email)) {
      throw Exception('Usuario no encontrado');
    }

    final userData = _users[email]!;

    // Verificar contraseña
    if (userData['password'] != password) {
      throw Exception('Contraseña incorrecta');
    }

    // Almacenar datos del usuario logueado
    await _secureStorage.storeUserId(userData['id'] as String);

    // Simular login exitoso
    final tokenData = {
      'access_token': 'mock_jwt_token_${DateTime.now().millisecondsSinceEpoch}',
      'token_type': 'Bearer',
      'expires_in': 3600, // 1 hora
      'issued_at': DateTime.now().toIso8601String(),
    };

    return TokenModel.fromJson(tokenData);
  }

  @override
  Future<void> logout() async {
    // Simular delay de red
    await Future.delayed(const Duration(milliseconds: 300));

    // En una implementación real, invalidaríamos el token en el servidor
    print('Mock: Usuario deslogueado del servidor');
  }

  @override
  Future<UserModel> getUserProfile() async {
    // Simular delay de red
    await Future.delayed(const Duration(milliseconds: 500));

    // Obtener ID del usuario logueado
    final userId = await _secureStorage.getUserId();

    if (userId == null) {
      throw Exception('Usuario no autenticado');
    }

    // Buscar datos del usuario por ID
    Map<String, dynamic>? userData;
    for (final user in _users.values) {
      if (user['id'] == userId) {
        userData = user;
        break;
      }
    }

    if (userData == null) {
      throw Exception('Usuario no encontrado');
    }

    // Remover contraseña del perfil
    final profileData = Map<String, dynamic>.from(userData);
    profileData.remove('password');

    return UserModel.fromJson(profileData);
  }
}
