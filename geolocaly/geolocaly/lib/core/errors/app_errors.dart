import 'package:equatable/equatable.dart';

/// Clase base para todos los errores de la aplicación
abstract class AppError extends Equatable implements Exception {
  final String message;
  final String? code;
  final dynamic details;

  const AppError({required this.message, this.code, this.details});

  @override
  List<Object?> get props => [message, code, details];

  @override
  String toString() => 'AppError(message: $message, code: $code)';
}

/// Errores de servidor (5xx)
class ServerError extends AppError {
  const ServerError({required super.message, super.code, super.details});
}

/// Errores de cliente (4xx)
class ClientError extends AppError {
  const ClientError({required super.message, super.code, super.details});
}

/// Errores de red (sin conexión, timeout, etc.)
class NetworkError extends AppError {
  const NetworkError({required super.message, super.code, super.details});
}

/// Errores de autenticación
class AuthError extends AppError {
  const AuthError({required super.message, super.code, super.details});
}

/// Errores de ubicación
class LocationError extends AppError {
  const LocationError({required super.message, super.code, super.details});
}

/// Errores de permisos
class PermissionError extends AppError {
  const PermissionError({required super.message, super.code, super.details});
}

/// Errores de almacenamiento local
class StorageError extends AppError {
  const StorageError({required super.message, super.code, super.details});
}

/// Errores de validación
class ValidationError extends AppError {
  const ValidationError({required super.message, super.code, super.details});
}

/// Errores desconocidos o no categorizados
class UnknownError extends AppError {
  const UnknownError({required super.message, super.code, super.details});
}

/// Factory para crear errores basados en códigos HTTP
class AppErrorFactory {
  static AppError fromHttpStatusCode(
    int statusCode,
    String message, {
    String? code,
    dynamic details,
  }) {
    if (statusCode >= 500) {
      return ServerError(message: message, code: code, details: details);
    } else if (statusCode >= 400) {
      if (statusCode == 401 || statusCode == 403) {
        return AuthError(message: message, code: code, details: details);
      }
      return ClientError(message: message, code: code, details: details);
    }
    return UnknownError(message: message, code: code, details: details);
  }

  static AppError fromException(Exception exception) {
    return UnknownError(message: exception.toString(), details: exception);
  }
}
