import 'dart:async';

import 'package:battery_plus/battery_plus.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/safety_models.dart';

/// Bridges real smartphone hardware sensors (GPS, Battery, Network, Dialer,
/// and Android visible protection notification / loud ring) into SafeNest.
/// All calls fail safely when running in tests, web, or simulator environments.
class DeviceTelemetryService {
  static const MethodChannel _platform =
      MethodChannel('com.safenest/safety_platform');

  final bool enabled;
  final Battery _battery = Battery();
  final Connectivity _connectivity = Connectivity();

  DeviceTelemetryService({this.enabled = true});

  StreamSubscription<Position>? _positionSub;
  StreamSubscription<BatteryState>? _batterySub;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  /// Requests location + notification permissions and starts live GPS, battery,
  /// and connectivity listeners for the Child device.
  Future<void> startChildMonitoring({
    required void Function(LocationPoint point) onLocation,
    required void Function({
      int? batteryPercent,
      bool? isCharging,
      String? networkType,
      bool? gpsEnabled,
      bool? notificationsEnabled,
      bool? foregroundServiceActive,
    }) onHealthUpdate,
  }) async {
    await stopMonitoring();
    if (!enabled) return;

    // 1. Show persistent visible Android notification (transparent monitoring)
    await setProtectionNotification(
      active: true,
      title: 'SafeNest Child Protection Active',
      body: 'Live safety GPS & check-in monitoring is active.',
    );

    // 2. Battery monitor
    try {
      final level = await _battery.batteryLevel;
      final state = await _battery.batteryState;
      onHealthUpdate(
        batteryPercent: level,
        isCharging: state == BatteryState.charging || state == BatteryState.full,
      );
      _batterySub = _battery.onBatteryStateChanged.listen((state) async {
        try {
          final currentLevel = await _battery.batteryLevel;
          onHealthUpdate(
            batteryPercent: currentLevel,
            isCharging:
                state == BatteryState.charging || state == BatteryState.full,
          );
        } catch (_) {}
      });
    } catch (_) {}

    // 3. Network connectivity monitor
    try {
      final results = await _connectivity.checkConnectivity();
      onHealthUpdate(networkType: _formatConnectivity(results));
      _connectivitySub = _connectivity.onConnectivityChanged.listen((results) {
        onHealthUpdate(networkType: _formatConnectivity(results));
      });
    } catch (_) {}

    // 4. Real GPS location stream
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        onHealthUpdate(gpsEnabled: false);
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        onHealthUpdate(gpsEnabled: false);
        return;
      }

      onHealthUpdate(gpsEnabled: true);

      final initial = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      onLocation(_toLocationPoint(initial));

      _positionSub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 15,
        ),
      ).listen(
        (pos) => onLocation(_toLocationPoint(pos)),
        onError: (_) => onHealthUpdate(gpsEnabled: false),
      );
    } catch (_) {}
  }

  LocationPoint _toLocationPoint(Position pos) {
    final speedKmh = (pos.speed.isNaN || pos.speed < 0) ? 0.0 : pos.speed * 3.6;
    return LocationPoint(
      latitude: pos.latitude,
      longitude: pos.longitude,
      accuracyMeters: pos.accuracy,
      speedKmh: speedKmh,
      timestamp: DateTime.now(),
      addressLabel:
          'GPS (${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)})',
    );
  }

  String _formatConnectivity(List<ConnectivityResult> results) {
    if (results.contains(ConnectivityResult.wifi)) return 'Wi-Fi';
    if (results.contains(ConnectivityResult.mobile)) return 'Mobile Data';
    if (results.contains(ConnectivityResult.ethernet)) return 'Ethernet';
    return 'Offline';
  }

  Future<void> setProtectionNotification({
    required bool active,
    required String title,
    required String body,
  }) async {
    if (!enabled) return;
    try {
      await _platform.invokeMethod('setProtectionNotification', {
        'active': active,
        'title': title,
        'body': body,
      });
    } catch (_) {}
  }

  Future<void> setLoudRing(bool active) async {
    if (!enabled) return;
    try {
      await _platform.invokeMethod('setLoudRing', {'active': active});
    } catch (_) {}
  }

  Future<bool> dialPhoneNumber(String phone) async {
    if (!enabled) return false;
    try {
      final sanitized = phone.replaceAll(RegExp(r'[^0-9+]'), '');
      final uri = Uri(scheme: 'tel', path: sanitized);
      if (await canLaunchUrl(uri)) {
        return await launchUrl(uri);
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<void> stopMonitoring() async {
    await _positionSub?.cancel();
    await _batterySub?.cancel();
    await _connectivitySub?.cancel();
    _positionSub = null;
    _batterySub = null;
    _connectivitySub = null;
  }
}
