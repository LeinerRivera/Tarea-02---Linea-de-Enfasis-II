import 'dart:async';

/// Gestor global de eventos de autenticación
class AuthManager {
  static final AuthManager _instance = AuthManager._internal();
  factory AuthManager() => _instance;
  AuthManager._internal();

  // StreamController para notificaciones de eventos de auth
  final StreamController<AuthEvent> _authEventController =
      StreamController<AuthEvent>.broadcast();

  /// Stream para escuchar eventos de autenticación
  Stream<AuthEvent> get authEvents => _authEventController.stream;

  /// Notificar error de autenticación (401, token expirado, etc.)
  void notifyAuthError() {
    _authEventController.add(AuthEvent.unauthorized);
  }

  /// Notificar cierre de sesión exitoso
  void notifyLogout() {
    _authEventController.add(AuthEvent.loggedOut);
  }

  /// Notificar inicio de sesión exitoso
  void notifyLogin() {
    _authEventController.add(AuthEvent.loggedIn);
  }

  /// Notificar expiración de token
  void notifyTokenExpired() {
    _authEventController.add(AuthEvent.tokenExpired);
  }

  /// Cerrar el stream (llamar en dispose de la app)
  void dispose() {
    _authEventController.close();
  }
}

/// Eventos de autenticación que puede emitir AuthManager
enum AuthEvent {
  /// Usuario autenticado correctamente
  loggedIn,

  /// Usuario cerró sesión
  loggedOut,

  /// Token expirado o inválido
  tokenExpired,

  /// Error de autorización (401)
  unauthorized,
}
