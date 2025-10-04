import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'core/di/dependency_injector.dart';
import 'core/constants/app_constants.dart';
import 'presentation/blocs/auth/auth_bloc.dart';
import 'presentation/blocs/auth/auth_event.dart';
import 'presentation/blocs/auth/auth_state.dart';
import 'presentation/blocs/location/location_cubit.dart';
import 'presentation/blocs/user/user_bloc.dart';
import 'presentation/screens/auth/login_screen.dart';
import 'presentation/screens/home/new_home_screen.dart';
import 'presentation/screens/settings/notification_settings_screen.dart';

void main() async {
  try {
    WidgetsFlutterBinding.ensureInitialized();

    print('🚀 Starting app initialization...');

    // Inicializar Hive con manejo de errores
    try {
      await Hive.initFlutter();
      print('✅ Hive initialized successfully');
    } catch (e) {
      print('❌ Error initializing Hive: $e');
      // Continuar sin Hive si es necesario
    }

    // Inicializar inyección de dependencias con manejo de errores
    try {
      await DependencyInjector.init();
      print('✅ Dependency injection initialized successfully');
    } catch (e) {
      print('❌ Error initializing dependencies: $e');
      // Continuar con inicialización básica si es necesario
    }

    print('🎯 Running app...');
    runApp(const GeoLocalyApp());
  } catch (e, stackTrace) {
    print('💥 Fatal error in main: $e');
    print('📍 Stack trace: $stackTrace');

    // Ejecutar app de emergencia con mensaje de error
    runApp(
      MaterialApp(
        title: 'GeoLocaly Error',
        home: Scaffold(
          appBar: AppBar(
            title: const Text('Error de Inicialización'),
            backgroundColor: Colors.red,
          ),
          body: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 64, color: Colors.red),
                const SizedBox(height: 16),
                const Text(
                  'Error al inicializar la aplicación',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text(
                  'Error: $e',
                  style: const TextStyle(fontSize: 14),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () {
                    // Reintentar inicialización
                    main();
                  },
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class GeoLocalyApp extends StatelessWidget {
  const GeoLocalyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        // AuthBloc - Manejo global de autenticación
        BlocProvider<AuthBloc>(
          create: (context) => getIt<AuthBloc>()..add(const CheckAuthStatus()),
        ),
        // LocationCubit - Manejo global de geolocalización
        BlocProvider<LocationCubit>(
          create: (context) => getIt<LocationCubit>(),
        ),
        // UserBloc - Manejo del perfil de usuario
        BlocProvider<UserBloc>(create: (context) => getIt<UserBloc>()),
      ],
      child: MaterialApp(
        title: AppConstants.appName,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.blue,
            brightness: Brightness.light,
          ),
          appBarTheme: const AppBarTheme(centerTitle: true, elevation: 0),
        ),
        home: const AuthWrapper(),
        routes: {
          '/notification-settings':
              (context) => const NotificationSettingsScreen(),
        },
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}

/// Widget que maneja la navegación basada en el estado de autenticación
class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  @override
  void initState() {
    super.initState();
    _setupAuthListener();
  }

  /// Configura el listener de AuthBloc para manejar logout
  void _setupAuthListener() {
    context.read<AuthBloc>().stream.listen((state) {
      if (state is AuthUnauthenticated) {
        // Detener tracking al hacer logout
        final locationCubit = context.read<LocationCubit>();
        locationCubit.stopTracking();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        switch (state.runtimeType) {
          case AuthInitial:
          case AuthLoading:
            return const SplashScreen();

          case AuthAuthenticated:
            return const NewHomeScreen();

          case AuthUnauthenticated:
            return const LoginScreen();

          case AuthError:
            final error = state as AuthError;
            return ErrorScreen(message: error.message);

          default:
            return const LoginScreen();
        }
      },
    );
  }
}

/// Pantalla de carga inicial
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.primary,
      body: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.location_on, size: 80, color: Colors.white),
            SizedBox(height: 24),
            Text(
              AppConstants.appName,
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            SizedBox(height: 16),
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pantalla de error
class ErrorScreen extends StatelessWidget {
  final String message;

  const ErrorScreen({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Error'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text(
                'Ha ocurrido un error',
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                style: Theme.of(context).textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  // Reintentar verificación de autenticación
                  context.read<AuthBloc>().add(const CheckAuthStatus());
                },
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
