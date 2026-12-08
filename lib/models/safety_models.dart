import 'dart:convert';

/// Role selected for this device during setup.
enum AppRole { unconfigured, parent, child }

/// Whether a geofence represents a trusted safe place or a restricted/danger area.
enum ZoneType { safe, restricted }

/// Severity level for safety events and alerts.
enum AlertSeverity { info, warning, critical }

/// Categories of transparent child-safety events.
enum SafetyEventType {
  sos,
  geofenceEnter,
  geofenceExit,
  dangerZone,
  lowBattery,
  highSpeed,
  fallImpact,
  permissionDisabled,
  lateArrival,
  checkInRequest,
  checkInConfirmed,
  remoteRing,
  bedtimeLock,
  safeBrowsing,
}

/// Lifecycle state of an explicit parent-to-child safety check-in.
enum CheckInStatus { pending, confirmedSafe, activeTwoWayCall }

/// Snapshot of GPS location, speed, and human-readable landmark.
class LocationPoint {
  final double latitude;
  final double longitude;
  final double accuracyMeters;
  final double speedKmh;
  final DateTime timestamp;
  final String addressLabel;

  const LocationPoint({
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    required this.speedKmh,
    required this.timestamp,
    required this.addressLabel,
  });

  Map<String, dynamic> toJson() => {
        'latitude': latitude,
        'longitude': longitude,
        'accuracyMeters': accuracyMeters,
        'speedKmh': speedKmh,
        'timestamp': timestamp.toIso8601String(),
        'addressLabel': addressLabel,
      };

  factory LocationPoint.fromJson(Map<String, dynamic> json) => LocationPoint(
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
        accuracyMeters: (json['accuracyMeters'] as num?)?.toDouble() ?? 10.0,
        speedKmh: (json['speedKmh'] as num?)?.toDouble() ?? 0.0,
        timestamp: DateTime.parse(json['timestamp'] as String),
        addressLabel: json['addressLabel'] as String? ?? 'Unknown Location',
      );
}

/// Named safe or restricted zone monitored on the child device.
class GeofenceZone {
  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final double radiusMeters;
  final ZoneType zoneType;
  final bool notifyOnEnter;
  final bool notifyOnExit;
  final String? expectedArrivalHhMm;

  const GeofenceZone({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
    required this.zoneType,
    this.notifyOnEnter = true,
    this.notifyOnExit = true,
    this.expectedArrivalHhMm,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'latitude': latitude,
        'longitude': longitude,
        'radiusMeters': radiusMeters,
        'zoneType': zoneType.name,
        'notifyOnEnter': notifyOnEnter,
        'notifyOnExit': notifyOnExit,
        'expectedArrivalHhMm': expectedArrivalHhMm,
      };

  factory GeofenceZone.fromJson(Map<String, dynamic> json) => GeofenceZone(
        id: json['id'] as String,
        name: json['name'] as String,
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
        radiusMeters: (json['radiusMeters'] as num).toDouble(),
        zoneType: ZoneType.values.byName(json['zoneType'] as String? ?? 'safe'),
        notifyOnEnter: json['notifyOnEnter'] as bool? ?? true,
        notifyOnExit: json['notifyOnExit'] as bool? ?? true,
        expectedArrivalHhMm: json['expectedArrivalHhMm'] as String?,
      );
}

/// Real-time device health and permission integrity watchdog state.
class DeviceHealth {
  final int batteryPercent;
  final bool isCharging;
  final String networkType;
  final bool gpsEnabled;
  final bool notificationsEnabled;
  final bool foregroundServiceActive;
  final DateTime lastSeen;

  const DeviceHealth({
    required this.batteryPercent,
    required this.isCharging,
    required this.networkType,
    required this.gpsEnabled,
    required this.notificationsEnabled,
    required this.foregroundServiceActive,
    required this.lastSeen,
  });

  bool get isOffline => networkType.toLowerCase() == 'offline';

