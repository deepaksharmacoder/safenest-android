import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/safety_models.dart';
import 'backend_client.dart';
import 'device_telemetry_service.dart';
import 'safety_engine.dart';

/// Central state controller for both Parent Dashboard and Child Safety Companion.
/// Ensures all monitoring is explicit, transparent, and consent-backed.
class SafetyController extends ChangeNotifier {
  static const String _storageKey = 'safenest_family_state_v1';
  static const String _serverUrlKey = 'safenest_server_url_v1';
  static const String _syncEnabledKey = 'safenest_sync_enabled_v1';

  final Uuid _uuid = const Uuid();
  final BackendClient backendClient;
  final DeviceTelemetryService telemetryService;
  final AppRole? lockedRole;

  FamilySafetyState _state;
  bool _initialized = false;
  bool _syncOnline = false;
  Timer? _syncTimer;

  // Ephemeral child-side Fall/Impact countdown state
  int? _impactCountdownSeconds;
  Timer? _impactTimer;

  SafetyController({
    BackendClient? backendClient,
    DeviceTelemetryService? telemetryService,
    this.lockedRole,
  })  : backendClient = backendClient ?? BackendClient(),
        telemetryService = telemetryService ?? DeviceTelemetryService(),
        _state = _buildDefaultState();

  FamilySafetyState get state => _state;
  bool get initialized => _initialized;
  bool get syncOnline => _syncOnline;
  int? get impactCountdownSeconds => _impactCountdownSeconds;

  int get totalMinutesUsedToday =>
      _state.appUsage.fold(0, (sum, entry) => sum + entry.minutesUsedToday);

  bool get isBedtimeLocked =>
      SafetyEngine.isBedtimeActive(_state.wellbeing, DateTime.now());

  bool get isScreenTimeExceeded =>
      totalMinutesUsedToday >= _state.wellbeing.dailyScreenTimeLimitMinutes;

  bool get isDeviceLockedForChild =>
      _state.wellbeing.studyModeActive ||
      isBedtimeLocked ||
      isScreenTimeExceeded;

  List<GeofenceZone> get currentZones => _state.zones
      .where((z) => SafetyEngine.isInsideZone(_state.currentLocation, z))
      .toList();

