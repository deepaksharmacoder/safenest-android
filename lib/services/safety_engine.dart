import 'dart:math';

import '../models/safety_models.dart';

/// Pure, testable safety evaluation engine for geofences, transit speed,
/// bedtime locks, permission integrity, and late arrival checks.
class SafetyEngine {
  static const double _earthRadiusMeters = 6371000.0;

  /// Calculates great-circle distance in meters using the Haversine formula.
  static double haversineDistanceMeters(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    final dLat = _degToRad(lat2 - lat1);
    final dLon = _degToRad(lon2 - lon1);
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_degToRad(lat1)) *
            cos(_degToRad(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return _earthRadiusMeters * c;
  }

  static double _degToRad(double deg) => deg * (pi / 180.0);

  /// Returns true if [point] lies inside [zone].
  static bool isInsideZone(LocationPoint point, GeofenceZone zone) {
    final distance = haversineDistanceMeters(
      point.latitude,
      point.longitude,
      zone.latitude,
      zone.longitude,
    );
    return distance <= zone.radiusMeters;
  }

  /// Evaluates zone transitions between [previous] and [current] locations.
  static List<SafetyLogEntry> evaluateGeofenceTransitions({
    required LocationPoint previous,
    required LocationPoint current,
    required List<GeofenceZone> zones,
    required String childName,
    required String Function() nextId,
  }) {
    final events = <SafetyLogEntry>[];
    for (final zone in zones) {
      final wasInside = isInsideZone(previous, zone);
      final isInside = isInsideZone(current, zone);

      if (!wasInside && isInside && zone.notifyOnEnter) {
        final isDanger = zone.zoneType == ZoneType.restricted;
        events.add(
          SafetyLogEntry(
            id: nextId(),
            timestamp: current.timestamp,
            type: isDanger
                ? SafetyEventType.dangerZone
                : SafetyEventType.geofenceEnter,
            severity: isDanger ? AlertSeverity.critical : AlertSeverity.info,
            title: isDanger
                ? 'Entered Restricted Zone: ${zone.name}'
                : '$childName arrived at ${zone.name}',
            description: isDanger
                ? '$childName crossed into restricted area "${zone.name}" (${current.addressLabel}).'
                : '$childName safely entered ${zone.name} (${current.addressLabel}).',
          ),
        );
      } else if (wasInside && !isInside && zone.notifyOnExit) {
        final isSafe = zone.zoneType == ZoneType.safe;
        events.add(
          SafetyLogEntry(
            id: nextId(),
            timestamp: current.timestamp,
            type: SafetyEventType.geofenceExit,
            severity: isSafe ? AlertSeverity.warning : AlertSeverity.info,
            title: '$childName left ${zone.name}',
            description:
                '$childName exited ${zone.name} moving at ${current.speedKmh.toStringAsFixed(0)} km/h.',
          ),
        );
      }
    }
    return events;
  }

  /// Evaluates device health, low battery, speed threshold, and permission integrity.
  static List<SafetyLogEntry> evaluateTelemetryRisks({
    required LocationPoint location,
    required DeviceHealth health,
    required DigitalWellbeingConfig wellbeing,
    required String childName,
    required String Function() nextId,
  }) {
    final events = <SafetyLogEntry>[];

    if (!health.isCharging && health.batteryPercent <= 15) {
      events.add(
        SafetyLogEntry(
          id: nextId(),
          timestamp: location.timestamp,
          type: SafetyEventType.lowBattery,
          severity: health.batteryPercent <= 5
              ? AlertSeverity.critical
              : AlertSeverity.warning,
          title: 'Low Battery (${health.batteryPercent}%)',
          description:
              '$childName\'s phone is at ${health.batteryPercent}% near ${location.addressLabel}. Last location cached.',
        ),
      );
    }

    if (location.speedKmh > wellbeing.speedAlertThresholdKmh) {
      events.add(
        SafetyLogEntry(
          id: nextId(),
          timestamp: location.timestamp,
          type: SafetyEventType.highSpeed,
          severity: AlertSeverity.warning,
          title:
              'High Transit Speed (${location.speedKmh.toStringAsFixed(0)} km/h)',
          description:
              'Speed exceeded ${wellbeing.speedAlertThresholdKmh.toStringAsFixed(0)} km/h threshold near ${location.addressLabel}.',
        ),
      );
    }

    if (!health.gpsEnabled || !health.notificationsEnabled) {
      final missing = <String>[
        if (!health.gpsEnabled) 'GPS Location',
        if (!health.notificationsEnabled) 'Safety Notifications',
      ].join(' & ');
      events.add(
        SafetyLogEntry(
          id: nextId(),
          timestamp: health.lastSeen,
          type: SafetyEventType.permissionDisabled,
          severity: AlertSeverity.critical,
          title: 'Safety Permission Disabled ($missing)',
          description:
              '$missing turned off on $childName\'s device. Parent notified immediately.',
        ),
      );
    }

    return events;
  }

  /// Returns true when bedtime lockout is active for [now], handling overnight ranges.
  static bool isBedtimeActive(DigitalWellbeingConfig config, DateTime now) {
    if (!config.bedtimeEnabled) return false;
    final hour = now.hour;
    if (config.bedtimeStartHour == config.bedtimeEndHour) return false;
    if (config.bedtimeStartHour > config.bedtimeEndHour) {
      return hour >= config.bedtimeStartHour || hour < config.bedtimeEndHour;
    }
    return hour >= config.bedtimeStartHour && hour < config.bedtimeEndHour;
  }

  /// Checks whether a scheduled arrival deadline (HH:mm) passed while outside [zone].
  static bool isLateArrival({
    required GeofenceZone zone,
    required LocationPoint current,
    required DateTime now,
  }) {
    final expected = zone.expectedArrivalHhMm;
    if (expected == null || expected.isEmpty) return false;
    final parts = expected.split(':');
    if (parts.length != 2) return false;
    final expHour = int.tryParse(parts[0]);
    final expMin = int.tryParse(parts[1]);
    if (expHour == null || expMin == null) return false;

    final deadline = DateTime(now.year, now.month, now.day, expHour, expMin);
    if (now.isBefore(deadline)) return false;
    return !isInsideZone(current, zone);
  }
}
