import 'package:flutter_test/flutter_test.dart';
import 'package:safenest_parental_control/models/safety_models.dart';
import 'package:safenest_parental_control/services/safety_engine.dart';

void main() {
  group('SafetyEngine Geofence & Risk Evaluation', () {
    const schoolZone = GeofenceZone(
      id: 'school',
      name: 'Greenfield School',
      latitude: 28.6215,
      longitude: 77.2180,
      radiusMeters: 300,
      zoneType: ZoneType.safe,
      expectedArrivalHhMm: '08:30',
    );

    const dangerZone = GeofenceZone(
      id: 'danger',
      name: 'Highway Construction Zone',
      latitude: 28.6065,
      longitude: 77.2240,
      radiusMeters: 220,
      zoneType: ZoneType.restricted,
    );

    test('calculates accurate Haversine distance and detects zone containment',
        () {
      final insideSchool = LocationPoint(
        latitude: 28.6216,
        longitude: 77.2181,
        accuracyMeters: 8,
        speedKmh: 0,
        timestamp: DateTime(2026, 12, 8, 8, 25),
        addressLabel: 'School Gate',
      );
      final outsideSchool = LocationPoint(
        latitude: 28.6139,
        longitude: 77.2090,
        accuracyMeters: 8,
        speedKmh: 20,
        timestamp: DateTime(2026, 12, 8, 8, 10),
        addressLabel: 'Home',
      );

      expect(SafetyEngine.isInsideZone(insideSchool, schoolZone), isTrue);
      expect(SafetyEngine.isInsideZone(outsideSchool, schoolZone), isFalse);
    });

    test('emits critical dangerZone event when entering restricted zone', () {
      var idCounter = 0;
      final outside = LocationPoint(
        latitude: 28.6139,
        longitude: 77.2090,
        accuracyMeters: 10,
        speedKmh: 10,
        timestamp: DateTime(2026, 12, 8, 14, 0),
        addressLabel: 'Home',
      );
      final insideDanger = LocationPoint(
        latitude: 28.6065,
        longitude: 77.2240,
        accuracyMeters: 10,
        speedKmh: 12,
        timestamp: DateTime(2026, 12, 8, 14, 10),
        addressLabel: 'Highway Construction',
      );

      final events = SafetyEngine.evaluateGeofenceTransitions(
        previous: outside,
        current: insideDanger,
        zones: const [schoolZone, dangerZone],
        childName: 'Aarav',
        nextId: () => 'evt_${++idCounter}',
      );

      expect(events.length, 1);
      expect(events.first.type, SafetyEventType.dangerZone);
      expect(events.first.severity, AlertSeverity.critical);
    });

    test('detects low battery, high speed, and disabled GPS permissions', () {
      var idCounter = 0;
      final loc = LocationPoint(
        latitude: 28.6180,
        longitude: 77.2320,
        accuracyMeters: 12,
        speedKmh: 82,
        timestamp: DateTime(2026, 12, 8, 15, 0),
        addressLabel: 'Expressway',
      );
      final health = DeviceHealth(
        batteryPercent: 10,
        isCharging: false,
        networkType: '5G',
        gpsEnabled: false,
        notificationsEnabled: true,
        foregroundServiceActive: true,
        lastSeen: DateTime(2026, 12, 8, 15, 0),
      );

      final risks = SafetyEngine.evaluateTelemetryRisks(
        location: loc,
        health: health,
        wellbeing: const DigitalWellbeingConfig(speedAlertThresholdKmh: 65),
        childName: 'Aarav',
        nextId: () => 'risk_${++idCounter}',
      );

      expect(
        risks.map((e) => e.type),
        containsAll([
          SafetyEventType.lowBattery,
          SafetyEventType.highSpeed,
          SafetyEventType.permissionDisabled,
        ]),
      );
    });

    test('evaluates overnight bedtime schedule and late arrival accurately', () {
      const config = DigitalWellbeingConfig(
        bedtimeEnabled: true,
        bedtimeStartHour: 22,
        bedtimeEndHour: 6,
      );

      expect(
        SafetyEngine.isBedtimeActive(config, DateTime(2026, 12, 8, 23, 15)),
        isTrue,
      );
      expect(
        SafetyEngine.isBedtimeActive(config, DateTime(2026, 12, 8, 5, 45)),
        isTrue,
      );
      expect(
        SafetyEngine.isBedtimeActive(config, DateTime(2026, 12, 8, 14, 0)),
        isFalse,
      );

      final outside = LocationPoint(
        latitude: 28.6139,
        longitude: 77.2090,
        accuracyMeters: 8,
        speedKmh: 0,
        timestamp: DateTime(2026, 12, 8, 8, 40),
        addressLabel: 'Home',
      );
      expect(
        SafetyEngine.isLateArrival(
          zone: schoolZone,
          current: outside,
          now: DateTime(2026, 12, 8, 8, 40),
        ),
        isTrue,
      );
    });
  });
}
