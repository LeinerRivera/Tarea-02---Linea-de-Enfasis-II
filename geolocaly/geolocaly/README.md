# geolocaly

# GeoLocaly

Una aplicación móvil Flutter para geolocalización con autenticación segura, desarrollada específicamente para Android.

## 📱 Descripción

GeoLocaly es una aplicación que permite a los usuarios:
- Registrarse e iniciar sesión de forma segura
- Rastrear su ubicación en tiempo real cada 20 segundos
- Mantener un historial local de ubicaciones (máximo 100 registros)
- Visualizar su perfil y coordenadas actuales
- Gestionar permisos de ubicación de forma inteligente

## 🏗️ Arquitectura

La aplicación sigue los principios de **Arquitectura Limpia** con separación por capas:

```
lib/
├── core/                     # Configuraciones centrales
│   ├── constants/           # Constantes de la aplicación
│   ├── di/                  # Inyección de dependencias
│   ├── errors/              # Manejo centralizado de errores
│   └── router/              # Navegación (futuro)
├── data/                    # Capa de datos
│   ├── datasources/         # Fuentes de datos
│   │   ├── local/          # Almacenamiento local (Hive, SecureStorage)
│   │   └── remote/         # APIs remotas (Dio)
│   ├── models/             # Modelos de datos
│   └── repositories/       # Implementaciones de repositorios
├── domain/                 # Capa de dominio
│   ├── entities/           # Entidades de negocio
│   ├── repositories/       # Contratos de repositorios
│   └── usecases/          # Casos de uso (futuro)
└── presentation/          # Capa de presentación
    ├── blocs/             # Gestión de estado (BLoC/Cubit)
    ├── screens/           # Pantallas de la aplicación
    └── widgets/           # Widgets reutilizables (futuro)
```

## 🚀 Tecnologías

- **Framework**: Flutter 3.24.3+
- **Lenguaje**: Dart 3.0+
- **Estado**: flutter_bloc + Cubit
- **HTTP**: Dio
- **Almacenamiento seguro**: flutter_secure_storage
- **Cache local**: Hive
- **Geolocalización**: geolocator
- **Permisos**: permission_handler
- **Inyección de dependencias**: get_it

## 📋 Requisitos

- **Plataforma**: Solo Android (API 26+ / Android 8.0+)
- **Flutter SDK**: 3.24.3 o superior
- **Android SDK**: API 26+
- **JDK**: 17+

## 🛠️ Instalación

1. **Clonar el repositorio**
   ```bash
   git clone <url-del-repositorio>
   cd geolocaly
   ```

2. **Instalar dependencias**
   ```bash
   flutter pub get
   ```

3. **Configurar Android**
   - Asegúrate de tener Android SDK instalado
   - Configurar un dispositivo Android o emulador

4. **Ejecutar la aplicación**
   ```bash
   flutter run
   ```

## 🔧 Configuración

### Variables de Entorno

La aplicación está configurada para trabajar con un backend personalizado. Las URLs están definidas en:
```dart
// lib/core/constants/app_constants.dart
static const String baseUrl = 'https://api.geolocaly.com';
```

### Permisos Android

Los siguientes permisos están configurados en `android/app/src/main/AndroidManifest.xml`:
- `ACCESS_FINE_LOCATION`
- `ACCESS_COARSE_LOCATION`
- `INTERNET`

## 🏃‍♂️ Ejecución

### Desarrollo
```bash
flutter run --debug
```

### Producción
```bash
flutter build apk --release
```

## 🧪 Testing

### Análisis de código
```bash
flutter analyze
```

### Tests unitarios
```bash
flutter test
```

## 📁 Estructura de Estados

### AuthBloc
- `AuthInitial`: Estado inicial
- `AuthLoading`: Cargando operación de auth
- `AuthAuthenticated`: Usuario autenticado
- `AuthUnauthenticated`: Usuario no autenticado
- `AuthError`: Error en autenticación

### LocationCubit
- `LocationInitial`: Sin tracking activo
- `LocationLoading`: Obteniendo ubicación
- `LocationTracking`: Tracking activo con historial
- `LocationStopped`: Tracking detenido
- `LocationError`: Error en geolocalización

### UserBloc
- `UserInitial`: Estado inicial
- `UserLoading`: Cargando datos
- `UserLoaded`: Datos de usuario cargados
- `UserError`: Error al cargar usuario

## 🔐 Seguridad

- **Tokens**: Almacenados en `EncryptedSharedPreferences` (Android)
- **Comunicación**: Solo HTTPS
- **Permisos**: Solicitados solo cuando son necesarios
- **Logs**: Sin credenciales en logs de producción

## 📊 Características Principales

### Autenticación
- [x] Registro de usuarios
- [x] Inicio de sesión
- [x] Almacenamiento seguro de tokens
- [x] Logout con limpieza completa
- [x] Verificación automática de sesión

### Geolocalización
- [x] Ubicación actual
- [x] Tracking cada 20 segundos
- [x] Historial local (100 registros max)
- [x] Gestión inteligente de permisos
- [x] Solo foreground tracking

### UI/UX
- [x] Material Design 3
- [x] Pantallas responsive
- [x] Indicadores de carga
- [x] Manejo de errores
- [x] Pull-to-refresh

## 🚦 CI/CD

Pipeline configurado con GitHub Actions:
- ✅ Análisis de código
- ✅ Tests unitarios
- ✅ Build APK/AAB
- ✅ Artifact upload

## 📈 Roadmap

### Fase 2 - Próximas funcionalidades
- [ ] Refresh token
- [ ] Actualización de perfil
- [ ] Notificaciones push
- [ ] Mapas interactivos
- [ ] Exportar historial

### Fase 3 - Mejoras avanzadas
- [ ] Modo offline completo
- [ ] Geofencing
- [ ] Compartir ubicación
- [ ] Analytics
- [ ] Dark theme

## 🐛 Problemas Conocidos

1. **NDK Version**: Actualizar a NDK 27.0.12077973 para compatibilidad completa
2. **Lint warnings**: Múltiples warnings de formato (no críticos)

## 📄 Licencia

Este proyecto está bajo la licencia MIT. Ver `LICENSE` para más detalles.

## 👥 Contribuir

1. Fork el proyecto
2. Crear feature branch (`git checkout -b feature/nueva-funcionalidad`)
3. Commit cambios (`git commit -am 'Añadir nueva funcionalidad'`)
4. Push al branch (`git push origin feature/nueva-funcionalidad`)
5. Crear Pull Request

## 📞 Soporte

Para soporte técnico o preguntas:
- Crear un issue en GitHub
- Email: soporte@geolocaly.com

---
**GeoLocaly** - Desarrollado con ❤️ usando Flutter
