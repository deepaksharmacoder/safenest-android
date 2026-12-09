import 'package:flutter/material.dart';

import '../../models/safety_models.dart';
import '../../services/safety_controller.dart';

/// First-run setup flow enforcing transparent disclosure, mutual consent,
/// family pairing code, and Parent PIN protection.
class OnboardingScreen extends StatefulWidget {
  final SafetyController controller;

  const OnboardingScreen({super.key, required this.controller});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late AppRole _selectedRole;
  late final TextEditingController _childNameController;
  late final TextEditingController _familyCodeController;
  late final TextEditingController _pinController;
  late final TextEditingController _serverUrlController;
  bool _enableLiveSync = false;
  bool _consentAccepted = false;

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.controller.lockedRole ?? AppRole.parent;
    _childNameController =
        TextEditingController(text: widget.controller.state.childName);
    _familyCodeController =
        TextEditingController(text: widget.controller.state.familyCode);
    _pinController =
        TextEditingController(text: widget.controller.state.parentPin);
    _serverUrlController =
        TextEditingController(text: widget.controller.backendClient.baseUrl);
    _enableLiveSync = widget.controller.backendClient.syncEnabled;
  }

  @override
  void dispose() {
    _childNameController.dispose();
    _familyCodeController.dispose();
    _pinController.dispose();
    _serverUrlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDBEAFE),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.shield_rounded,
                          size: 34,
                          color: Color(0xFF1D4ED8),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'SafeNest Family Guard',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const Text(
                              'Transparent Child Safety & Parental Supervision',
                              style: TextStyle(color: Colors.black54),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (widget.controller.lockedRole == null) ...[
                    const Text(
                      '1. Select Device Role',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _RoleCard(
                            icon: Icons.admin_panel_settings,
                            title: 'Parent Device',
                            subtitle:
                                'Monitor location, zones, SOS & screen time',
                            selected: _selectedRole == AppRole.parent,
                            onTap: () =>
                                setState(() => _selectedRole = AppRole.parent),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _RoleCard(
                            icon: Icons.child_care,
                            title: 'Child Device',
                            subtitle:
                                'SOS panic button, safe check-ins & guardrails',
                            selected: _selectedRole == AppRole.child,
                            onTap: () =>
                                setState(() => _selectedRole = AppRole.child),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _selectedRole == AppRole.parent
                                ? Icons.admin_panel_settings
                                : Icons.child_care,
                            color: const Color(0xFF1D4ED8),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _selectedRole == AppRole.parent
                                  ? 'SafeNest Parent App Setup'
                                  : 'SafeNest Child App Setup',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1E3A8A),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  const Text(
                    'Family Pairing Details',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _childNameController,
                    decoration: const InputDecoration(
                      labelText: 'Child Profile Name',
                      prefixIcon: Icon(Icons.person_outline),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _familyCodeController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: '6-Digit Family Pairing Code',
                            prefixIcon: Icon(Icons.qr_code),
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 120,
                        child: TextField(
                          controller: _pinController,
                          obscureText: true,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Parent PIN',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: const Text(
                      'Multi-Device Sync Server (Optional)',
                      style:
                          TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                    ),
                    children: [
                      TextField(
                        controller: _serverUrlController,
                        decoration: const InputDecoration(
                          labelText: 'Sync Server URL (e.g. https://...)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Connect two phones over server'),
                        value: _enableLiveSync,
                        onChanged: (v) => setState(() => _enableLiveSync = v),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Material(
                    color: const Color(0xFFF0FDF4),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: Color(0xFFBBF7D0)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.verified_user,
                                  color: Color(0xFF15803D), size: 20),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Transparency & Consent Disclosure',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF166534),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            '• Child device always shows a visible notification when GPS & safety guardrails are active.\n'
                            '• SOS & Check-In audio/video calls are always visible with clear OS indicators—never hidden.\n'
                            '• Both parent and child can view the shared safety activity log.',
                            style: TextStyle(fontSize: 12.5, height: 1.45),
                          ),
                          const SizedBox(height: 6),
                          CheckboxListTile(
                            key: const Key('consent_checkbox'),
                            contentPadding: EdgeInsets.zero,
                            value: _consentAccepted,
                            onChanged: (v) =>
                                setState(() => _consentAccepted = v ?? false),
                            title: const Text(
                              'I confirm this app is used transparently for family child safety with consent.',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton.icon(
                      key: const Key('activate_btn'),
                      onPressed: _consentAccepted
                          ? () => widget.controller.completeOnboarding(
                                role: _selectedRole,
                                childName: _childNameController.text,
                                familyCode: _familyCodeController.text,
                                parentPin: _pinController.text,
                                consentAccepted: true,
                                serverUrl: _serverUrlController.text,
                                enableSync: _enableLiveSync,
                              )
                          : null,
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text(
                        'Activate SafeNest Protection',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _RoleCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor =
        selected ? const Color(0xFF1D4ED8) : Colors.grey.shade300;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFEFF6FF) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor, width: selected ? 2 : 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              size: 28,
              color: selected ? const Color(0xFF1D4ED8) : Colors.black54,
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }
}
