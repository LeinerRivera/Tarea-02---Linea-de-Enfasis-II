import 'package:flutter_test/flutter_test.dart';

import 'package:geolocaly/core/services/location_service.dart';
import 'package:geolocaly/core/services/notification_service.dart';
import 'package:geolocaly/domain/repositories/location_repository.dart';
import 'package:geolocaly/domain/entities/location_entity.dart';

// Test mocks simples sin mockito para evitar dependencias adicionales
class MockLocationRepository implements LocationRepository {
  @override
  Future<LocationEntity> getCurrentLocation() async {
    return LocationEntity(
      latitude: -12.0464,
      longitude: -77.0428,
      timestamp: DateTime.now(),
      pendingSync: true,
    );
  }

  @override
  Future<void> saveLocationToHistory(LocationEntity location) async {}

  @override
  Future<List<LocationEntity>> getLocationHistory({int limit = 100}) async {
    return [];
  }

  @override
  Future<void> clearLocationHistory() async {}

  @override
  Future<LocationEntity?> getLastKnownLocation() async => null;

  @override
  Future<bool> hasLocationPermission() async => true;

  @override
  Future<bool> requestLocationPermission() async => true;

  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Future<void> syncHistory() async {}

  @override
  Future<int> syncPendingLocations() async => 0;

  @override
  Future<List<LocationEntity>> getPendingLocations() async => [];

  @override
  Future<void> markLocationAsSynced(LocationEntity location) async {}

  @override
  Stream<LocationEntity> startLocationTracking({int intervalSeconds = 20}) {
    return Stream.empty();
  }

  @override
  Future<void> stopLocationTracking() async {}

  @override
  bool get isTrackingActive => false;
}

class MockNotificationService implements NotificationService {
  @override
  Future<bool> initialize() async => true;

  @override
  Future<void> showTrackingStarted() async {}

  @override
  Future<void> showTrackingStopped() async {}

  @override
  Future<void> showSyncSuccess(int locationCount) async {}

  @override
  Future<void> showSyncError(int pendingCount) async {}

  @override
  Future<void> showNewLocation(double latitude, double longitude) async {}

  @override
  Future<void> cancelAll() async {}

  @override
  Future<void> cancel(int id) async {}

  @override
  Future<bool> areNotificationsEnabled() async => true;

  @override
  Future<void> dispose() async {}
}

void main() {
  group('LocationService Tests', () {
    late LocationService locationService;
    late MockLocationRepository mockLocationRepository;
    late MockNotificationService mockNotificationService;

    setUp(() {
      mockLocationRepository = MockLocationRepository();
      mockNotificationService = MockNotificationService();
      locationService = LocationService(
        mockLocationRepository,
        mockNotificationService,
      );
    });

    tearDown(() {
      locationService.dispose();
    });

    group('basic functionality', () {
      test('should return false for isTracking initially', () {
        expect(locationService.isTracking, false);
      });

      test('should handle isLocationServiceEnabled call', () async {
        // Test que el método no lance excepciones
        expect(
          () => locationService.isLocationServiceEnabled(),
          returnsNormally,
        );
      });

      test('should handle getLastKnownLocation call', () async {
        expect(() => locationService.getLastKnownLocation(), returnsNormally);
      });

      test('should handle getCurrentLocation call', () async {
        expect(() => locationService.getCurrentLocation(), returnsNormally);
      });
    });

    group('distance calculations', () {
      test('calculateDistance should return distance between two points', () {
        const lat1 = -12.0464;
        const lon1 = -77.0428;
        const lat2 = -12.0500;
        const lon2 = -77.0500;

        final distance = locationService.calculateDistance(
          lat1,
          lon1,
          lat2,
          lon2,
        );

        expect(distance, isA<double>());
        expect(distance, greaterThan(0));
      });

      test('calculateBearing should return bearing between two points', () {
        const lat1 = -12.0464;
        const lon1 = -77.0428;
        const lat2 = -12.0500;
        const lon2 = -77.0500;

        final bearing = locationService.calculateBearing(
          lat1,
          lon1,
          lat2,
          lon2,
        );

        expect(bearing, isA<double>());
      });

      test('calculateDistance should return 0 for same coordinates', () {
        const lat = -12.0464;
        const lon = -77.0428;

        final distance = locationService.calculateDistance(lat, lon, lat, lon);

        expect(distance, 0.0);
      });
    });

    group('tracking control', () {
      test('should stop tracking successfully', () async {
        await locationService.stopTracking();
        expect(locationService.isTracking, false);
      });

      test('should handle openLocationSettings call', () async {
        expect(() => locationService.openLocationSettings(), returnsNormally);
      });
    });

    group('cleanup', () {
      test('should dispose resources properly', () async {
        await locationService.dispose();
        expect(locationService.isTracking, false);
      });
    });
  });

  group('LocationServiceException', () {
    test('should create exception with message', () {
      const message = 'Test error message';
      final exception = LocationServiceException(message);

      expect(exception.message, message);
      expect(exception.toString(), 'LocationServiceException: $message');
    });
  });
}
