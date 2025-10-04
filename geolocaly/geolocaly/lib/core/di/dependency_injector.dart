import 'package:get_it/get_it.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter/foundation.dart';

import '../constants/app_constants.dart';
import '../auth/auth_manager.dart';
import '../storage/secure_storage_service.dart';
import '../services/notification_service.dart';
import '../services/permission_service.dart';
import '../services/location_service.dart';
import '../database/database_helper.dart';
// import '../api/api_client.dart'; // Comentado porque usamos mocks
import '../../data/datasources/remote/auth_remote_datasource.dart';
import '../../data/datasources/remote/location_remote_datasource.dart';
import '../../data/datasources/local/secure_storage_datasource.dart';
import '../../data/datasources/local/hive_local_datasource.dart';
import '../../data/datasources/local/auth_local_datasource.dart';
import '../../data/datasources/local/location_local_datasource.dart';
import '../../data/repositories/auth_repository_local_impl.dart';
import '../../data/repositories/location_repository_local_impl.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../data/repositories/location_repository_impl.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/location_repository.dart';
import '../../presentation/blocs/auth/auth_bloc.dart';
import '../../presentation/blocs/location/location_cubit.dart';
import '../../presentation/blocs/history/history_cubit.dart';
import '../../presentation/blocs/user/user_bloc.dart';

/// Configurador de inyección de dependencias usando GetIt
final GetIt getIt = GetIt.instance;

/// Inicializa todas las dependencias de la aplicación
class DependencyInjector {
  static Future<void> init() async {
    try {
      print('Initializing external dependencies...');
      // Registro de dependencias externas
      await _registerExternalDependencies();

      print('Registering data sources...');
      // Registro de data sources
      _registerDataSources();

      print('Registering repositories...');
      // Registro de repositorios y servicios
      _registerRepositories();

      print('Registering BLoCs...');
      // Registro de BLoCs
      _registerBlocs();

      print('Dependency injection completed successfully');
    } catch (e, stackTrace) {
      print('Error in dependency injection: $e');
      print('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Registra dependencias externas (AuthManager, SecureStorageService, DatabaseHelper)
  static Future<void> _registerExternalDependencies() async {
    // AuthManager singleton
    getIt.registerLazySingleton<AuthManager>(() => AuthManager());

    // SecureStorageService
    getIt.registerLazySingleton<SecureStorageService>(
      () => SecureStorageService(),
    );

    // DatabaseHelper para SQLite
    getIt.registerLazySingleton<DatabaseHelper>(() => DatabaseHelper());

    // NotificationService
    getIt.registerLazySingleton<NotificationService>(
      () => NotificationService(),
    );

    // PermissionService
    getIt.registerLazySingleton<PermissionService>(() => PermissionService());

    // ApiClient que usa AuthManager y SecureStorageService
    // Comentado porque ahora usamos mock implementations
    // getIt.registerLazySingleton<ApiClient>(
    //   () => ApiClient(getIt<AuthManager>(), getIt<SecureStorageService>()),
    // );

    // Configuración de FlutterSecureStorage (para compatibilidad)
    const secureStorage = FlutterSecureStorage(
      aOptions: AndroidOptions(encryptedSharedPreferences: true),
    );
    getIt.registerLazySingleton<FlutterSecureStorage>(() => secureStorage);

    // Inicialización de Hive
    await Hive.initFlutter();

    // Abrir box de historial de ubicaciones
    final locationBox = await Hive.openBox(AppConstants.locationBoxName);
    getIt.registerLazySingleton<Box>(() => locationBox);
  }

  /// Registra todos los data sources
  static void _registerDataSources() {
    // Remote data sources - ahora usando mock con datos reales del usuario
    getIt.registerLazySingleton<AuthRemoteDataSource>(
      () => AuthRemoteDataSourceImpl(getIt<SecureStorageDataSource>()),
    );

    getIt.registerLazySingleton<LocationRemoteDataSource>(
      () => LocationRemoteDataSourceImpl(),
    );

    // Local data sources - SQLite
    getIt.registerLazySingleton<AuthLocalDataSource>(
      () => AuthLocalDataSourceImpl(getIt<DatabaseHelper>()),
    );

    getIt.registerLazySingleton<LocationLocalDataSource>(
      () => LocationLocalDataSourceImpl(getIt<DatabaseHelper>()),
    );

    // Local data sources - SecureStorage y Hive
    getIt.registerLazySingleton<SecureStorageDataSource>(
      () => SecureStorageDataSourceImpl(getIt<SecureStorageService>()),
    );

    getIt.registerLazySingleton<HiveLocalDataSource>(
      () => HiveLocalDataSourceImpl(getIt<Box>()),
    );
  }

  /// Registra todos los repositorios
  static void _registerRepositories() {
    // Usar implementación según la plataforma
    if (kIsWeb) {
      // Para web: usar implementación mock que funciona
      getIt.registerLazySingleton<AuthRepository>(
        () => AuthRepositoryImpl(
          remoteDataSource: getIt<AuthRemoteDataSource>(),
          secureStorageDataSource: getIt<SecureStorageDataSource>(),
        ),
      );

      getIt.registerLazySingleton<LocationRepository>(
        () => LocationRepositoryImpl(
          remoteDataSource: getIt<LocationRemoteDataSource>(),
          localDataSource: getIt<HiveLocalDataSource>(),
        ),
      );
    } else {
      // Para móvil: usar implementación SQLite
      getIt.registerLazySingleton<AuthRepository>(
        () => AuthRepositoryLocalImpl(
          localDataSource: getIt<AuthLocalDataSource>(),
          secureStorageDataSource: getIt<SecureStorageDataSource>(),
        ),
      );

      getIt.registerLazySingleton<LocationRepository>(
        () => LocationRepositoryLocalImpl(
          localDataSource: getIt<LocationLocalDataSource>(),
          secureStorageDataSource: getIt<SecureStorageDataSource>(),
        ),
      );
    }

    // LocationService (registrar después de LocationRepository)
    getIt.registerLazySingleton<LocationService>(
      () => LocationService(
        getIt<LocationRepository>(),
        getIt<NotificationService>(),
      ),
    );
  }

  /// Registra todos los BLoCs y Cubits
  static void _registerBlocs() {
    // AuthBloc - Singleton para mantener estado global de autenticación con AuthManager
    getIt.registerLazySingleton<AuthBloc>(
      () => AuthBloc(getIt<AuthRepository>(), getIt<AuthManager>()),
    );

    // LocationCubit - Singleton para gestión global de ubicación
    getIt.registerLazySingleton<LocationCubit>(
      () => LocationCubit(
        getIt<LocationRepository>(),
        getIt<LocationService>(),
        getIt<NotificationService>(),
      ),
    );

    // HistoryCubit - Factory para métricas de historial (multiple instances)
    getIt.registerFactory<HistoryCubit>(
      () => HistoryCubit(getIt<LocationRepository>()),
    );

    // UserBloc - Singleton para perfil de usuario
    getIt.registerLazySingleton<UserBloc>(
      () => UserBloc(getIt<AuthRepository>()),
    );
  }

  /// Limpia todas las dependencias registradas
  static Future<void> reset() async {
    await getIt.reset();
  }
}
