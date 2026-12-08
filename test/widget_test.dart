import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safenest_parental_control/main.dart';
import 'package:safenest_parental_control/models/safety_models.dart';
import 'package:safenest_parental_control/services/safety_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Onboarding requires explicit consent and navigates to Parent Dashboard',
      (WidgetTester tester) async {
    final controller = SafetyController();
    await tester.pumpWidget(SafeNestApp(controller: controller));

    expect(find.text('SafeNest Family Guard'), findsOneWidget);
    expect(find.text('Transparency & Consent Disclosure'), findsOneWidget);

    // Button disabled until explicit consent is checked
    final activateBtn = find.widgetWithText(
        FilledButton, 'Activate SafeNest Protection');
    expect(tester.widget<FilledButton>(activateBtn).onPressed, isNull);

    await tester.ensureVisible(find.byType(CheckboxListTile));
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();

    await tester.ensureVisible(activateBtn);
    await tester.tap(activateBtn);
    await tester.pumpAndSettle();

    expect(find.textContaining('SafeNest Parent'), findsOneWidget);
    expect(find.textContaining('Live Location'), findsOneWidget);
  });

  testWidgets('Child Mode triggers visible SOS and requires PIN to return to Parent Mode',
      (WidgetTester tester) async {
    final controller = SafetyController();
    await controller.completeOnboarding(
      role: AppRole.child,
      childName: 'Aarav',
      familyCode: '482910',
      parentPin: '1234',
      consentAccepted: true,
    );

    await tester.pumpWidget(SafeNestApp(controller: controller));
    await tester.pumpAndSettle();

    // Persistent transparency banner visible on child device
    expect(
      find.text('Protection Notification Active (Visible)'),
      findsOneWidget,
    );

    // Trigger Emergency SOS
    await tester.tap(find.text('TRIGGER EMERGENCY SOS'));
    await tester.pumpAndSettle();

    expect(find.text('SOS ALERT ACTIVE — PARENTS NOTIFIED'), findsOneWidget);

    // Switching back to Parent Mode prompts for PIN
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
