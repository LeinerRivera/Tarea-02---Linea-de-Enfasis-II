import 'package:equatable/equatable.dart';

/// Entidad que representa un token de autenticación
class TokenEntity extends Equatable {
  final String accessToken;
  final String tokenType;
  final DateTime expiresAt;
  final DateTime issuedAt;

  const TokenEntity({
    required this.accessToken,
    required this.tokenType,
    required this.expiresAt,
    required this.issuedAt,
  });

  /// Verifica si el token ha expirado
  bool get isExpired => DateTime.now().isAfter(expiresAt);

  /// Verifica si el token es válido (no expirado)
  bool get isValid => !isExpired;

  /// Obtiene el tiempo restante hasta la expiración
  Duration get timeUntilExpiry => expiresAt.difference(DateTime.now());

  /// Obtiene el header de autorización completo
  String get authorizationHeader => '$tokenType $accessToken';

  /// Crea una copia del token con campos actualizados
  TokenEntity copyWith({
    String? accessToken,
    String? tokenType,
    DateTime? expiresAt,
    DateTime? issuedAt,
  }) {
    return TokenEntity(
      accessToken: accessToken ?? this.accessToken,
      tokenType: tokenType ?? this.tokenType,
      expiresAt: expiresAt ?? this.expiresAt,
      issuedAt: issuedAt ?? this.issuedAt,
    );
  }

  @override
  List<Object?> get props => [accessToken, tokenType, expiresAt, issuedAt];

  @override
  String toString() {
    return 'TokenEntity(tokenType: $tokenType, expiresAt: $expiresAt, isValid: $isValid)';
  }
}
