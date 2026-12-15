import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:massar/app/core/resource/theme_manager.dart';
import 'package:massar/app/core/widget/app_switch.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    required bool value,
    ValueChanged<bool>? onChanged,
    Brightness brightness = Brightness.light,
    TextDirection direction = TextDirection.ltr,
  }) =>
      tester.pumpWidget(MaterialApp(
        theme: getApplicationTheme(brightness: brightness),
        home: Directionality(
          textDirection: direction,
          child: Scaffold(
            body: Center(
              child: AppSwitch(
                value: value,
                onChanged: onChanged,
                semanticLabel: 'Dark mode',
              ),
            ),
          ),
        ),
      ));

  testWidgets('tapping flips the value', (tester) async {
    bool? changed;
    await pump(tester, value: false, onChanged: (v) => changed = v);
    await tester.tap(find.byType(AppSwitch));
    expect(changed, isTrue);
  });

  testWidgets('disabled does nothing', (tester) async {
    await pump(tester, value: true);
    await tester.tap(find.byType(AppSwitch));
    expect(tester.takeException(), isNull);
  });

  testWidgets('has a 48 dp touch target', (tester) async {
    await pump(tester, value: false, onChanged: (_) {});
    final size = tester.getSize(find.byType(AppSwitch));
    expect(size.height, greaterThanOrEqualTo(48));
    expect(size.width, greaterThanOrEqualTo(48));
  });

  testWidgets('announces itself as a toggled switch with its label',
      (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester, value: true, onChanged: (_) {});
    expect(
      tester.getSemantics(find.byType(AppSwitch)),
      matchesSemantics(
        label: 'Dark mode',
        hasToggledState: true,
        isToggled: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('dragging towards the end turns it on, also in Arabic (RTL)',
      (tester) async {
    for (final direction in TextDirection.values) {
      bool? changed;
      await pump(tester,
          value: false, onChanged: (v) => changed = v, direction: direction);
      await tester.timedDrag(
        find.byType(AppSwitch),
        Offset(direction == TextDirection.rtl ? -36 : 36, 0),
        const Duration(milliseconds: 100),
      );
      expect(changed, isTrue, reason: '$direction');
    }
  });

  testWidgets('renders in light and dark, on and off', (tester) async {
    for (final brightness in Brightness.values) {
      for (final value in [true, false]) {
        await pump(tester,
            value: value, onChanged: (_) {}, brightness: brightness);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    }
  });
}
