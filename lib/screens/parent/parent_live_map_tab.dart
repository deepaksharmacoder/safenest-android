import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/safety_models.dart';
import '../../services/safety_controller.dart';
import '../../widgets/status_badges.dart';
import '../shared/two_way_checkin_dialog.dart';

/// Parent Live Location, Check-In & Immediate Safety Actions tab.
class ParentLiveMapTab extends StatelessWidget {
  final SafetyController controller;

  const ParentLiveMapTab({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final s = controller.state;
    final health = s.deviceHealth;
    final zones = controller.currentZones;
    final activeZoneText = zones.isEmpty
        ? 'In Transit (Outside saved zones)'
        : zones.map((z) => z.name).join(', ');
    final insideDanger =
        zones.any((z) => z.zoneType == ZoneType.restricted);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (s.activeSos != null) _SosBanner(controller: controller),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${s.childName}\'s Live Location',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    s.currentLocation.addressLabel,
                    style: const TextStyle(color: Colors.black54, fontSize: 13),
                  ),
                ],
              ),
            ),
            StatusPill(
              icon: insideDanger ? Icons.warning_amber : Icons.verified_user,
              label: activeZoneText,
              color: insideDanger
                  ? const Color(0xFFDC2626)
                  : const Color(0xFF059669),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SafetyMapCanvas(
          currentLocation: s.currentLocation,
          history: s.locationHistory,
          zones: s.zones,
          childName: s.childName,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            StatusPill(
              icon: health.isCharging
                  ? Icons.battery_charging_full
                  : Icons.battery_std,
              label: '${health.batteryPercent}% Battery',
              color: health.batteryPercent <= 15
                  ? const Color(0xFFDC2626)
                  : const Color(0xFF0F766E),
            ),
            StatusPill(
              icon: Icons.network_cell,
              label: health.networkType,
              color: health.isOffline
                  ? const Color(0xFFDC2626)
                  : const Color(0xFF1D4ED8),
            ),
            StatusPill(
              icon: Icons.speed,
              label: '${s.currentLocation.speedKmh.toStringAsFixed(0)} km/h',
              color: s.currentLocation.speedKmh >
                      s.wellbeing.speedAlertThresholdKmh
                  ? const Color(0xFFD97706)
                  : const Color(0xFF475569),
            ),
            StatusPill(
              icon: health.gpsEnabled ? Icons.gps_fixed : Icons.gps_off,
              label: health.gpsEnabled ? 'GPS Active' : 'GPS Disabled!',
              color: health.gpsEnabled
                  ? const Color(0xFF15803D)
                  : const Color(0xFFDC2626),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Text(
          'Immediate Safety Actions',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => controller.sendCheckInRequest(
                  message: 'Please tap "I\'m Safe" to confirm.',
                  requestTwoWayVideo: false,
                ),
                icon: const Icon(Icons.mark_chat_read_outlined),
                label: const Text('"Are You Safe?" Ping'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.tonalIcon(
                onPressed: () async {
                  await controller.sendCheckInRequest(
                    message: 'Parent requested a Two-Way Video Check-In.',
                    requestTwoWayVideo: true,
                  );
                  if (context.mounted) {
                    showDialog<void>(
                      context: context,
                      builder: (_) => TwoWayCheckInDialog(
                        childName: s.childName,
                        isSosMode: false,
                        isChildDevice: false,
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.videocam_outlined),
                label: const Text('Two-Way Check-In'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => controller.toggleRemoteRing(!s.remoteRingActive),
            icon: Icon(
              s.remoteRingActive
                  ? Icons.notifications_off
                  : Icons.notifications_active,
              color: s.remoteRingActive ? Colors.red : null,
            ),
            label: Text(
              s.remoteRingActive
                  ? 'Stop Loud Attention Ring'
                  : 'Ring Child Phone Loudly (Find / Alert)',
            ),
          ),
        ),
        if (s.activeCheckIn != null) ...[
          const SizedBox(height: 12),
          _CheckInStatusCard(checkIn: s.activeCheckIn!, controller: controller),
        ],
        const SizedBox(height: 18),
        const Text(
          'Live Telemetry Simulator (Test Scenarios)',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ActionChip(
              avatar: const Icon(Icons.home, size: 16),
              label: const Text('Move to Home'),
              onPressed: () => controller.simulateScenario('home'),
            ),
            ActionChip(
              avatar: const Icon(Icons.school, size: 16),
              label: const Text('Move to School'),
              onPressed: () => controller.simulateScenario('school'),
            ),
            ActionChip(
              avatar: const Icon(Icons.dangerous, size: 16, color: Colors.red),
              label: const Text('Enter Danger Zone'),
              onPressed: () => controller.simulateScenario('danger_zone'),
            ),
            ActionChip(
              avatar: const Icon(Icons.speed, size: 16, color: Colors.orange),
              label: const Text('High Speed (84 km/h)'),
              onPressed: () => controller.simulateScenario('high_speed'),
            ),
            ActionChip(
              avatar:
                  const Icon(Icons.battery_alert, size: 16, color: Colors.red),
              label: const Text('Low Battery (11%)'),
              onPressed: () => controller.simulateScenario('low_battery'),
            ),
            ActionChip(
              avatar: const Icon(Icons.gps_off, size: 16, color: Colors.red),
              label: const Text('GPS Turned Off'),
              onPressed: () => controller.simulateScenario('gps_disabled'),
            ),
            ActionChip(
              avatar: const Icon(Icons.restore, size: 16, color: Colors.green),
              label: const Text('Restore Healthy'),
              onPressed: () => controller.simulateScenario('restore_health'),
            ),
          ],
        ),
        const SizedBox(height: 18),
        const Text(
          'Today\'s Location Timeline',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 8),
        ...s.locationHistory.reversed.take(6).map(
              (pt) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  radius: 16,
                  backgroundColor: Color(0xFFDBEAFE),
                  child: Icon(Icons.place, size: 18, color: Color(0xFF1D4ED8)),
                ),
                title: Text(pt.addressLabel),
                subtitle: Text(
                  '${DateFormat('hh:mm a').format(pt.timestamp)} • ${pt.speedKmh.toStringAsFixed(0)} km/h',
                ),
              ),
            ),
      ],
    );
  }
}

class _SosBanner extends StatelessWidget {
  final SafetyController controller;

  const _SosBanner({required this.controller});

  @override
  Widget build(BuildContext context) {
    final sos = controller.state.activeSos!;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFDC2626), width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.emergency, color: Color(0xFFDC2626), size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'ACTIVE SOS ALERT — ${sos.triggerMethod}',
                  style: const TextStyle(
                    color: Color(0xFF991B1B),
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Location: ${sos.location.addressLabel} • Battery: ${sos.batteryPercent}%',
            style: const TextStyle(fontSize: 13),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFDC2626),
                  ),
                  onPressed: () {
                    controller.connectSosTwoWayCall();
                    showDialog<void>(
                      context: context,
                      builder: (_) => TwoWayCheckInDialog(
                        childName: controller.state.childName,
                        isSosMode: true,
                        isChildDevice: false,
                      ),
                    );
                  },
                  icon: const Icon(Icons.video_call),
                  label: const Text('Join SOS Video Call'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () => controller.resolveSos(resolvedBy: 'Parent'),
                child: const Text('Mark Safe'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CheckInStatusCard extends StatelessWidget {
  final CheckInRequest checkIn;
  final SafetyController controller;

  const _CheckInStatusCard({
    required this.checkIn,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final confirmed = checkIn.status == CheckInStatus.confirmedSafe;
    return Card(
      color: confirmed ? const Color(0xFFF0FDF4) : const Color(0xFFEFF6FF),
      child: ListTile(
        leading: Icon(
          confirmed ? Icons.check_circle : Icons.hourglass_top,
          color: confirmed ? const Color(0xFF15803D) : const Color(0xFF1D4ED8),
        ),
        title: Text(
          confirmed
              ? '${controller.state.childName} confirmed: I\'m Safe'
              : 'Waiting for ${controller.state.childName}\'s check-in response',
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        subtitle: Text(checkIn.childNote ?? checkIn.message),
        trailing: IconButton(
          icon: const Icon(Icons.close),
          onPressed: controller.clearCheckIn,
        ),
      ),
    );
  }
}
