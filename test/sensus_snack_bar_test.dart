import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sensus/services/snack_bar_settings.dart';
import 'package:sensus/widgets/common/sensus_snack_bar.dart';

void main() {
  tearDown(() {
    SnackBarSettings.autoDismiss.value = false;
    SnackBarSettings.durationSeconds.value =
        SnackBarSettings.defaultDurationSeconds;
  });

  test('keeps native persist behavior when auto dismiss is off', () {
    final withAction = SensusSnackBar(
      content: const Text('Message'),
      action: SnackBarAction(label: 'Undo', onPressed: () {}),
    );
    final withoutAction = SensusSnackBar(content: const Text('Message'));

    expect(withAction.persist, true);
    expect(withAction.duration, const Duration(seconds: 4));
    expect(withoutAction.persist, false);
  });

  test('explicit persist false is preserved when auto dismiss is off', () {
    final bar = SensusSnackBar(content: const Text('Message'), persist: false);

    expect(bar.persist, false);
  });

  test('auto dismiss overrides persist and duration', () {
    SnackBarSettings.autoDismiss.value = true;
    SnackBarSettings.durationSeconds.value = 7;

    final bar = SensusSnackBar(
      content: const Text('Message'),
      action: SnackBarAction(label: 'Undo', onPressed: () {}),
    );

    expect(bar.persist, false);
    expect(bar.duration, const Duration(seconds: 7));
  });

  testWidgets('auto dismiss hides a snackbar after the configured duration', (
    tester,
  ) async {
    SnackBarSettings.autoDismiss.value = true;
    SnackBarSettings.durationSeconds.value = 2;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => ScaffoldMessenger.of(context)
                  .showSnackBar(SensusSnackBar(content: const Text('Message'))),
              child: const Text('Show'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Show'));
    await tester.pumpAndSettle();
    expect(find.text('Message'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Message'), findsNothing);
  });
}
