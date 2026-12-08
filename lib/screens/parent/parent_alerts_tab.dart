import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/safety_models.dart';
import '../../services/safety_controller.dart';

/// Displays Device Integrity Watchdog, Multi-Device Sync Config, and Shared Audit Log.
class ParentAlertsTab extends StatelessWidget {
  final SafetyController controller;

  const ParentAlertsTab({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final s = controller.state;
    final h = s.deviceHealth;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.health_and_safety,
                        color: Color(0xFF1D4ED8)),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Device Health & Anti-Tamper Watchdog',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                    ),
                    TextButton(
                      onPressed: () => _showBackendDialog(context),
                      child: Text(
                        controller.backendClient.syncEnabled
                            ? (controller.syncOnline ? 'Sync ON' : 'Offline')
                            : 'Setup Sync',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _WatchdogRow(
                  label: 'Foreground Protection Notification',
                  ok: h.foregroundServiceActive,
                  okText: 'Visible & Active',
                  badText: 'Stopped',
                ),
                _WatchdogRow(
                  label: 'GPS Location Permission',
                  ok: h.gpsEnabled,
                  okText: 'Enabled',
                  badText: 'Disabled — Alert Sent',
                ),
                _WatchdogRow(
                  label: 'Safety Notifications Permission',
                  ok: h.notificationsEnabled,
                  okText: 'Enabled',
                  badText: 'Disabled — Alert Sent',
                ),
                _WatchdogRow(
                  label: 'Network Connectivity',
                  ok: !h.isOffline,
                  okText: '${h.networkType} Connected',
                  badText: 'Offline (Last location cached)',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Shared Safety Audit Log (Transparent)',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 8),
        ...s.auditLog.map((entry) {
          final Color color;
          final IconData icon;
          switch (entry.severity) {
            case AlertSeverity.critical:
              color = const Color(0xFFDC2626);
              icon = Icons.error_outline;
              break;
            case AlertSeverity.warning:
              color = const Color(0xFFD97706);
              icon = Icons.warning_amber;
              break;
            case AlertSeverity.info:
              color = const Color(0xFF1D4ED8);
              icon = Icons.info_outline;
              break;
          }
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: color.withValues(alpha: 0.12),
                child: Icon(icon, color: color),
              ),
              title: Text(
                entry.title,
                style:
                    const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
              subtitle: Text(
                '${entry.description}\n${DateFormat('dd MMM, hh:mm a').format(entry.timestamp)}',
              ),
              isThreeLine: true,
            ),
          );
        }),
      ],
    );
  }

  Future<void> _showBackendDialog(BuildContext context) async {
    final urlCtrl =
        TextEditingController(text: controller.backendClient.baseUrl);
    var enabled = controller.backendClient.syncEnabled;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Real-Time Multi-Device Sync'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Connect Parent & Child phones over the SafeNest Node.js backend (backend/server.js).',
                style: TextStyle(fontSize: 12.5),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: urlCtrl,
                decoration: const InputDecoration(
                  labelText: 'Server URL (e.g. http://10.0.2.2:8787)',
                  border: OutlineInputBorder(),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Enable Live Backend Sync'),
                value: enabled,
                onChanged: (v) => setState(() => enabled = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Close'),
            ),
            FilledButton(
              onPressed: () {
                controller.configureBackend(
                  url: urlCtrl.text,
                  enabled: enabled,
                );
                Navigator.of(ctx).pop();
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}

class _WatchdogRow extends StatelessWidget {
  final String label;
  final bool ok;
  final String okText;
  final String badText;

  const _WatchdogRow({
    required this.label,
    required this.ok,
    required this.okText,
    required this.badText,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            ok ? Icons.check_circle : Icons.cancel,
            size: 18,
            color: ok ? const Color(0xFF15803D) : const Color(0xFFDC2626),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 13))),
          Text(
            ok ? okText : badText,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: ok ? const Color(0xFF15803D) : const Color(0xFFDC2626),
            ),
          ),
        ],
      ),
    );
  }
}
