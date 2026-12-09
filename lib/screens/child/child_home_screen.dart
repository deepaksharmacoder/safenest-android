import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/safety_models.dart';
import '../../services/safety_controller.dart';
import '../../widgets/status_badges.dart';
import '../shared/two_way_checkin_dialog.dart';

/// Child Safety Companion UI with persistent transparency banner,
/// one-tap SOS panic button, fall-impact countdown, check-in responses,
/// and emergency-accessible trusted contacts even during bedtime/study locks.
class ChildHomeScreen extends StatefulWidget {
  final SafetyController controller;

  const ChildHomeScreen({super.key, required this.controller});

  @override
  State<ChildHomeScreen> createState() => _ChildHomeScreenState();
}

class _ChildHomeScreenState extends State<ChildHomeScreen> {
  final TextEditingController _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final s = c.state;
    final locked = c.isDeviceLockedForChild;
    final remainingMinutes = (s.wellbeing.dailyScreenTimeLimitMinutes -
            c.totalMinutesUsedToday)
        .clamp(0, 999);

    return Scaffold(
      appBar: AppBar(
        title: Text('SafeNest • ${s.childName}\'s Phone'),
        actions: [
          TextButton.icon(
            onPressed: () async {
              final pin = await showParentPinDialog(context);
              if (pin == null) return;
              if (c.lockedRole == AppRole.child) {
                if (pin != s.parentPin) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Incorrect Parent PIN')),
                    );
                  }
                  return;
                }
                if (context.mounted) {
                  _showChildParentSettingsDialog(context, c);
                }
                return;
              }
              final ok = c.switchRole(AppRole.parent, pin: pin);
              if (!ok && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Incorrect Parent PIN')),
                );
              }
            },
            icon: const Icon(Icons.lock_outline, size: 18),
            label: Text(
                c.lockedRole == AppRole.child ? 'Settings' : 'Parent Mode'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Persistent Transparency Notification Banner
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF6EE7B7)),
            ),
            child: Row(
              children: [
                const Icon(Icons.visibility, color: Color(0xFF059669)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Protection Notification Active (Visible)',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF065F46),
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        'Sharing GPS (${s.currentLocation.addressLabel}) & battery (${s.deviceHealth.batteryPercent}%) with Parent.',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          if (s.remoteRingActive)
            Card(
              color: const Color(0xFFFEF3C7),
              child: ListTile(
                leading: const Icon(Icons.notifications_active,
                    color: Color(0xFFD97706), size: 30),
                title: const Text(
                  'Parent is Ringing Your Phone!',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: const Text('Loud alert tone playing to help locate you.'),
                trailing: FilledButton(
                  onPressed: () => c.toggleRemoteRing(false),
                  child: const Text('Silence'),
                ),
              ),
            ),

          if (c.impactCountdownSeconds != null)
            Card(
              color: const Color(0xFFFEF2F2),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: Color(0xFFDC2626), width: 2),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Text(
                      'Sudden Impact Detected — SOS in ${c.impactCountdownSeconds}s',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF991B1B),
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Tap below if you are safe so we do not send an automatic emergency SOS.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF16A34A),
                      ),
                      onPressed: c.cancelImpactCountdownAsSafe,
                      icon: const Icon(Icons.check),
                      label: const Text('I\'m Okay — Cancel SOS'),
                    ),
                  ],
                ),
              ),
            ),

          if (s.activeCheckIn != null &&
              s.activeCheckIn!.status == CheckInStatus.pending)
            _PendingCheckInCard(
              request: s.activeCheckIn!,
              noteController: _noteController,
              onConfirmSafe: () => c.respondToCheckIn(
                status: CheckInStatus.confirmedSafe,
                note: _noteController.text.isEmpty
                    ? 'I am safe right now'
                    : _noteController.text,
              ),
              onJoinVideo: () async {
                await c.respondToCheckIn(
                  status: CheckInStatus.activeTwoWayCall,
                  note: 'Joined two-way check-in call',
                );
                if (context.mounted) {
                  showDialog<void>(
                    context: context,
                    builder: (_) => TwoWayCheckInDialog(
                      childName: s.childName,
                      isSosMode: false,
                      isChildDevice: true,
                    ),
                  );
                }
              },
            ),

          const SizedBox(height: 10),
          // Primary SOS Panic Action Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: s.activeSos != null
                    ? [const Color(0xFF991B1B), const Color(0xFFDC2626)]
                    : [const Color(0xFFDC2626), const Color(0xFFEF4444)],
              ),
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFDC2626).withValues(alpha: 0.25),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              children: [
                const Icon(Icons.sos_rounded, color: Colors.white, size: 52),
                const SizedBox(height: 8),
                Text(
                  s.activeSos != null
                      ? 'SOS ALERT ACTIVE — PARENTS NOTIFIED'
                      : 'Need Help Right Now?',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  s.activeSos != null
                      ? 'Sharing live GPS & battery (${s.deviceHealth.batteryPercent}%) until marked safe.'
                      : 'Sends instant live GPS location, battery status & emergency alarm to parents.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 14),
                if (s.activeSos == null)
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      key: const Key('sos_trigger_btn'),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFFDC2626),
                      ),
                      onPressed: () => c.triggerSos(method: 'Panic Button'),
                      child: const Text(
                        'TRIGGER EMERGENCY SOS',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xFFDC2626),
                          ),
                          onPressed: () {
                            c.connectSosTwoWayCall();
                            showDialog<void>(
                              context: context,
                              builder: (_) => TwoWayCheckInDialog(
                                childName: s.childName,
                                isSosMode: true,
                                isChildDevice: true,
                              ),
                            );
                          },
                          icon: const Icon(Icons.videocam),
                          label: const Text('SOS Live Call'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white),
                        ),
                        onPressed: () => c.resolveSos(resolvedBy: 'Child'),
                        child: const Text('I\'m Safe Now'),
                      ),
                    ],
                  ),
              ],
            ),
          ),

          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => c.triggerSos(method: 'Shake-to-SOS'),
                  icon: const Icon(Icons.vibration),
                  label: const Text('Test Shake SOS'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: c.simulateFallImpactCheck,
                  icon: const Icon(Icons.sensors),
                  label: const Text('Test Fall Check'),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),
          // Digital Wellbeing status card (shows lock state while keeping SOS & Contacts open)
          Card(
            color: locked ? const Color(0xFFFFFBEB) : Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        locked ? Icons.lock_clock : Icons.timer_outlined,
                        color: locked
                            ? const Color(0xFFD97706)
                            : const Color(0xFF1D4ED8),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          locked
                              ? 'Focus / Bedtime Guardrail Active'
                              : 'Screen Time Remaining: $remainingMinutes min',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    locked
                        ? 'Entertainment apps are paused, but Emergency SOS & Trusted Contacts stay unlocked at all times.'
                        : 'Safe Browsing DNS: ${s.wellbeing.safeBrowsingDnsEnabled ? "ON" : "OFF"} • Daily Limit: ${s.wellbeing.dailyScreenTimeLimitMinutes} min',
                    style: const TextStyle(fontSize: 12.5, color: Colors.black54),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),
          const Text(
            'One-Tap Emergency & Trusted Contacts',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 8),
          ...s.trustedContacts.map(
            (contact) => Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: contact.isEmergencyService
                      ? const Color(0xFFFEE2E2)
                      : const Color(0xFFDBEAFE),
                  child: Icon(
                    contact.isEmergencyService ? Icons.emergency : Icons.call,
                    color: contact.isEmergencyService
                        ? const Color(0xFFDC2626)
                        : const Color(0xFF1D4ED8),
                  ),
                ),
                title: Text(contact.name,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('${contact.relation} • ${contact.phone}'),
                trailing: FilledButton.tonal(
                  onPressed: () async {
                    final launched = await c.dialTrustedContact(contact.phone);
                    if (!launched && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                              'Calling ${contact.name} (${contact.phone})'),
                        ),
                      );
                    }
                  },
                  child: const Text('Call'),
                ),
              ),
            ),
          ),

          const SizedBox(height: 14),
          const Text(
            'What Was Shared (Transparency Log)',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 6),
          ...s.auditLog.take(4).map(
                (entry) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.history, size: 18),
                  title: Text(entry.title),
                  subtitle: Text(
                    DateFormat('dd MMM, hh:mm a').format(entry.timestamp),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Future<void> _showChildParentSettingsDialog(
    BuildContext context,
    SafetyController c,
  ) async {
    final urlCtrl = TextEditingController(text: c.backendClient.baseUrl);
    var enabled = c.backendClient.syncEnabled;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('Parent Settings • Code ${c.state.familyCode}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: urlCtrl,
                decoration: const InputDecoration(
                  labelText: 'Sync Server URL',
                  border: OutlineInputBorder(),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Enable Live Sync'),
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
                c.configureBackend(url: urlCtrl.text, enabled: enabled);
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

class _PendingCheckInCard extends StatelessWidget {
  final CheckInRequest request;
  final TextEditingController noteController;
  final VoidCallback onConfirmSafe;
  final VoidCallback onJoinVideo;

  const _PendingCheckInCard({
    required this.request,
    required this.noteController,
    required this.onConfirmSafe,
    required this.onJoinVideo,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFFEFF6FF),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFF2563EB), width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.mark_chat_unread, color: Color(0xFF1D4ED8)),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Parent Safety Check-In Request',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E3A8A),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(request.message),
            const SizedBox(height: 10),
            TextField(
              controller: noteController,
              decoration: const InputDecoration(
                isDense: true,
                labelText: 'Optional note (e.g., Reached tuition safely)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onConfirmSafe,
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text('I\'m Safe'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: onJoinVideo,
                    icon: const Icon(Icons.videocam),
                    label: const Text('Video Check-In'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
