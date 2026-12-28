import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_harness.dart';

void main() {
  setUp(() => useStorage(savedName));

  testWidgets('fits a phone with no scrolling', (tester) async {
    await startApp(tester);
    expectNoScroll(tester);
  });

  testWidgets('the name can be changed', (tester) async {
    await startApp(tester);
    await tap(tester, find.text('Harsh'));
    await tester.enterText(find.byType(TextField), 'Asha');
    await tester.pump();
    await tap(tester, find.text('Save name'));

    expect(find.text('Asha'), findsOneWidget);
    expect(await SharedPreferencesAsync().getString('player_name'), 'Asha');
  });

  testWidgets('vibration can be turned off and stays off', (tester) async {
    final vibrations = recordVibrations(tester);
    await startApp(tester);
    await tap(tester, find.byTooltip('Turn vibration off'));
    vibrations.clear();
    await tap(tester, find.byTooltip('How to play'));
    expect(find.text('How to play'), findsOneWidget);
    expect(vibrations, isEmpty);

    await tester.pumpWidget(const SizedBox());
    await startApp(tester);
    await tap(tester, find.byTooltip('Turn vibration on'));
    expect(vibrations, hasLength(1));
  });
}