  DeviceHealth copyWith({
    int? batteryPercent,
    bool? isCharging,
    String? networkType,
    bool? gpsEnabled,
    bool? notificationsEnabled,
    bool? foregroundServiceActive,
    DateTime? lastSeen,
  }) {
    return DeviceHealth(
      batteryPercent: batteryPercent ?? this.batteryPercent,
      isCharging: isCharging ?? this.isCharging,
      networkType: networkType ?? this.networkType,
      gpsEnabled: gpsEnabled ?? this.gpsEnabled,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      foregroundServiceActive:
          foregroundServiceActive ?? this.foregroundServiceActive,
      lastSeen: lastSeen ?? this.lastSeen,
    );
  }

  Map<String, dynamic> toJson() => {
        'batteryPercent': batteryPercent,
        'isCharging': isCharging,
        'networkType': networkType,
        'gpsEnabled': gpsEnabled,
        'notificationsEnabled': notificationsEnabled,
        'foregroundServiceActive': foregroundServiceActive,
        'lastSeen': lastSeen.toIso8601String(),
      };

  factory DeviceHealth.fromJson(Map<String, dynamic> json) => DeviceHealth(
        batteryPercent: json['batteryPercent'] as int? ?? 100,
        isCharging: json['isCharging'] as bool? ?? false,
        networkType: json['networkType'] as String? ?? '5G',
        gpsEnabled: json['gpsEnabled'] as bool? ?? true,
        notificationsEnabled: json['notificationsEnabled'] as bool? ?? true,
        foregroundServiceActive:
            json['foregroundServiceActive'] as bool? ?? true,
        lastSeen: DateTime.parse(json['lastSeen'] as String),
      );
}

/// Per-app screen time usage & parent guardrail rule.
class AppUsageEntry {
  final String appName;
  final String packageId;
  final String category;
  final int minutesUsedToday;
  final int dailyLimitMinutes;
  final bool isBlocked;

  const AppUsageEntry({
    required this.appName,
    required this.packageId,
    required this.category,
    required this.minutesUsedToday,
    required this.dailyLimitMinutes,
    this.isBlocked = false,
  });

  AppUsageEntry copyWith({
    int? minutesUsedToday,
    int? dailyLimitMinutes,
    bool? isBlocked,
  }) {
    return AppUsageEntry(
      appName: appName,
      packageId: packageId,
      category: category,
      minutesUsedToday: minutesUsedToday ?? this.minutesUsedToday,
      dailyLimitMinutes: dailyLimitMinutes ?? this.dailyLimitMinutes,
      isBlocked: isBlocked ?? this.isBlocked,
    );
  }

  Map<String, dynamic> toJson() => {
        'appName': appName,
        'packageId': packageId,
        'category': category,
        'minutesUsedToday': minutesUsedToday,
        'dailyLimitMinutes': dailyLimitMinutes,
        'isBlocked': isBlocked,
      };

  factory AppUsageEntry.fromJson(Map<String, dynamic> json) => AppUsageEntry(
        appName: json['appName'] as String,
        packageId: json['packageId'] as String,
        category: json['category'] as String? ?? 'General',
        minutesUsedToday: json['minutesUsedToday'] as int? ?? 0,
        dailyLimitMinutes: json['dailyLimitMinutes'] as int? ?? 60,
        isBlocked: json['isBlocked'] as bool? ?? false,
      );
}

/// Digital wellbeing & safe-browsing policy configured by the parent.
class DigitalWellbeingConfig {
  final int dailyScreenTimeLimitMinutes;
  final bool bedtimeEnabled;
  final int bedtimeStartHour;
  final int bedtimeEndHour;
  final bool studyModeActive;
  final bool safeBrowsingDnsEnabled;
  final double speedAlertThresholdKmh;

  const DigitalWellbeingConfig({
    this.dailyScreenTimeLimitMinutes = 120,
    this.bedtimeEnabled = true,
    this.bedtimeStartHour = 22,
    this.bedtimeEndHour = 6,
    this.studyModeActive = false,
    this.safeBrowsingDnsEnabled = true,
    this.speedAlertThresholdKmh = 65.0,
  });

