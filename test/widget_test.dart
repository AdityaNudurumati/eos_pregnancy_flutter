// Bonus: widget test for form validation.
//
// The screen depends on a signed-in user only after submit() succeeds, so we
// can test validation (which runs entirely client-side, before any Firebase
// call) without the emulator.

import 'package:eos_pregnancy/features/pregnancy/pregnancy_checkin_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _tapSubmit(WidgetTester tester) async {
  final submit = find.text('Submit');
  await tester.ensureVisible(submit);
  await tester.tap(submit);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows validation errors when submitting an empty form',
      (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: PregnancyCheckInScreen()),
      ),
    );

    await _tapSubmit(tester);

    // Each required field surfaces a friendly message; submit does not silently
    // do nothing.
    expect(find.text('Pregnancy week is required.'), findsOneWidget);
    expect(find.text('Please select at least one symptom.'), findsOneWidget);
    expect(find.text('Severity is required.'), findsOneWidget);
  });

  testWidgets('clears the symptom error once a symptom is selected',
      (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: PregnancyCheckInScreen()),
      ),
    );

    await _tapSubmit(tester);
    expect(find.text('Please select at least one symptom.'), findsOneWidget);

    // Select a symptom -> the inline error disappears.
    final nausea = find.widgetWithText(FilterChip, 'Nausea');
    await tester.ensureVisible(nausea);
    await tester.tap(nausea);
    await tester.pumpAndSettle();
    expect(find.text('Please select at least one symptom.'), findsNothing);
  });
}
