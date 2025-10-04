import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'dart:io' show Platform;

/// Servicio para manejo de notificaciones locales
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;

  /// Inicializa el servicio de notificaciones
  Future<bool> initialize() async {
    if (_isInitialized) return true;

    try {
      // Configuración para Android
      const AndroidInitializationSettings androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      // Configuración para iOS
      const DarwinInitializationSettings iosSettings =
          DarwinInitializationSettings(
            requestAlertPermission: true,
            requestBadgePermission: true,
            requestSoundPermission: true,
          );

      // Configuración general
      const InitializationSettings initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      // Inicializar plugin
      final bool? result = await _notificationsPlugin.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );

      _isInitialized = result ?? false;

      // Solicitar permisos en Android 13+
      if (!kIsWeb && Platform.isAndroid) {
        await _requestAndroidPermissions();
      }

      return _isInitialized;
    } catch (e) {
      debugPrint('Error inicializando notificaciones: $e');
      return false;
    }
  }

  /// Solicita permisos para Android 13+
  Future<void> _requestAndroidPermissions() async {
    try {
      final AndroidFlutterLocalNotificationsPlugin? androidPlugin =
          _notificationsPlugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >();

      if (androidPlugin != null) {
        await androidPlugin.requestNotificationsPermission();
        await androidPlugin.requestExactAlarmsPermission();
      }
    } catch (e) {
      debugPrint('Error solicitando permisos Android: $e');
    }
  }

  /// Maneja taps en notificaciones
  void _onNotificationTapped(NotificationResponse response) {
    debugPrint('Notificación tocada: ${response.payload}');
    // Aquí puedes manejar navegación basada en el payload
  }

  /// Muestra notificación de tracking iniciado
  Future<void> showTrackingStarted() async {
    if (!_isInitialized) return;

    const NotificationDetails notificationDetails = NotificationDetails(
      android: AndroidNotificationDetails(
        'tracking_channel',
        'Tracking de Ubicación',
        channelDescription: 'Notificaciones de seguimiento de ubicación',
        importance: Importance.low,
        priority: Priority.low,
        icon: '@mipmap/ic_launcher',
        color: Color(0xFF2196F3),
      ),
      iOS: DarwinNotificationDetails(categoryIdentifier: 'tracking_category'),
    );

    await _notificationsPlugin.show(
      1,
      'GeoLocaly - Tracking Iniciado',
      'El seguimiento de ubicación está activo',
      notificationDetails,
      payload: 'tracking_started',
    );
  }

  /// Muestra notificación de tracking detenido
  Future<void> showTrackingStopped() async {
    if (!_isInitialized) return;

    const NotificationDetails notificationDetails = NotificationDetails(
      android: AndroidNotificationDetails(
        'tracking_channel',
        'Tracking de Ubicación',
        channelDescription: 'Notificaciones de seguimiento de ubicación',
        importance: Importance.low,
        priority: Priority.low,
        icon: '@mipmap/ic_launcher',
        color: Color(0xFF9E9E9E),
      ),
      iOS: DarwinNotificationDetails(categoryIdentifier: 'tracking_category'),
    );

    await _notificationsPlugin.show(
      2,
      'GeoLocaly - Tracking Detenido',
      'El seguimiento de ubicación se ha pausado',
      notificationDetails,
      payload: 'tracking_stopped',
    );
  }

  /// Muestra notificación de sincronización exitosa
  Future<void> showSyncSuccess(int locationCount) async {
    if (!_isInitialized) return;

    const NotificationDetails notificationDetails = NotificationDetails(
      android: AndroidNotificationDetails(
        'sync_channel',
        'Sincronización',
        channelDescription: 'Notificaciones de sincronización con servidor',
        importance: Importance.low,
        priority: Priority.low,
        icon: '@mipmap/ic_launcher',
        color: Color(0xFF4CAF50),
      ),
      iOS: DarwinNotificationDetails(categoryIdentifier: 'sync_category'),
    );

    await _notificationsPlugin.show(
      3,
      'Sincronización Exitosa',
      locationCount == 1
          ? 'Se sincronizó 1 ubicación'
          : 'Se sincronizaron $locationCount ubicaciones',
      notificationDetails,
      payload: 'sync_success',
    );
  }

  /// Muestra notificación de error de sincronización
  Future<void> showSyncError(int pendingCount) async {
    if (!_isInitialized) return;

    const NotificationDetails notificationDetails = NotificationDetails(
      android: AndroidNotificationDetails(
        'sync_channel',
        'Sincronización',
        channelDescription: 'Notificaciones de sincronización con servidor',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        icon: '@mipmap/ic_launcher',
        color: Color(0xFFFF9800),
      ),
      iOS: DarwinNotificationDetails(categoryIdentifier: 'sync_category'),
    );

    await _notificationsPlugin.show(
      4,
      'Error de Sincronización',
      pendingCount == 1
          ? 'Hay 1 ubicación pendiente de sincronizar'
          : 'Hay $pendingCount ubicaciones pendientes de sincronizar',
      notificationDetails,
      payload: 'sync_error',
    );
  }

  /// Muestra notificación de nueva ubicación registrada
  Future<void> showNewLocation(double latitude, double longitude) async {
    if (!_isInitialized) return;

    const NotificationDetails notificationDetails = NotificationDetails(
      android: AndroidNotificationDetails(
        'location_channel',
        'Nuevas Ubicaciones',
        channelDescription: 'Notificaciones de nuevas ubicaciones registradas',
        importance: Importance.min,
        priority: Priority.min,
        icon: '@mipmap/ic_launcher',
        color: Color(0xFF2196F3),
        showWhen: true,
      ),
      iOS: DarwinNotificationDetails(categoryIdentifier: 'location_category'),
    );

    await _notificationsPlugin.show(
      5,
      'Nueva Ubicación Registrada',
      'Lat: ${latitude.toStringAsFixed(4)}, Lng: ${longitude.toStringAsFixed(4)}',
      notificationDetails,
      payload: 'new_location',
    );
  }

  /// Cancela todas las notificaciones
  Future<void> cancelAll() async {
    if (!_isInitialized) return;
    await _notificationsPlugin.cancelAll();
  }

  /// Cancela una notificación específica
  Future<void> cancel(int id) async {
    if (!_isInitialized) return;
    await _notificationsPlugin.cancel(id);
  }

  /// Verifica si las notificaciones están habilitadas
  Future<bool> areNotificationsEnabled() async {
    if (!_isInitialized) return false;

    try {
      if (!kIsWeb && Platform.isAndroid) {
        final AndroidFlutterLocalNotificationsPlugin? androidPlugin =
            _notificationsPlugin
                .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin
                >();

        if (androidPlugin != null) {
          return await androidPlugin.areNotificationsEnabled() ?? false;
        }
      }
      return true; // Asumir habilitadas en iOS y otras plataformas
    } catch (e) {
      debugPrint('Error verificando estado de notificaciones: $e');
      return false;
    }
  }

  /// Limpia recursos del servicio
  Future<void> dispose() async {
    await cancelAll();
    _isInitialized = false;
  }
}
