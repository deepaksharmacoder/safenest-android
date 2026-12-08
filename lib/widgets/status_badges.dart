import 'dart:math';

import 'package:flutter/material.dart';

import '../models/safety_models.dart';

/// Compact status chip used across Parent and Child dashboards.
class StatusPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const StatusPill({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// Interactive schematic GPS & Geofence map canvas showing safe zones,
/// restricted zones, daily route breadcrumbs, and child live pin.
class SafetyMapCanvas extends StatelessWidget {
  final LocationPoint currentLocation;
  final List<LocationPoint> history;
  final List<GeofenceZone> zones;
  final String childName;

  const SafetyMapCanvas({
    super.key,
    required this.currentLocation,
    required this.history,
    required this.zones,
    required this.childName,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Container(
        height: 245,
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFEFF6FF), Color(0xFFE0F2FE)],
          ),
          border: Border.all(color: const Color(0xFFBFDBFE)),
          borderRadius: BorderRadius.circular(18),
        ),
        child: CustomPaint(
          painter: _SafetyMapPainter(
            currentLocation: currentLocation,
            history: history,
            zones: zones,
            childName: childName,
          ),
          child: Align(
            alignment: Alignment.topRight,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${currentLocation.latitude.toStringAsFixed(4)}, ${currentLocation.longitude.toStringAsFixed(4)} • ±${currentLocation.accuracyMeters.toInt()}m',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E3A8A),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SafetyMapPainter extends CustomPainter {
  final LocationPoint currentLocation;
  final List<LocationPoint> history;
  final List<GeofenceZone> zones;
  final String childName;

  _SafetyMapPainter({
    required this.currentLocation,
    required this.history,
    required this.zones,
    required this.childName,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Draw subtle coordinate grid
    final gridPaint = Paint()
      ..color = const Color(0xFFCBD5E1).withValues(alpha: 0.45)
      ..strokeWidth = 1;
    for (var x = 24.0; x < size.width; x += 36) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (var y = 24.0; y < size.height; y += 36) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final allLats = <double>[
      currentLocation.latitude,
      ...history.map((p) => p.latitude),
      ...zones.map((z) => z.latitude),
    ];
    final allLons = <double>[
      currentLocation.longitude,
      ...history.map((p) => p.longitude),
      ...zones.map((z) => z.longitude),
    ];

    final minLat = allLats.reduce(min) - 0.004;
    final maxLat = allLats.reduce(max) + 0.004;
    final minLon = allLons.reduce(min) - 0.004;
    final maxLon = allLons.reduce(max) + 0.004;

    Offset project(double lat, double lon) {
      final dx = ((lon - minLon) / max(0.0001, maxLon - minLon)) *
              (size.width - 60) +
          30;
      final dy = (1 - (lat - minLat) / max(0.0001, maxLat - minLat)) *
              (size.height - 60) +
          30;
      return Offset(dx, dy);
    }

    // Draw geofence zones
    for (final zone in zones) {
      final center = project(zone.latitude, zone.longitude);
      final isRestricted = zone.zoneType == ZoneType.restricted;
      final baseColor =
          isRestricted ? const Color(0xFFDC2626) : const Color(0xFF059669);
      final radiusPx = (zone.radiusMeters / 10).clamp(24.0, 48.0);

      canvas.drawCircle(
        center,
        radiusPx,
        Paint()..color = baseColor.withValues(alpha: 0.14),
      );
      canvas.drawCircle(
        center,
        radiusPx,
        Paint()
          ..color = baseColor.withValues(alpha: 0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );

      final tp = TextPainter(
        text: TextSpan(
          text: zone.name,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: baseColor,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy + radiusPx - 14));
    }

    // Draw route history path
    if (history.length > 1) {
      final path = Path();
      final first = project(history.first.latitude, history.first.longitude);
      path.moveTo(first.dx, first.dy);
      for (var i = 1; i < history.length; i++) {
        final pt = project(history[i].latitude, history[i].longitude);
        path.lineTo(pt.dx, pt.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFF2563EB).withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round,
      );
    }

    // Draw live child marker
    final livePos =
        project(currentLocation.latitude, currentLocation.longitude);
    canvas.drawCircle(
      livePos,
      18,
      Paint()..color = const Color(0xFF2563EB).withValues(alpha: 0.18),
    );
    canvas.drawCircle(
      livePos,
      9,
      Paint()..color = const Color(0xFF1D4ED8),
    );
    canvas.drawCircle(
      livePos,
      4,
      Paint()..color = Colors.white,
    );

    final namePainter = TextPainter(
      text: TextSpan(
        text: '$childName (${currentLocation.speedKmh.toStringAsFixed(0)} km/h)',
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: Color(0xFF0F172A),
          backgroundColor: Color(0xCCFFFFFF),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    namePainter.paint(
      canvas,
      Offset(livePos.dx - namePainter.width / 2, livePos.dy - 26),
    );
  }

  @override
  bool shouldRepaint(covariant _SafetyMapPainter oldDelegate) {
    return oldDelegate.currentLocation != currentLocation ||
        oldDelegate.history.length != history.length ||
        oldDelegate.zones.length != zones.length;
  }
}

/// Prompts for the 4-digit Parent PIN before changing role out of Child Mode.
Future<String?> showParentPinDialog(BuildContext context) async {
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Parent PIN Required'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Enter the Parent PIN to modify safety settings or switch back to Parent Dashboard.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: controller,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: 6,
            decoration: const InputDecoration(
              labelText: 'Parent PIN (default: 1234)',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
          child: const Text('Verify'),
        ),
      ],
    ),
  );
}