  DigitalWellbeingConfig copyWith({
    int? dailyScreenTimeLimitMinutes,
    bool? bedtimeEnabled,
    int? bedtimeStartHour,
    int? bedtimeEndHour,
    bool? studyModeActive,
    bool? safeBrowsingDnsEnabled,
    double? speedAlertThresholdKmh,
  }) {
    return DigitalWellbeingConfig(
      dailyScreenTimeLimitMinutes:
          dailyScreenTimeLimitMinutes ?? this.dailyScreenTimeLimitMinutes,
      bedtimeEnabled: bedtimeEnabled ?? this.bedtimeEnabled,
      bedtimeStartHour: bedtimeStartHour ?? this.bedtimeStartHour,
      bedtimeEndHour: bedtimeEndHour ?? this.bedtimeEndHour,
      studyModeActive: studyModeActive ?? this.studyModeActive,
      safeBrowsingDnsEnabled:
          safeBrowsingDnsEnabled ?? this.safeBrowsingDnsEnabled,
      speedAlertThresholdKmh:
          speedAlertThresholdKmh ?? this.speedAlertThresholdKmh,
    );
  }

  Map<String, dynamic> toJson() => {
        'dailyScreenTimeLimitMinutes': dailyScreenTimeLimitMinutes,
        'bedtimeEnabled': bedtimeEnabled,
        'bedtimeStartHour': bedtimeStartHour,
        'bedtimeEndHour': bedtimeEndHour,
        'studyModeActive': studyModeActive,
        'safeBrowsingDnsEnabled': safeBrowsingDnsEnabled,
        'speedAlertThresholdKmh': speedAlertThresholdKmh,
      };

  factory DigitalWellbeingConfig.fromJson(Map<String, dynamic> json) =>
      DigitalWellbeingConfig(
        dailyScreenTimeLimitMinutes:
            json['dailyScreenTimeLimitMinutes'] as int? ?? 120,
        bedtimeEnabled: json['bedtimeEnabled'] as bool? ?? true,
        bedtimeStartHour: json['bedtimeStartHour'] as int? ?? 22,
        bedtimeEndHour: json['bedtimeEndHour'] as int? ?? 6,
        studyModeActive: json['studyModeActive'] as bool? ?? false,
        safeBrowsingDnsEnabled:
            json['safeBrowsingDnsEnabled'] as bool? ?? true,
        speedAlertThresholdKmh:
            (json['speedAlertThresholdKmh'] as num?)?.toDouble() ?? 65.0,
      );
}

/// Parent-approved emergency or guardian contact visible even during lockouts.
class TrustedContact {
  final String id;
  final String name;
  final String relation;
  final String phone;
  final bool isEmergencyService;

  const TrustedContact({
    required this.id,
    required this.name,
    required this.relation,
    required this.phone,
    this.isEmergencyService = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'relation': relation,
        'phone': phone,
        'isEmergencyService': isEmergencyService,
      };

  factory TrustedContact.fromJson(Map<String, dynamic> json) => TrustedContact(
        id: json['id'] as String,
        name: json['name'] as String,
        relation: json['relation'] as String,
        phone: json['phone'] as String,
        isEmergencyService: json['isEmergencyService'] as bool? ?? false,
      );
}

/// Active or resolved child SOS emergency alert.
class SosAlert {
  final String id;
  final DateTime triggeredAt;
  final LocationPoint location;
  final int batteryPercent;
  final String triggerMethod;
  final bool active;
  final bool twoWayCallConnected;
  final DateTime? resolvedAt;

  const SosAlert({
    required this.id,
    required this.triggeredAt,
    required this.location,
    required this.batteryPercent,
    required this.triggerMethod,
    this.active = true,
    this.twoWayCallConnected = false,
    this.resolvedAt,
  });

