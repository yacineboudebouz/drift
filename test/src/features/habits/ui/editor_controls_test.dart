import 'package:drift_app/src/features/habits/ui/widgets/editor_controls.dart';
import 'package:drift_app/src/shared/design/design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The editor's building blocks under the reference styling: pills that
/// select, a stepper that steps, day cells that toggle.
void main() {
  Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );

  testWidgets('choice chips report the tapped option', (
    WidgetTester tester,
  ) async {
    int? picked;
    await pump(
      tester,
      ChoiceChips(
        options: const <String>['Build', 'Quit'],
        selectedIndex: 0,
        onSelected: (int index) => picked = index,
      ),
    );

    await tester.tap(find.text('Quit'));
    expect(picked, 1);
  });

  testWidgets('the labelled stepper steps its value', (
    WidgetTester tester,
  ) async {
    int? next;
    await pump(
      tester,
      NumberStepper(
        value: 3,
        label: 'Each tap adds',
        max: 100,
        onChanged: (int value) => next = value,
      ),
    );

    expect(find.text('Each tap adds'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);

    await tester.tap(find.byIcon(AppIcons.add));
    expect(next, 4);

    await tester.tap(find.byIcon(AppIcons.minus));
    expect(next, 2);
  });

  testWidgets('day grid cells toggle their value', (
    WidgetTester tester,
  ) async {
    int? toggled;
    await pump(
      tester,
      DayGridPicker(
        values: const <int>[1, 2, 3, 4, 5, 6, 7],
        labels: const <String>['M', 'T', 'W', 'T', 'F', 'S', 'S'],
        selected: const <int>{5},
        onToggle: (int value) => toggled = value,
      ),
    );

    await tester.tap(find.text('M'));
    expect(toggled, 1);
  });
}
