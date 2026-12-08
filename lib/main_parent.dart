import 'package:flutter/material.dart';

import 'main.dart';
import 'models/safety_models.dart';
import 'services/safety_controller.dart';

/// Dedicated entrypoint for the SafeNest Parent Android APK (`parent` flavor).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = SafetyController(lockedRole: AppRole.parent);
  await controller.initialize();
  runApp(SafeNestApp(controller: controller));
}
