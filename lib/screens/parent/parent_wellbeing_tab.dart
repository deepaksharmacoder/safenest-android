import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../models/safety_models.dart';
import '../../services/safety_controller.dart';

/// Parent Digital Wellbeing, Screen Time, Bedtime Lock, Safe Browsing DNS,
/// App Guardrails, and Approved Emergency Contacts tab.
class ParentWellbeingTab extends StatelessWidget {
  final SafetyController controller;

  const ParentWellbeingTab({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final s = controller.state;
    final wb = s.wellbeing;
    final used = controller.totalMinutesUsedToday;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Daily Screen-Time Budget',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    Text(
                      '$used / ${wb.dailyScreenTimeLimitMinutes} min',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: controller.isScreenTimeExceeded
                            ? Colors.red
                            : const Color(0xFF1D4ED8),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: (used / wb.dailyScreenTimeLimitMinutes).clamp(0.0, 1.0),
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(8),
                ),
                Slider(
                  value: wb.dailyScreenTimeLimitMinutes.toDouble(),
                  min: 30,
                  max: 300,
                  divisions: 18,
                  label: '${wb.dailyScreenTimeLimitMinutes} min',
                  onChanged: (v) => controller.updateWellbeing(
                    wb.copyWith(dailyScreenTimeLimitMinutes: v.round()),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Card(
          child: Column(
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.school_outlined),
                title: const Text('Study Mode Focus Lock'),
                subtitle: const Text(
                  'Pauses distracting apps on child device; SOS & Parent Calls stay unlocked.',
                ),
                value: wb.studyModeActive,
                onChanged: (v) => controller.updateWellbeing(
                  wb.copyWith(studyModeActive: v),
                ),
              ),
              const Divider(height: 1),
              SwitchListTile(
                secondary: const Icon(Icons.bedtime_outlined),
                title: const Text('Bedtime Schedule Lock'),
                subtitle: Text(
                  'Active ${wb.bedtimeStartHour}:00 to 0${wb.bedtimeEndHour}:00 daily',
                ),
                value: wb.bedtimeEnabled,
                onChanged: (v) => controller.updateWellbeing(
                  wb.copyWith(bedtimeEnabled: v),
                ),
              ),
              const Divider(height: 1),
              SwitchListTile(
                secondary: const Icon(Icons.public_outlined),
                title: const Text('Safe Browsing Family DNS Filter'),
                subtitle: const Text(
                  'Blocks adult, phishing & malware domains via Safe DNS.',
                ),
                value: wb.safeBrowsingDnsEnabled,
                onChanged: (v) => controller.updateWellbeing(
                  wb.copyWith(safeBrowsingDnsEnabled: v),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'App Usage & Per-App Guardrails',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 8),
        ...s.appUsage.map(
          (app) => Card(
            child: SwitchListTile(
              title: Text(app.appName),
              subtitle: Text(
                '${app.category} • ${app.minutesUsedToday}m used / ${app.dailyLimitMinutes}m limit',
              ),
              value: !app.isBlocked,
              secondary: Icon(
                app.isBlocked ? Icons.block : Icons.apps,
                color: app.isBlocked ? Colors.red : const Color(0xFF1D4ED8),
              ),
              onChanged: (allowed) =>
                  controller.toggleAppBlocked(app.packageId, !allowed),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Approved Emergency Contacts',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ),
            TextButton.icon(
              onPressed: () => _showAddContactDialog(context),
              icon: const Icon(Icons.person_add_alt),
              label: const Text('Add Contact'),
            ),
          ],
        ),
        ...s.trustedContacts.map(
          (c) => ListTile(
            leading: CircleAvatar(
              backgroundColor: c.isEmergencyService
                  ? const Color(0xFFFEE2E2)
                  : const Color(0xFFDBEAFE),
              child: Icon(
                c.isEmergencyService ? Icons.local_hospital : Icons.phone,
                color: c.isEmergencyService
                    ? const Color(0xFFDC2626)
                    : const Color(0xFF1D4ED8),
              ),
            ),
            title: Text(c.name),
            subtitle: Text('${c.relation} • ${c.phone}'),
          ),
        ),
      ],
    );
  }

  Future<void> _showAddContactDialog(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final relationCtrl = TextEditingController(text: 'Guardian');
    final phoneCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Trusted Contact'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            TextField(
              controller: relationCtrl,
              decoration: const InputDecoration(labelText: 'Relation'),
            ),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Phone Number'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (nameCtrl.text.trim().isEmpty ||
                  phoneCtrl.text.trim().isEmpty) {
                return;
              }
              controller.addTrustedContact(
                TrustedContact(
                  id: const Uuid().v4(),
                  name: nameCtrl.text.trim(),
                  relation: relationCtrl.text.trim(),
                  phone: phoneCtrl.text.trim(),
                ),
              );
              Navigator.of(ctx).pop();
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}
