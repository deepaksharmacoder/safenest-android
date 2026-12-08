import 'package:flutter/material.dart';

import 'models/safety_models.dart';
import 'screens/child/child_home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/parent/parent_home_screen.dart';
import 'services/safety_controller.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = SafetyController();
  await controller.initialize();
  runApp(SafeNestApp(controller: controller));
}

/// Root SafeNest Parental Control & Child Safety application.
class SafeNestApp extends StatelessWidget {
  final SafetyController controller;

  const SafeNestApp({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final state = controller.state;
        Widget home;
        if (!state.consentAccepted || state.role == AppRole.unconfigured) {
          home = OnboardingScreen(controller: controller);
        } else if (state.role == AppRole.parent) {
          home = ParentHomeScreen(controller: controller);
        } else {
          home = ChildHomeScreen(controller: controller);
        }

        return MaterialApp(
          title: 'SafeNest Child Safety',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF1D4ED8),
              brightness: Brightness.light,
            ),
            useMaterial3: true,
            scaffoldBackgroundColor: const Color(0xFFF8FAFC),
          ),
          home: home,
        );
      },
    );
  }
}
