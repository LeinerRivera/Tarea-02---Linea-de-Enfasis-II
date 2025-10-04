import 'package:dio/dio.dart';
import '../constants/app_constants.dart';
import '../auth/auth_manager.dart';
import '../storage/secure_storage_service.dart';

/// Cliente HTTP principal con interceptores de autenticación
class ApiClient {
  late final Dio _dio;
  final AuthManager _authManager;
  final SecureStorageService _storage;

  ApiClient(this._authManager, this._storage) {
    _dio = Dio(
      BaseOptions(
        baseUrl: AppConstants.apiBaseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    _setupInterceptors();
  }

  Dio get dio => _dio;

  void _setupInterceptors() {
    // Interceptor para agregar token de autorización
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          // Excluir rutas que no requieren autenticación
          final noAuthRoutes = ['/auth/login', '/auth/register'];
          final requiresAuth = !noAuthRoutes.contains(options.path);

          if (requiresAuth) {
            try {
              final token = await _storage.getAccessToken();
              if (token != null && token.isNotEmpty) {
                options.headers['Authorization'] = 'Bearer $token';
              }
            } catch (e) {
              // Si no se puede obtener el token, continuar sin él
              // La API retornará 401 si es requerido
            }
          }

          handler.next(options);
        },
        onResponse: (response, handler) {
          handler.next(response);
        },
        onError: (error, handler) async {
          // Manejar respuestas 401 (token expirado o inválido)
          if (error.response?.statusCode == 401) {
            // Notificar al AuthManager sobre el error de autenticación
            _authManager.notifyAuthError();

            // Limpiar tokens locales
            await _storage.deleteAccessToken();
            await _storage.deleteExpiresIn();
          }

          handler.next(error);
        },
      ),
    );

    // Interceptor de logging (solo en debug)
    if (AppConstants.isDebugMode) {
      _dio.interceptors.add(
        LogInterceptor(
          requestBody: true,
          responseBody: true,
          error: true,
          requestHeader: false, // No loguear headers por seguridad
          responseHeader: false,
        ),
      );
    }
  }

  /// Método para hacer requests GET
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _dio.get<T>(
      path,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
    );
  }

  /// Método para hacer requests POST
  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _dio.post<T>(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
    );
  }

  /// Método para hacer requests PUT
  Future<Response<T>> put<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _dio.put<T>(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
    );
  }

  /// Método para hacer requests DELETE
  Future<Response<T>> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _dio.delete<T>(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
    );
  }

  /// Cerrar conexiones
  void close() {
    _dio.close();
  }
}
