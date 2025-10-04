import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/repositories/auth_repository.dart';
import '../../../domain/entities/user_entity.dart';
import 'user_event.dart';
import 'user_state.dart';

/// BLoC para manejo del perfil de usuario
class UserBloc extends Bloc<UserEvent, UserState> {
  final AuthRepository _authRepository;

  UserBloc(this._authRepository) : super(const UserInitial()) {
    // Registrar manejadores de eventos
    on<LoadUserProfile>(_onLoadUserProfile);
    on<UpdateUserProfile>(_onUpdateUserProfile);
    on<RefreshUserProfile>(_onRefreshUserProfile);
  }

  /// Carga el perfil del usuario autenticado
  Future<void> _onLoadUserProfile(
    LoadUserProfile event,
    Emitter<UserState> emit,
  ) async {
    try {
      emit(const UserLoading());

      final user = await _authRepository.getUserProfile();
      emit(UserLoaded(user));
    } catch (error) {
      emit(
        UserError(
          message: 'Error al cargar perfil de usuario',
          errorCode: 'LOAD_PROFILE_ERROR',
        ),
      );
    }
  }

  /// Actualiza el perfil del usuario (placeholder - no implementado en backend)
  Future<void> _onUpdateUserProfile(
    UpdateUserProfile event,
    Emitter<UserState> emit,
  ) async {
    try {
      emit(const UserLoading());

      // TODO: Implementar cuando el backend tenga endpoint de actualización
      // Por ahora, simular actualización exitosa

      // Obtener perfil actualizado
      final user = await _authRepository.getUserProfile();
      emit(UserLoaded(user));
    } catch (error) {
      emit(
        const UserError(
          message: 'Error al actualizar perfil',
          errorCode: 'UPDATE_PROFILE_ERROR',
        ),
      );
    }
  }

  /// Refresca el perfil del usuario desde el servidor
  Future<void> _onRefreshUserProfile(
    RefreshUserProfile event,
    Emitter<UserState> emit,
  ) async {
    try {
      final user = await _authRepository.getUserProfile();
      emit(UserLoaded(user));
    } catch (error) {
      emit(
        UserError(
          message: 'Error al refrescar perfil',
          errorCode: 'REFRESH_PROFILE_ERROR',
        ),
      );
    }
  }

  /// Obtiene el usuario actual si está cargado
  UserEntity? get currentUser {
    final currentState = state;
    if (currentState is UserLoaded) {
      return currentState.user;
    }
    return null;
  }

  /// Verifica si hay datos de usuario cargados
  bool get hasUserData => state is UserLoaded;
}
