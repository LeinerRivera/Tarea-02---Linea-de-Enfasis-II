import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart'
    as permission_handler;

/// Servicio para manejar permisos de ubicación de manera inteligente
class PermissionService {
  /// Verifica si tenemos permiso de ubicación
  Future<bool> hasLocationPermission() async {
    final status = await permission_handler.Permission.location.status;
    return status.isGranted;
  }

  /// Solicita permiso de ubicación
  Future<permission_handler.PermissionStatus> requestLocationPermission() {
    return permission_handler.Permission.location.request();
  }

  /// Asegura que tengamos permiso de ubicación con rationale y manejo de estados
  Future<bool> ensureLocationPermission(
    BuildContext context, {
    String rationaleTitle = 'Permiso de ubicación',
    String rationaleMessage =
        'Esta aplicación necesita acceso a tu ubicación para mostrar tu posición en el mapa y guardar tus rutas.',
  }) async {
    final status = await permission_handler.Permission.location.status;

    if (status.isPermanentlyDenied) {
      await _showPermanentlyDeniedDialog(
        context,
        rationaleTitle,
        rationaleMessage,
      );
      return false;
    }

    if (status.isDenied) {
      // Mostrar rationale antes de solicitar
      final shouldRequest = await _showRationaleDialog(
        context,
        rationaleTitle,
        rationaleMessage,
      );
      if (!shouldRequest) {
        return false;
      }
    }

    if (!status.isGranted) {
      final newStatus = await requestLocationPermission();
      return newStatus.isGranted;
    }

    return true;
  }

  /// Muestra diálogo explicando por qué necesitamos el permiso
  Future<bool> _showRationaleDialog(
    BuildContext context,
    String title,
    String message,
  ) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder:
          (context) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('No permitir'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Permitir'),
              ),
            ],
          ),
    );
    return result ?? false;
  }

  /// Muestra diálogo cuando el permiso está permanentemente denegado
  Future<void> _showPermanentlyDeniedDialog(
    BuildContext context,
    String title,
    String message,
  ) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder:
          (context) => AlertDialog(
            title: Text(title),
            content: Text(
              '$message\n\nEl permiso ha sido denegado permanentemente. Para usar esta función, debes habilitar el permiso en la configuración de la aplicación.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancelar'),
              ),
              TextButton(
                onPressed: () async {
                  Navigator.of(context).pop();
                  await openAppSettings();
                },
                child: const Text('Abrir configuración'),
              ),
            ],
          ),
    );
  }

  /// Muestra mensaje de error de permisos
  void showPermissionError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        action: SnackBarAction(
          label: 'Configuración',
          textColor: Colors.white,
          onPressed: () => openAppSettings(),
        ),
      ),
    );
  }

  /// Verifica si el servicio de GPS está habilitado
  Future<bool> isLocationServiceEnabled() async {
    // Este método requiere el paquete geolocator
    // Por ahora retornamos true, pero se debería implementar
    return true;
  }

  /// Muestra diálogo para habilitar GPS
  Future<bool> showLocationServiceDialog(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder:
          (context) => AlertDialog(
            title: const Text('GPS deshabilitado'),
            content: const Text(
              'El servicio de ubicación (GPS) está deshabilitado. Por favor, habilítalo para usar esta función.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancelar'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Habilitar'),
              ),
            ],
          ),
    );
    return result ?? false;
  }

  /// Verifica permisos y GPS antes de usar ubicación
  Future<bool> checkLocationPermissionAndService(BuildContext context) async {
    // Verificar GPS
    final isServiceEnabled = await isLocationServiceEnabled();
    if (!isServiceEnabled) {
      final enableService = await showLocationServiceDialog(context);
      if (!enableService) {
        return false;
      }
      // Aquí deberíamos volver a verificar si se habilitó
      // pero por simplicidad asumimos que sí
    }

    // Verificar permisos
    return await ensureLocationPermission(context);
  }

  /// Muestra un diálogo de confirmación antes de solicitar permisos por primera vez
  Future<bool> showFirstTimePermissionDialog(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder:
          (context) => AlertDialog(
            title: const Text('Bienvenido a GeoLocaly'),
            content: const Text(
              'Para brindarte la mejor experiencia, necesitamos acceso a tu ubicación para:\n\n'
              '• Mostrar tu posición actual en el mapa\n'
              '• Registrar tus rutas y movimientos\n'
              '• Calcular distancias recorridas\n\n'
              '¿Nos permites acceder a tu ubicación?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('No permitir'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Permitir'),
              ),
            ],
          ),
    );
    return result ?? false;
  }

  /// Obtiene el estado actual del permiso de ubicación
  Future<permission_handler.PermissionStatus>
  getLocationPermissionStatus() async {
    return await permission_handler.Permission.location.status;
  }

  /// Abre la configuración de la aplicación
  Future<bool> openAppSettings() async {
    try {
      return await permission_handler.openAppSettings();
    } catch (e) {
      return false;
    }
  }

  /// Verifica permisos para nuevos dispositivos o reinstalaciones
  Future<bool> checkLocationPermissionForNewDevice(BuildContext context) async {
    final status = await permission_handler.Permission.location.status;

    if (status == permission_handler.PermissionStatus.denied) {
      return await showFirstTimePermissionDialog(context);
    }

    return await ensureLocationPermission(context);
  }

  /// Obtiene una descripción legible del estado del permiso
  String getPermissionStatusDescription(
    permission_handler.PermissionStatus status,
  ) {
    switch (status) {
      case permission_handler.PermissionStatus.granted:
        return 'Permiso concedido';
      case permission_handler.PermissionStatus.denied:
        return 'Permiso negado';
      case permission_handler.PermissionStatus.restricted:
        return 'Permiso restringido';
      case permission_handler.PermissionStatus.limited:
        return 'Permiso limitado';
      case permission_handler.PermissionStatus.permanentlyDenied:
        return 'Permiso bloqueado permanentemente';
      case permission_handler.PermissionStatus.provisional:
        return 'Permiso provisional';
    }
  }
}
