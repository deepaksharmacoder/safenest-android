import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safenest_parental_control/main.dart';
import 'package:safenest_parental_control/models/safety_models.dart';
import 'package:safenest_parental_control/services/device_telemetry_service.dart';
import 'package:safenest_parental_control/services/safety_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
      'Onboarding requires explicit consent and navigates to Parent Dashboard',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    final controller = SafetyController(
      telemetryService: DeviceTelemetryService(enabled: false),
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(SafeNestApp(controller: controller));

    expect(find.text('SafeNest Family Guard'), findsOneWidget);
    expect(find.text('Transparency & Consent Disclosure'), findsOneWidget);

    final activateBtn = find.byKey(const Key('activate_btn'));
    expect(tester.widget<ButtonStyleButton>(activateBtn).onPressed, isNull);

    final consentCheckbox = find.byKey(const Key('consent_checkbox'));
    await tester.ensureVisible(consentCheckbox);
    await tester.tap(consentCheckbox);
    await tester.pumpAndSettle();

    expect(tester.widget<ButtonStyleButton>(activateBtn).onPressed, isNotNull);

    await tester.ensureVisible(activateBtn);
    await tester.tap(activateBtn);
    await tester.pumpAndSettle();

    expect(find.textContaining('SafeNest Parent'), findsOneWidget);
    expect(find.textContaining('Live Location'), findsOneWidget);
  });

  testWidgets(
      'Child Mode triggers visible SOS and requires PIN to return to Parent Mode',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    final controller = SafetyController(
      telemetryService: DeviceTelemetryService(enabled: false),
    );
    addTearDown(controller.dispose);

    await tester.runAsync(() async {
      await controller.completeOnboarding(
        role: AppRole.child,
        childName: 'Aarav',
        familyCode: '482910',
        parentPin: '1234',
        consentAccepted: true,
      );
    });

    await tester.pumpWidget(SafeNestApp(controller: controller));
    await tester.pumpAndSettle();

    expect(
      find.text('Protection Notification Active (Visible)'),
      findsOneWidget,
    );

    final sosBtn = find.byKey(const Key('sos_trigger_btn'));
    await tester.ensureVisible(sosBtn);
    await tester.tap(sosBtn);
    await tester.pumpAndSettle();

    expect(find.text('SOS ALERT ACTIVE — PARENTS NOTIFIED'), findsOneWidget);

    await tester.tap(find.text('Parent Mode'));
    await tester.pumpAndSettle();
    expect(find.text('Parent PIN Required'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, '1234');
    await tester.tap(find.text('Verify'));
    await tester.pumpAndSettle();

    expect(find.textContaining('SafeNest Parent'), findsOneWidget);
    expect(find.textContaining('ACTIVE SOS ALERT'), findsOneWidget);
  });
}
