import 'package:flutter/material.dart';

import '../../models/safety_models.dart';
import '../../services/safety_controller.dart';
import 'parent_alerts_tab.dart';
import 'parent_live_map_tab.dart';
import 'parent_wellbeing_tab.dart';
import 'parent_zones_tab.dart';

/// Main Parent Dashboard shell with 4 safety tabs and quick mode switching.
class ParentHomeScreen extends StatefulWidget {
  final SafetyController controller;

  const ParentHomeScreen({super.key, required this.controller});

  @override
  State<ParentHomeScreen> createState() => _ParentHomeScreenState();
}

class _ParentHomeScreenState extends State<ParentHomeScreen> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final s = widget.controller.state;
    final pages = [
      ParentLiveMapTab(controller: widget.controller),
      ParentZonesTab(controller: widget.controller),
      ParentWellbeingTab(controller: widget.controller),
      ParentAlertsTab(controller: widget.controller),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'SafeNest Parent • ${s.childName}',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            Text(
              'Pairing Code: ${s.familyCode}',
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ],
        ),
        actions: [
          if (widget.controller.lockedRole == null)
            TextButton.icon(
              onPressed: () => widget.controller
                  .switchRole(AppRole.child, requirePin: false),
              icon: const Icon(Icons.child_care, size: 18),
              label: const Text('Child View'),
            ),
        ],
      ),
      body: pages[_tabIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.location_on_outlined),
            selectedIcon: Icon(Icons.location_on),
            label: 'Live Map',
          ),
          const NavigationDestination(
            icon: Icon(Icons.radar_outlined),
            selectedIcon: Icon(Icons.radar),
            label: 'Zones',
          ),
          const NavigationDestination(
            icon: Icon(Icons.timer_outlined),
            selectedIcon: Icon(Icons.timer),
            label: 'Wellbeing',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: s.activeSos != null,
              label: const Text('!'),
              child: const Icon(Icons.notifications_outlined),
            ),
            selectedIcon: const Icon(Icons.notifications),
            label: 'Alerts',
          ),
        ],
      ),
    );
  }
}
