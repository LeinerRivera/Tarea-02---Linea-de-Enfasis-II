import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/repositories/auth_repository.dart';
import '../../../domain/entities/user_entity.dart';
import '../../../core/auth/auth_manager.dart' as core;
import 'auth_event.dart';
import 'auth_state.dart';

/// BLoC para manejo de autenticación global con integración a AuthManager
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository _authRepository;
  final core.AuthManager _authManager;
  late StreamSubscription<core.AuthEvent> _authManagerSubscription;

  AuthBloc(this._authRepository, this._authManager)
    : super(const AuthInitial()) {
    // Registrar manejadores de eventos
    on<CheckAuthStatus>(_onCheckAuthStatus);
    on<LoginRequested>(_onLoginRequested);
    on<RegisterRequested>(_onRegisterRequested);
    on<LogoutRequested>(_onLogoutRequested);

    // Escuchar eventos de AuthManager (401, token expirado, etc.)
    _authManagerSubscription = _authManager.authEvents.listen((authEvent) {
      switch (authEvent) {
        case core.AuthEvent.unauthorized:
        case core.AuthEvent.tokenExpired:
          // Forzar logout cuando hay error de autorización o token expirado
          add(const LogoutRequested());
          break;
        case core.AuthEvent.loggedOut:
          // El usuario cerró sesión - no hacer nada aquí, se maneja en _onLogoutRequested
          break;
        case core.AuthEvent.loggedIn:
          // Usuario autenticado, verificar estado
          add(const CheckAuthStatus());
          break;
      }
    });
  }

  /// Verifica el estado de autenticación al iniciar la app
  Future<void> _onCheckAuthStatus(
    CheckAuthStatus event,
    Emitter<AuthState> emit,
  ) async {
    try {
      emit(const AuthLoading());

      // Verificar si hay un token válido almacenado
      final token = await _authRepository.getStoredToken();

      if (token != null && token.isValid) {
        // Token válido, obtener perfil de usuario
        final user = await _authRepository.getUserProfile();
        emit(AuthAuthenticated(user));
      } else {
        // No hay token válido
        emit(const AuthUnauthenticated());
      }
    } catch (error) {
      emit(
        const AuthError(
          message: 'Error al verificar autenticación',
          errorCode: 'CHECK_AUTH_ERROR',
        ),
      );
    }
  }

  /// Maneja la solicitud de login
  Future<void> _onLoginRequested(
    LoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    try {
      emit(const AuthLoading());

      // Realizar login
      final token = await _authRepository.login(
        email: event.email,
        password: event.password,
      );

      // Almacenar token de forma segura
      await _authRepository.storeToken(token);

      // Obtener perfil de usuario
      final user = await _authRepository.getUserProfile();

      emit(AuthAuthenticated(user));
    } catch (error) {
      emit(
        const AuthError(
          message: 'Error durante el login. Verifica tus credenciales.',
          errorCode: 'LOGIN_ERROR',
        ),
      );
    }
  }

  /// Maneja la solicitud de registro
  Future<void> _onRegisterRequested(
    RegisterRequested event,
    Emitter<AuthState> emit,
  ) async {
    try {
      emit(const AuthLoading());

      // Realizar registro
      final user = await _authRepository.register(
        name: event.name,
        email: event.email,
        phone: event.phone,
        password: event.password,
      );

      // Después del registro exitoso, hacer login automático
      final token = await _authRepository.login(
        email: event.email,
        password: event.password,
      );

      // Almacenar token
      await _authRepository.storeToken(token);

      emit(AuthAuthenticated(user));
    } catch (error) {
      emit(
        const AuthError(
          message: 'Error durante el registro. Verifica los datos.',
          errorCode: 'REGISTER_ERROR',
        ),
      );
    }
  }

  /// Maneja la solicitud de logout
  Future<void> _onLogoutRequested(
    LogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    try {
      emit(const AuthLoading());

      // Realizar logout (limpiar token del servidor)
      await _authRepository.logout();

      emit(const AuthUnauthenticated());
    } catch (error) {
      // Incluso si hay error en el server, limpiar sesión local
      emit(const AuthUnauthenticated());
    }
  }

  /// Obtiene el usuario actual si está autenticado
  UserEntity? get currentUser {
    final currentState = state;
    if (currentState is AuthAuthenticated) {
      return currentState.user;
    }
    return null;
  }

  /// Verifica si el usuario está autenticado
  bool get isAuthenticated => state is AuthAuthenticated;

  @override
  Future<void> close() {
    _authManagerSubscription.cancel();
    return super.close();
  }
}