  static FamilySafetyState _buildDefaultState() {
    final now = DateTime.now();
    const homeLat = 28.6139;
    const homeLon = 77.2090;
    const schoolLat = 28.6215;
    const schoolLon = 77.2180;
    const dangerLat = 28.6065;
    const dangerLon = 77.2240;

    final initialLocation = LocationPoint(
      latitude: schoolLat,
      longitude: schoolLon,
      accuracyMeters: 8.5,
      speedKmh: 0.0,
      timestamp: now,
      addressLabel: 'Greenfield Public School Gate 2',
    );

    return FamilySafetyState(
      role: AppRole.unconfigured,
      familyCode: '482910',
      parentPin: '1234',
      childName: 'Aarav',
      consentAccepted: false,
      currentLocation: initialLocation,
      locationHistory: [
        LocationPoint(
          latitude: homeLat,
          longitude: homeLon,
          accuracyMeters: 10.0,
          speedKmh: 0.0,
          timestamp: now.subtract(const Duration(hours: 2)),
          addressLabel: 'Home — Sector 14',
        ),
        LocationPoint(
          latitude: 28.6175,
          longitude: 77.2135,
          accuracyMeters: 12.0,
          speedKmh: 28.0,
          timestamp: now.subtract(const Duration(hours: 1, minutes: 30)),
          addressLabel: 'School Bus Route — Ring Road',
        ),
        initialLocation,
      ],
      zones: const [
        GeofenceZone(
          id: 'zone_home',
          name: 'Home',
          latitude: homeLat,
          longitude: homeLon,
          radiusMeters: 250,
          zoneType: ZoneType.safe,
        ),
        GeofenceZone(
          id: 'zone_school',
          name: 'Greenfield School',
          latitude: schoolLat,
          longitude: schoolLon,
          radiusMeters: 300,
          zoneType: ZoneType.safe,
          expectedArrivalHhMm: '08:30',
        ),
        GeofenceZone(
          id: 'zone_restricted',
          name: 'Highway Construction Zone',
          latitude: dangerLat,
          longitude: dangerLon,
          radiusMeters: 220,
          zoneType: ZoneType.restricted,
        ),
      ],
      deviceHealth: DeviceHealth(
        batteryPercent: 78,
        isCharging: false,
        networkType: '5G',
        gpsEnabled: true,
        notificationsEnabled: true,
        foregroundServiceActive: true,
        lastSeen: now,
      ),
      wellbeing: const DigitalWellbeingConfig(
        dailyScreenTimeLimitMinutes: 120,
        bedtimeEnabled: true,
        bedtimeStartHour: 22,
        bedtimeEndHour: 6,
        studyModeActive: false,
        safeBrowsingDnsEnabled: true,
        speedAlertThresholdKmh: 65.0,
      ),
      appUsage: const [
        AppUsageEntry(
          appName: 'Khan Academy Kids',
          packageId: 'org.khanacademy.kids',
          category: 'Education',
          minutesUsedToday: 32,
          dailyLimitMinutes: 90,
        ),
        AppUsageEntry(
          appName: 'YouTube',
          packageId: 'com.google.android.youtube',
          category: 'Video',
          minutesUsedToday: 28,
          dailyLimitMinutes: 45,
        ),
        AppUsageEntry(
          appName: 'Minecraft',
          packageId: 'com.mojang.minecraftpe',
          category: 'Games',
          minutesUsedToday: 18,
          dailyLimitMinutes: 30,
        ),
        AppUsageEntry(
          appName: 'Chrome Browser',
          packageId: 'com.android.chrome',
          category: 'Browser',
          minutesUsedToday: 12,
          dailyLimitMinutes: 30,
        ),
      ],
      trustedContacts: const [
        TrustedContact(
          id: 'c_mom',
          name: 'Mom (Priya)',
          relation: 'Parent',
          phone: '+91 98100 11223',
        ),
        TrustedContact(
          id: 'c_dad',
          name: 'Dad (Deepak)',
          relation: 'Parent',
          phone: '+91 98100 44556',
        ),
        TrustedContact(
          id: 'c_emergency',
          name: 'National Emergency',
          relation: 'Police / Ambulance',
          phone: '112',
          isEmergencyService: true,
        ),
        TrustedContact(
          id: 'c_childline',
          name: 'Childline India',
          relation: 'Child Helpline',
          phone: '1098',
          isEmergencyService: true,
        ),
      ],
      activeSos: null,
      activeCheckIn: null,
      remoteRingActive: false,
      auditLog: [
        SafetyLogEntry(
          id: 'log_init_1',
          timestamp: now.subtract(const Duration(minutes: 45)),
          type: SafetyEventType.geofenceEnter,
          severity: AlertSeverity.info,
          title: 'Aarav arrived at Greenfield School',
          description:
              'Transparent foreground GPS confirmed safe arrival inside School Zone.',
        ),
      ],
    );
  }

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        _state = FamilySafetyState.fromJson(
            jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        _state = _buildDefaultState();
      }
    }
    if (lockedRole != null && _state.consentAccepted) {
      _state = _copyState(role: lockedRole);
    }

    final savedUrl = prefs.getString(_serverUrlKey);
    final savedSync = prefs.getBool(_syncEnabledKey) ?? false;
    if (savedUrl != null && savedUrl.isNotEmpty) {
      configureBackend(url: savedUrl, enabled: savedSync);
    }

    if (_state.consentAccepted && _state.role == AppRole.child) {
      await _startHardwareTelemetry();
    }

    _initialized = true;
    notifyListeners();
  }

  Future<void> _startHardwareTelemetry() async {
    await telemetryService.startChildMonitoring(
      onLocation: (point) {
        updateLocation(point);
      },
      onHealthUpdate: ({
        int? batteryPercent,
        bool? isCharging,
        String? networkType,
        bool? gpsEnabled,
        bool? notificationsEnabled,
        bool? foregroundServiceActive,
      }) {
        updateDeviceHealth(
          batteryPercent: batteryPercent,
          isCharging: isCharging,
          networkType: networkType,
          gpsEnabled: gpsEnabled,
          notificationsEnabled: notificationsEnabled,
          foregroundServiceActive: foregroundServiceActive,
        );
      },
    );
  }

  Future<bool> dialTrustedContact(String phone) =>
      telemetryService.dialPhoneNumber(phone);

  Future<void> _persistAndSync({bool push = true}) async {
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, _state.toJsonString());
    if (push && backendClient.syncEnabled) {
      _syncOnline = await backendClient.pushFamilyState(_state);
      notifyListeners();
    }
  }

  Future<void> configureBackend({required String url, required bool enabled}) async {
    backendClient.baseUrl = url.trim();
    backendClient.syncEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_serverUrlKey, backendClient.baseUrl);
    await prefs.setBool(_syncEnabledKey, enabled);

    _syncTimer?.cancel();
    if (enabled) {
      _syncTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
        final remote =
            await backendClient.fetchFamilyState(_state.familyCode);
        if (remote != null) {
          _syncOnline = true;
          if (_state.role == AppRole.parent) {
            // Parent adopts child's live location/health/SOS while preserving Parent role
            _state = FamilySafetyState(
              role: _state.role,
              familyCode: _state.familyCode,
              parentPin: _state.parentPin,
              childName: remote.childName,
              consentAccepted: _state.consentAccepted,
              currentLocation: remote.currentLocation,
              locationHistory: remote.locationHistory,
              zones: _state.zones,
              deviceHealth: remote.deviceHealth,
              wellbeing: _state.wellbeing,
              appUsage: remote.appUsage,
              trustedContacts: _state.trustedContacts,
              activeSos: remote.activeSos,
              activeCheckIn: remote.activeCheckIn,
              remoteRingActive: remote.remoteRingActive,
              auditLog: remote.auditLog,
            );
          } else {
            // Child adopts Parent's zones, wellbeing locks, check-in pings, & ring state
            _state = FamilySafetyState(
              role: _state.role,
              familyCode: _state.familyCode,
              parentPin: remote.parentPin,
              childName: remote.childName,
              consentAccepted: _state.consentAccepted,
              currentLocation: _state.currentLocation,
              locationHistory: _state.locationHistory,
              zones: remote.zones,
              deviceHealth: _state.deviceHealth,
              wellbeing: remote.wellbeing,
              appUsage: _state.appUsage,
              trustedContacts: remote.trustedContacts,
              activeSos: _state.activeSos,
              activeCheckIn: remote.activeCheckIn ?? _state.activeCheckIn,
              remoteRingActive: remote.remoteRingActive,
              auditLog: remote.auditLog,
            );
            await telemetryService.setLoudRing(_state.remoteRingActive);
          }
          notifyListeners();
        }
      });
    } else {
      _syncOnline = false;
    }
    notifyListeners();
  }

  Future<void> completeOnboarding({
    required AppRole role,
    required String childName,
    required String familyCode,
    required String parentPin,
    required bool consentAccepted,
    String? serverUrl,
    bool enableSync = false,
  }) async {
    if (!consentAccepted) return;
    final effectiveRole = lockedRole ?? role;
    _state = _copyState(
      role: effectiveRole,
      childName: childName.trim().isEmpty ? _state.childName : childName.trim(),
      familyCode:
          familyCode.trim().isEmpty ? _state.familyCode : familyCode.trim(),
      parentPin: parentPin.trim().length >= 4
          ? parentPin.trim()
          : _state.parentPin,
      consentAccepted: true,
    );
    _prependLog(
      SafetyLogEntry(
        id: _uuid.v4(),
        timestamp: DateTime.now(),
        type: SafetyEventType.checkInConfirmed,
        severity: AlertSeverity.info,
        title: 'Transparent Safety Pairing Active',
        description:
            'Device configured in ${effectiveRole.name.toUpperCase()} mode with explicit consent.',
      ),
    );
    notifyListeners();
    if (enableSync && serverUrl != null && serverUrl.trim().isNotEmpty) {
      await configureBackend(url: serverUrl, enabled: true);
    }
    if (effectiveRole == AppRole.child) {
      await _startHardwareTelemetry();
    }
    await _persistAndSync();
  }

  /// Allows switching between Parent Dashboard and Child Companion (for testing or device transfer).
  /// Moving out of Child mode requires verifying [pin] when [requirePin] is true.
  bool switchRole(AppRole targetRole, {String? pin, bool requirePin = true}) {
    if (_state.role == AppRole.child &&
        targetRole != AppRole.child &&
        requirePin &&
        pin != _state.parentPin) {
      return false;
    }
    _state = _copyState(role: targetRole);
    _persistAndSync(push: false);
    return true;
  }

  String generateNewFamilyCode() {
    final code = (100000 + Random().nextInt(899999)).toString();
    _state = _copyState(familyCode: code);
    _persistAndSync();
    return code;
  }

  /// Updates child location and runs geofence + speed + health checks.
  Future<void> updateLocation(LocationPoint newPoint) async {
    final previous = _state.currentLocation;
    final transitions = SafetyEngine.evaluateGeofenceTransitions(
      previous: previous,
      current: newPoint,
      zones: _state.zones,
      childName: _state.childName,
      nextId: _uuid.v4,
    );

    final riskEvents = SafetyEngine.evaluateTelemetryRisks(
      location: newPoint,
      health: _state.deviceHealth.copyWith(lastSeen: newPoint.timestamp),
      wellbeing: _state.wellbeing,
      childName: _state.childName,
      nextId: _uuid.v4,
    );

    final updatedHistory = [
      ..._state.locationHistory,
      newPoint,
    ];
    if (updatedHistory.length > 30) {
      updatedHistory.removeAt(0);
    }

    _state = _copyState(
      currentLocation: newPoint,
      locationHistory: updatedHistory,
      deviceHealth: _state.deviceHealth.copyWith(lastSeen: newPoint.timestamp),
      auditLog: [
        ...transitions,
        ...riskEvents,
        ..._state.auditLog,
      ].take(60).toList(),
    );
    await _persistAndSync();
  }

  /// Simulates realistic movement scenarios so parents/testers can test every alert.
  Future<void> simulateScenario(String scenario) async {
    final now = DateTime.now();
    switch (scenario) {
      case 'home':
        await updateLocation(LocationPoint(
          latitude: 28.6139,
          longitude: 77.2090,
          accuracyMeters: 6.0,
          speedKmh: 0,
          timestamp: now,
          addressLabel: 'Home — Sector 14',
        ));
        break;
      case 'school':
        await updateLocation(LocationPoint(
          latitude: 28.6215,
          longitude: 77.2180,
          accuracyMeters: 8.5,
          speedKmh: 0,
          timestamp: now,
          addressLabel: 'Greenfield Public School Gate 2',
        ));
        break;
      case 'danger_zone':
        await updateLocation(LocationPoint(
          latitude: 28.6065,
          longitude: 77.2240,
          accuracyMeters: 9.0,
          speedKmh: 12,
          timestamp: now,
          addressLabel: 'Highway Construction Site (Restricted)',
        ));
        break;
      case 'high_speed':
        await updateLocation(LocationPoint(
          latitude: 28.6180,
          longitude: 77.2320,
          accuracyMeters: 15.0,
          speedKmh: 84,
          timestamp: now,
          addressLabel: 'NH-48 Express Corridor',
        ));
        break;
      case 'low_battery':
        await updateDeviceHealth(
          batteryPercent: 11,
          isCharging: false,
        );
        break;
      case 'gps_disabled':
        await updateDeviceHealth(gpsEnabled: false);
        break;
      case 'restore_health':
        await updateDeviceHealth(
          batteryPercent: 85,
          isCharging: true,
          networkType: '5G',
          gpsEnabled: true,
          notificationsEnabled: true,
          foregroundServiceActive: true,
        );
        break;
    }
  }

  Future<void> updateDeviceHealth({
    int? batteryPercent,
    bool? isCharging,
    String? networkType,
    bool? gpsEnabled,
    bool? notificationsEnabled,
    bool? foregroundServiceActive,
  }) async {
    final now = DateTime.now();
    final updatedHealth = _state.deviceHealth.copyWith(
      batteryPercent: batteryPercent,
      isCharging: isCharging,
      networkType: networkType,
      gpsEnabled: gpsEnabled,
      notificationsEnabled: notificationsEnabled,
      foregroundServiceActive: foregroundServiceActive,
      lastSeen: now,
    );

    final events = SafetyEngine.evaluateTelemetryRisks(
      location: _state.currentLocation,
      health: updatedHealth,
      wellbeing: _state.wellbeing,
      childName: _state.childName,
      nextId: _uuid.v4,
    );

    _state = _copyState(
      deviceHealth: updatedHealth,
      auditLog: [...events, ..._state.auditLog].take(60).toList(),
    );
    await _persistAndSync();
  }

  /// Triggers an immediate high-priority SOS Emergency Alert.
  Future<void> triggerSos({String method = 'Panic Button'}) async {
    final now = DateTime.now();
    final alert = SosAlert(
      id: _uuid.v4(),
      triggeredAt: now,
      location: _state.currentLocation,
      batteryPercent: _state.deviceHealth.batteryPercent,
      triggerMethod: method,
      active: true,
    );
    _state = _copyState(activeSos: alert);
    _prependLog(
      SafetyLogEntry(
        id: _uuid.v4(),
        timestamp: now,
        type: SafetyEventType.sos,
        severity: AlertSeverity.critical,
        title: 'SOS EMERGENCY TRIGGERED ($method)',
        description:
            '${_state.childName} triggered SOS at ${_state.currentLocation.addressLabel} (Battery ${_state.deviceHealth.batteryPercent}%).',
      ),
    );
    await _persistAndSync();
  }

  /// Connects an explicit, visible two-way safety check-in call during SOS.
  Future<void> connectSosTwoWayCall() async {
    final sos = _state.activeSos;
    if (sos == null) return;
    _state = _copyState(
      activeSos: sos.copyWith(twoWayCallConnected: true),
    );
    _prependLog(
      SafetyLogEntry(
        id: _uuid.v4(),
        timestamp: DateTime.now(),
        type: SafetyEventType.sos,
        severity: AlertSeverity.info,
        title: 'Two-Way SOS Audio/Video Check-In Connected',
        description:
            'Parent and ${_state.childName} joined a visible two-way emergency check-in.',
      ),
    );
    await _persistAndSync();
  }

  Future<void> resolveSos({required String resolvedBy}) async {
    final sos = _state.activeSos;
    if (sos == null) return;
    _state = _copyState(clearSos: true);
    _prependLog(
      SafetyLogEntry(
        id: _uuid.v4(),
        timestamp: DateTime.now(),
        type: SafetyEventType.sos,
        severity: AlertSeverity.info,
        title: 'SOS Alert Resolved ($resolvedBy)',
        description:
            'Emergency marked safe after confirmation with ${_state.childName}.',
      ),
    );
    await _persistAndSync();
  }

  /// Starts a 15-second Fall/Impact "Are you okay?" check on child device.
  /// If unconfirmed when timer reaches 0, automatically escalates to SOS.
  void simulateFallImpactCheck() {
    _impactTimer?.cancel();
    _impactCountdownSeconds = 15;
    _prependLog(
      SafetyLogEntry(
        id: _uuid.v4(),
        timestamp: DateTime.now(),
        type: SafetyEventType.fallImpact,
        severity: AlertSeverity.warning,
        title: 'Sudden Impact / Fall Detected',
        description:
            'Checking if ${_state.childName} is okay (15s safety countdown).',
      ),
    );
    notifyListeners();

    _impactTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final current = _impactCountdownSeconds;
      if (current == null || current <= 1) {
        timer.cancel();
        _impactCountdownSeconds = null;
        triggerSos(method: 'Fall/Impact Auto-Escalation');
      } else {
        _impactCountdownSeconds = current - 1;
        notifyListeners();
      }
    });
  }

  void cancelImpactCountdownAsSafe() {
    _impactTimer?.cancel();
    _impactCountdownSeconds = null;
    _prependLog(
      SafetyLogEntry(
        id: _uuid.v4(),
        timestamp: DateTime.now(),
        type: SafetyEventType.checkInConfirmed,
        severity: AlertSeverity.info,
        title: '${_state.childName} confirmed safe after impact alert',
        description: 'False alarm — fall countdown cancelled by child.',
      ),
    );
    _persistAndSync();
  }

  /// Parent triggers loud ring on child device (for misplaced phone / urgent attention).
  Future<void> toggleRemoteRing(bool active) async {
    _state = _copyState(remoteRingActive: active);
    if (_state.role == AppRole.child) {
      await telemetryService.setLoudRing(active);
    }
    _prependLog(
      SafetyLogEntry(
        id: _uuid.v4(),
        timestamp: DateTime.now(),
        type: SafetyEventType.remoteRing,
        severity: active ? AlertSeverity.warning : AlertSeverity.info,
        title: active
            ? 'Loud Attention Ring Activated'
            : 'Loud Attention Ring Stopped',
        description: active
            ? 'Parent triggered loud siren ring on ${_state.childName}\'s device.'
            : 'Device ring acknowledged and silenced.',
      ),
    );
    await _persistAndSync();
  }

  /// Parent sends an explicit "Are you safe?" check-in ping.
  Future<void> sendCheckInRequest({
    required String message,
    bool requestTwoWayVideo = false,
  }) async {
    final now = DateTime.now();
    _state = _copyState(
      activeCheckIn: CheckInRequest(
        id: _uuid.v4(),
        requestedAt: now,
        message: message,
        requestTwoWayVideo: requestTwoWayVideo,
        status: CheckInStatus.pending,
      ),
    );
    _prependLog(
      SafetyLogEntry(
        id: _uuid.v4(),
        timestamp: now,
        type: SafetyEventType.checkInRequest,
        severity: AlertSeverity.info,
        title: requestTwoWayVideo
            ? 'Two-Way Video Safety Check-In Sent'
            : '"Are You Safe?" Ping Sent',
        description: 'Prompt sent to ${_state.childName}: "$message"',
      ),
    );
    await _persistAndSync();
  }

  /// Child responds to parent's check-in request transparently.
  Future<void> respondToCheckIn({
    required CheckInStatus status,
    String? note,
  }) async {
    final req = _state.activeCheckIn;
    if (req == null) return;
    final now = DateTime.now();
    _state = _copyState(
      activeCheckIn: req.copyWith(
        status: status,
        childNote: note,
        respondedAt: now,
      ),
    );
    _prependLog(
      SafetyLogEntry(
        id: _uuid.v4(),
        timestamp: now,
        type: SafetyEventType.checkInConfirmed,
        severity: AlertSeverity.info,
        title: status == CheckInStatus.activeTwoWayCall
            ? '${_state.childName} joined Two-Way Video Check-In'
            : '${_state.childName} confirmed "I\'m Safe"',
        description: note != null && note.trim().isNotEmpty
            ? 'Note: "${note.trim()}" at ${_state.currentLocation.addressLabel}'
            : 'Confirmed at ${_state.currentLocation.addressLabel}',
      ),
    );
    await _persistAndSync();
  }

  Future<void> clearCheckIn() async {
    _state = _copyState(clearCheckIn: true);
    await _persistAndSync();
  }

  Future<void> addGeofenceZone(GeofenceZone zone) async {
    _state = _copyState(zones: [..._state.zones, zone]);
    _prependLog(
      SafetyLogEntry(
        id: _uuid.v4(),
        timestamp: DateTime.now(),
        type: SafetyEventType.geofenceEnter,
        severity: AlertSeverity.info,
        title: 'Geofence Added: ${zone.name}',
        description:
            '${zone.zoneType == ZoneType.restricted ? "Restricted Zone" : "Safe Zone"} (${zone.radiusMeters.toInt()}m radius).',
      ),
    );
    await _persistAndSync();
  }

  Future<void> removeGeofenceZone(String zoneId) async {
    _state = _copyState(
      zones: _state.zones.where((z) => z.id != zoneId).toList(),
    );
    await _persistAndSync();
  }

  Future<void> updateWellbeing(DigitalWellbeingConfig config) async {
    _state = _copyState(wellbeing: config);
    _prependLog(
      SafetyLogEntry(
        id: _uuid.v4(),
        timestamp: DateTime.now(),
        type: SafetyEventType.bedtimeLock,
        severity: AlertSeverity.info,
        title: 'Digital Wellbeing Rules Updated',
        description:
            'Daily limit ${config.dailyScreenTimeLimitMinutes}m, Study Mode: ${config.studyModeActive ? "ON" : "OFF"}, Safe Browsing DNS: ${config.safeBrowsingDnsEnabled ? "ON" : "OFF"}.',
      ),
    );
    await _persistAndSync();
  }

  Future<void> toggleAppBlocked(String packageId, bool blocked) async {
    final updated = _state.appUsage
        .map((app) =>
            app.packageId == packageId ? app.copyWith(isBlocked: blocked) : app)
        .toList();
    _state = _copyState(appUsage: updated);
    await _persistAndSync();
  }

  Future<void> addTrustedContact(TrustedContact contact) async {
    _state = _copyState(
      trustedContacts: [..._state.trustedContacts, contact],
    );
    await _persistAndSync();
  }

  void _prependLog(SafetyLogEntry entry) {
    _state = _copyState(
      auditLog: [entry, ..._state.auditLog].take(60).toList(),
    );
  }

  FamilySafetyState _copyState({
    AppRole? role,
    String? familyCode,
    String? parentPin,
    String? childName,
    bool? consentAccepted,
    LocationPoint? currentLocation,
    List<LocationPoint>? locationHistory,
    List<GeofenceZone>? zones,
    DeviceHealth? deviceHealth,
    DigitalWellbeingConfig? wellbeing,
    List<AppUsageEntry>? appUsage,
    List<TrustedContact>? trustedContacts,
    SosAlert? activeSos,
    bool clearSos = false,
    CheckInRequest? activeCheckIn,
    bool clearCheckIn = false,
    bool? remoteRingActive,
    List<SafetyLogEntry>? auditLog,
  }) {
    return FamilySafetyState(
      role: role ?? _state.role,
      familyCode: familyCode ?? _state.familyCode,
      parentPin: parentPin ?? _state.parentPin,
      childName: childName ?? _state.childName,
      consentAccepted: consentAccepted ?? _state.consentAccepted,
      currentLocation: currentLocation ?? _state.currentLocation,
      locationHistory: locationHistory ?? _state.locationHistory,
      zones: zones ?? _state.zones,
      deviceHealth: deviceHealth ?? _state.deviceHealth,
      wellbeing: wellbeing ?? _state.wellbeing,
      appUsage: appUsage ?? _state.appUsage,
      trustedContacts: trustedContacts ?? _state.trustedContacts,
      activeSos: clearSos ? null : (activeSos ?? _state.activeSos),
      activeCheckIn:
          clearCheckIn ? null : (activeCheckIn ?? _state.activeCheckIn),
      remoteRingActive: remoteRingActive ?? _state.remoteRingActive,
      auditLog: auditLog ?? _state.auditLog,
    );
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    _impactTimer?.cancel();
    telemetryService.stopMonitoring();
    super.dispose();
  }
}
