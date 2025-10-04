import '../../domain/entities/token_entity.dart';

/// Modelo de datos para Token de autenticación (capa de datos)
class TokenModel extends TokenEntity {
  const TokenModel({
    required super.accessToken,
    required super.tokenType,
    required super.expiresAt,
    required super.issuedAt,
  });

  /// Crea TokenModel desde JSON
  factory TokenModel.fromJson(Map<String, dynamic> json) {
    final expiresIn =
        json['expiresIn'] as int? ??
        json['expires_in'] as int? ??
        3600; // 1 hora por defecto
    final issuedAt = DateTime.now();
    final expiresAt = issuedAt.add(Duration(seconds: expiresIn));

    return TokenModel(
      accessToken:
          json['accessToken'] as String? ?? json['access_token'] as String,
      tokenType:
          json['tokenType'] as String? ??
          json['token_type'] as String? ??
          'Bearer',
      expiresAt: expiresAt,
      issuedAt: issuedAt,
    );
  }

  /// Crea TokenModel desde JSON con timestamps explícitos
  factory TokenModel.fromJsonWithTimestamps(Map<String, dynamic> json) {
    return TokenModel(
      accessToken: json['accessToken'] as String,
      tokenType: json['tokenType'] as String,
      expiresAt: DateTime.parse(json['expiresAt'] as String),
      issuedAt: DateTime.parse(json['issuedAt'] as String),
    );
  }

  /// Convierte TokenModel a JSON
  Map<String, dynamic> toJson() {
    return {
      'accessToken': accessToken,
      'tokenType': tokenType,
      'expiresAt': expiresAt.toIso8601String(),
      'issuedAt': issuedAt.toIso8601String(),
    };
  }

  /// Crea TokenModel desde TokenEntity
  factory TokenModel.fromEntity(TokenEntity entity) {
    return TokenModel(
      accessToken: entity.accessToken,
      tokenType: entity.tokenType,
      expiresAt: entity.expiresAt,
      issuedAt: entity.issuedAt,
    );
  }

  /// Convierte a TokenEntity
  TokenEntity toEntity() {
    return TokenEntity(
      accessToken: accessToken,
      tokenType: tokenType,
      expiresAt: expiresAt,
      issuedAt: issuedAt,
    );
  }

  /// Crea una copia con campos actualizados
  TokenModel copyWith({
    String? accessToken,
    String? tokenType,
    DateTime? expiresAt,
    DateTime? issuedAt,
  }) {
    return TokenModel(
      accessToken: accessToken ?? this.accessToken,
      tokenType: tokenType ?? this.tokenType,
      expiresAt: expiresAt ?? this.expiresAt,
      issuedAt: issuedAt ?? this.issuedAt,
    );
  }
}
