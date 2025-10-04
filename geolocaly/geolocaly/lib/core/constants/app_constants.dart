import 'package:flutter/foundation.dart';

/// Constantes de la aplicación GeoLocaly
class AppConstants {
  // URLs del Backend
  static const String baseUrl =
      'https://api.geolocaly.com'; // TODO: Reemplazar con URL real
  static const String apiBaseUrl = baseUrl; // Alias para ApiClient

  // Configuración de debug
  static bool get isDebugMode => kDebugMode;

  // Endpoints de API
  static const String registerEndpoint = '/auth/register';
  static const String loginEndpoint = '/auth/login';
  static const String logoutEndpoint = '/auth/logout';
  static const String userProfileEndpoint = '/me';
  static const String locationHistoryEndpoint = '/locations';
  static const String postLocationEndpoint = '/locations';

  // Claves de almacenamiento seguro
  static const String tokenKey = 'auth_token';
  static const String userIdKey = 'user_id';

  // Configuración de Hive
  static const String locationBoxName = 'location_history';

  // Configuración de geolocalización
  static const Duration locationUpdateInterval = Duration(seconds: 20);
  static const int maxLocationHistoryRecords = 100;

  // Configuración de timeouts
  static const Duration httpTimeout = Duration(seconds: 30);
  static const Duration locationTimeout = Duration(seconds: 15);

  // Configuración de precisión de ubicación
  static const double locationAccuracy = 10.0; // metros

  // Configuración de la aplicación
  static const String appName = 'GeoLocaly';
  static const String appVersion = '1.0.0';

  // Configuración de autenticación
  static const Duration tokenValidityDuration = Duration(hours: 24);

  // Mensajes por defecto
  static const String defaultErrorMessage = 'Ha ocurrido un error inesperado';
  static const String noInternetMessage = 'No hay conexión a internet';
  static const String locationPermissionDeniedMessage =
      'Permiso de ubicación denegado';
  static const String locationServiceDisabledMessage =
      'Servicio de ubicación deshabilitado';
}