  SosAlert copyWith({
    bool? active,
    bool? twoWayCallConnected,
    DateTime? resolvedAt,
  }) {
    return SosAlert(
      id: id,
      triggeredAt: triggeredAt,
      location: location,
      batteryPercent: batteryPercent,
      triggerMethod: triggerMethod,
      active: active ?? this.active,
      twoWayCallConnected: twoWayCallConnected ?? this.twoWayCallConnected,
      resolvedAt: resolvedAt ?? this.resolvedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'triggeredAt': triggeredAt.toIso8601String(),
        'location': location.toJson(),
        'batteryPercent': batteryPercent,
        'triggerMethod': triggerMethod,
        'active': active,
        'twoWayCallConnected': twoWayCallConnected,
        'resolvedAt': resolvedAt?.toIso8601String(),
      };

  factory SosAlert.fromJson(Map<String, dynamic> json) => SosAlert(
        id: json['id'] as String,
        triggeredAt: DateTime.parse(json['triggeredAt'] as String),
        location:
            LocationPoint.fromJson(json['location'] as Map<String, dynamic>),
        batteryPercent: json['batteryPercent'] as int? ?? 0,
        triggerMethod: json['triggerMethod'] as String? ?? 'Panic Button',
        active: json['active'] as bool? ?? true,
        twoWayCallConnected: json['twoWayCallConnected'] as bool? ?? false,
        resolvedAt: json['resolvedAt'] != null
            ? DateTime.parse(json['resolvedAt'] as String)
            : null,
      );
}

/// Explicit, transparent parent-initiated "Are you safe?" check-in ping.
class CheckInRequest {
  final String id;
  final DateTime requestedAt;
  final String message;
  final bool requestTwoWayVideo;
  final CheckInStatus status;
  final String? childNote;
  final DateTime? respondedAt;

  const CheckInRequest({
    required this.id,
    required this.requestedAt,
    required this.message,
    this.requestTwoWayVideo = false,
    this.status = CheckInStatus.pending,
    this.childNote,
    this.respondedAt,
  });

  CheckInRequest copyWith({
    CheckInStatus? status,
    String? childNote,
    DateTime? respondedAt,
  }) {
    return CheckInRequest(
      id: id,
      requestedAt: requestedAt,
      message: message,
      requestTwoWayVideo: requestTwoWayVideo,
      status: status ?? this.status,
      childNote: childNote ?? this.childNote,
      respondedAt: respondedAt ?? this.respondedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'requestedAt': requestedAt.toIso8601String(),
        'message': message,
        'requestTwoWayVideo': requestTwoWayVideo,
        'status': status.name,
        'childNote': childNote,
        'respondedAt': respondedAt?.toIso8601String(),
      };

  factory CheckInRequest.fromJson(Map<String, dynamic> json) => CheckInRequest(
        id: json['id'] as String,
        requestedAt: DateTime.parse(json['requestedAt'] as String),
        message: json['message'] as String? ?? 'Are you safe?',
        requestTwoWayVideo: json['requestTwoWayVideo'] as bool? ?? false,
        status: CheckInStatus.values
            .byName(json['status'] as String? ?? 'pending'),
        childNote: json['childNote'] as String?,
        respondedAt: json['respondedAt'] != null
            ? DateTime.parse(json['respondedAt'] as String)
            : null,
      );
}

/// Shared transparent audit entry visible to both Parent and Child.
class SafetyLogEntry {
  final String id;
  final DateTime timestamp;
  final SafetyEventType type;
  final AlertSeverity severity;
  final String title;
  final String description;

  const SafetyLogEntry({
    required this.id,
    required this.timestamp,
    required this.type,
    required this.severity,
    required this.title,
    required this.description,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'timestamp': timestamp.toIso8601String(),
        'type': type.name,
        'severity': severity.name,
        'title': title,
        'description': description,
      };

  factory SafetyLogEntry.fromJson(Map<String, dynamic> json) => SafetyLogEntry(
        id: json['id'] as String,
        timestamp: DateTime.parse(json['timestamp'] as String),
        type: SafetyEventType.values.byName(json['type'] as String? ?? 'sos'),
        severity:
            AlertSeverity.values.byName(json['severity'] as String? ?? 'info'),
        title: json['title'] as String,
        description: json['description'] as String,
      );
}

/// Full serialized family safety snapshot used for local persistence & sync.
class FamilySafetyState {
  final AppRole role;
  final String familyCode;
  final String parentPin;
  final String childName;
  final bool consentAccepted;
  final LocationPoint currentLocation;
  final List<LocationPoint> locationHistory;
  final List<GeofenceZone> zones;
  final DeviceHealth deviceHealth;
  final DigitalWellbeingConfig wellbeing;
  final List<AppUsageEntry> appUsage;
  final List<TrustedContact> trustedContacts;
  final SosAlert? activeSos;
  final CheckInRequest? activeCheckIn;
  final bool remoteRingActive;
  final List<SafetyLogEntry> auditLog;

