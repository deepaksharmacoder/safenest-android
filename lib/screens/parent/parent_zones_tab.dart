import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../models/safety_models.dart';
import '../../services/safety_controller.dart';
import '../../services/safety_engine.dart';

/// Manages Safe Zones (Home, School, Tuition), Restricted/Danger Zones,
/// Expected Arrival Deadlines, and Transit Speed Alert Thresholds.
class ParentZonesTab extends StatelessWidget {
  final SafetyController controller;

  const ParentZonesTab({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final s = controller.state;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Safe & Danger Geofence Zones',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            FilledButton.icon(
              onPressed: () => _showAddZoneDialog(context),
              icon: const Icon(Icons.add_location_alt_outlined),
              label: const Text('Add Zone'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        const Text(
          'Receive instant alerts when your child enters/exits Safe Zones, approaches Restricted Zones, or misses a scheduled arrival time.',
          style: TextStyle(color: Colors.black54, fontSize: 13),
        ),
        const SizedBox(height: 14),
        ...s.zones.map((zone) {
          final isRestricted = zone.zoneType == ZoneType.restricted;
          final inside = SafetyEngine.isInsideZone(s.currentLocation, zone);
          final late = SafetyEngine.isLateArrival(
            zone: zone,
            current: s.currentLocation,
            now: DateTime.now(),
          );
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: isRestricted
                    ? const Color(0xFFFEE2E2)
                    : const Color(0xFFDCFCE7),
                child: Icon(
                  isRestricted ? Icons.dangerous : Icons.shield,
                  color: isRestricted
                      ? const Color(0xFFDC2626)
                      : const Color(0xFF15803D),
                ),
              ),
              title: Row(
                children: [
                  Expanded(
                    child: Text(
                      zone.name,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  if (inside)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDBEAFE),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        'Inside Now',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1D4ED8),
                        ),
                      ),
                    ),
                ],
              ),
              subtitle: Text(
                '${isRestricted ? "Restricted / Danger Zone" : "Safe Zone"} • ${zone.radiusMeters.toInt()}m radius'
                '${zone.expectedArrivalHhMm != null ? " • Expected by ${zone.expectedArrivalHhMm}" : ""}'
                '${late ? " (OVERDUE)" : ""}',
              ),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () => controller.removeGeofenceZone(zone.id),
              ),
            ),
          );
        }),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Transit Speed Safety Threshold',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 4),
                Text(
                  'Alert parent if travel speed exceeds ${s.wellbeing.speedAlertThresholdKmh.toInt()} km/h',
                  style: const TextStyle(color: Colors.black54, fontSize: 13),
                ),
                Slider(
                  value: s.wellbeing.speedAlertThresholdKmh,
                  min: 30,
                  max: 110,
                  divisions: 16,
                  label: '${s.wellbeing.speedAlertThresholdKmh.toInt()} km/h',
                  onChanged: (v) => controller.updateWellbeing(
                    s.wellbeing.copyWith(speedAlertThresholdKmh: v),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _showAddZoneDialog(BuildContext context) async {
    final nameController = TextEditingController();
    final radiusController = TextEditingController(text: '250');
    final arrivalController = TextEditingController();
    var zoneType = ZoneType.safe;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Create Safety Geofence'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Zone Name (e.g., Tuition Center)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                SegmentedButton<ZoneType>(
                  segments: const [
                    ButtonSegment(
                      value: ZoneType.safe,
                      label: Text('Safe Zone'),
                      icon: Icon(Icons.shield_outlined),
                    ),
                    ButtonSegment(
                      value: ZoneType.restricted,
                      label: Text('Danger Zone'),
                      icon: Icon(Icons.warning_amber),
                    ),
                  ],
                  selected: {zoneType},
                  onSelectionChanged: (v) => setState(() => zoneType = v.first),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: radiusController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Radius (meters)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: arrivalController,
                  decoration: const InputDecoration(
                    labelText: 'Expected Arrival (optional HH:mm, e.g. 16:30)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final name = nameController.text.trim();
                if (name.isEmpty) return;
                final radius =
                    double.tryParse(radiusController.text.trim()) ?? 250;
                final loc = controller.state.currentLocation;
                controller.addGeofenceZone(
                  GeofenceZone(
                    id: const Uuid().v4(),
                    name: name,
                    latitude: loc.latitude + 0.002,
                    longitude: loc.longitude + 0.002,
                    radiusMeters: radius.clamp(100, 2000),
                    zoneType: zoneType,
                    expectedArrivalHhMm: arrivalController.text.trim().isEmpty
                        ? null
                        : arrivalController.text.trim(),
                  ),
                );
                Navigator.of(ctx).pop();
              },
              child: const Text('Save Zone'),
            ),
          ],
        ),
      ),
    );
  }
}