  const FamilySafetyState({
    required this.role,
    required this.familyCode,
    required this.parentPin,
    required this.childName,
    required this.consentAccepted,
    required this.currentLocation,
    required this.locationHistory,
    required this.zones,
    required this.deviceHealth,
    required this.wellbeing,
    required this.appUsage,
    required this.trustedContacts,
    required this.activeSos,
    required this.activeCheckIn,
    required this.remoteRingActive,
    required this.auditLog,
  });

  String toJsonString() => jsonEncode(toJson());

  Map<String, dynamic> toJson() => {
        'role': role.name,
        'familyCode': familyCode,
        'parentPin': parentPin,
        'childName': childName,
        'consentAccepted': consentAccepted,
        'currentLocation': currentLocation.toJson(),
        'locationHistory': locationHistory.map((e) => e.toJson()).toList(),
        'zones': zones.map((e) => e.toJson()).toList(),
        'deviceHealth': deviceHealth.toJson(),
        'wellbeing': wellbeing.toJson(),
        'appUsage': appUsage.map((e) => e.toJson()).toList(),
        'trustedContacts': trustedContacts.map((e) => e.toJson()).toList(),
        'activeSos': activeSos?.toJson(),
        'activeCheckIn': activeCheckIn?.toJson(),
        'remoteRingActive': remoteRingActive,
        'auditLog': auditLog.map((e) => e.toJson()).toList(),
      };

  factory FamilySafetyState.fromJson(Map<String, dynamic> json) =>
      FamilySafetyState(
        role: AppRole.values
            .byName(json['role'] as String? ?? 'unconfigured'),
        familyCode: json['familyCode'] as String? ?? '482910',
        parentPin: json['parentPin'] as String? ?? '1234',
        childName: json['childName'] as String? ?? 'Aarav',
        consentAccepted: json['consentAccepted'] as bool? ?? false,
        currentLocation: LocationPoint.fromJson(
            json['currentLocation'] as Map<String, dynamic>),
        locationHistory: (json['locationHistory'] as List<dynamic>? ?? [])
            .map((e) => LocationPoint.fromJson(e as Map<String, dynamic>))
            .toList(),
        zones: (json['zones'] as List<dynamic>? ?? [])
            .map((e) => GeofenceZone.fromJson(e as Map<String, dynamic>))
            .toList(),
        deviceHealth: DeviceHealth.fromJson(
            json['deviceHealth'] as Map<String, dynamic>),
        wellbeing: DigitalWellbeingConfig.fromJson(
            json['wellbeing'] as Map<String, dynamic>),
        appUsage: (json['appUsage'] as List<dynamic>? ?? [])
            .map((e) => AppUsageEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
        trustedContacts: (json['trustedContacts'] as List<dynamic>? ?? [])
            .map((e) => TrustedContact.fromJson(e as Map<String, dynamic>))
            .toList(),
        activeSos: json['activeSos'] != null
            ? SosAlert.fromJson(json['activeSos'] as Map<String, dynamic>)
            : null,
        activeCheckIn: json['activeCheckIn'] != null
            ? CheckInRequest.fromJson(
                json['activeCheckIn'] as Map<String, dynamic>)
            : null,
        remoteRingActive: json['remoteRingActive'] as bool? ?? false,
        auditLog: (json['auditLog'] as List<dynamic>? ?? [])
            .map((e) => SafetyLogEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
