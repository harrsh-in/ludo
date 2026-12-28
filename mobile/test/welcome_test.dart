import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/core/player_name.dart';
import 'package:ludo/core/save_or_tell.dart';
import 'package:ludo/features/game/die_view.dart';
import 'package:ludo/features/home/home_screen.dart';
import 'package:ludo/features/welcome/welcome_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'app_harness.dart';
import 'failing_storage.dart';

void main() {
  Future<void> submit(WidgetTester tester, String name) async {
    await tester.enterText(find.byType(TextField), name);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
  }

  bool canSave(WidgetTester tester) =>
      tester.widget<FilledButton>(find.byType(FilledButton)).enabled;

  testWidgets('the first start asks for a name and keeps it', (tester) async {
    useStorage();
    await startApp(tester);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(tester.widget<DieView>(find.byType(DieView)).angled, isTrue);

    await submit(tester, '   ');
    expect(canSave(tester), isFalse);
    expect(find.byType(WelcomeScreen), findsOneWidget);

    await tester.enterText(find.byType(TextField), ' Kabir ');
    await tester.pump();
    await tap(tester, find.text('Save name'));
    expect(find.text('Kabir'), findsOneWidget);

    // A later start goes straight to Home.
    await tester.pumpWidget(const SizedBox());
    await startApp(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Kabir'), findsOneWidget);
  });

  testWidgets('the name of Play Games fills the field, to keep or change', (
    tester,
  ) async {
    useStorage();
    await startApp(tester, playGamesName: Future.value('Kiara Rohan Navya'));
    // Cut to the longest name there is.
    await tap(tester, find.text('Save name'));
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Kiara Rohan Na'), findsOneWidget);
  });

  testWidgets('a name of Play Games that comes late leaves a typed one', (
    tester,
  ) async {
    final answer = Completer<String?>();
    useStorage();
    await startApp(tester, playGamesName: answer.future);
    await tester.enterText(find.byType(TextField), 'Kabir');

    answer.complete('Rohan');
    await tester.pumpAndSettle();

    expect(find.text('Kabir'), findsOneWidget);
    expect(find.text('Rohan'), findsNothing);
  });

  testWidgets('a name is kept to what the server takes', (tester) async {
    // One letter to a person, and 11 characters to the server.
    const family = '\u{1F468}\u200D\u{1F469}\u200D\u{1F467}\u200D\u{1F466}';
    useStorage();
    await startApp(tester);

    await submit(tester, 'Ka\tbir${family * 14}');

    expect(await readPlayerName(), 'Kabir${family * 8}');
  });

  testWidgets('storage that fails keeps the app open and says so', (
    tester,
  ) async {
    useFailingStorage();
    await startApp(tester);

    await submit(tester, 'Kabir');
    expect(find.text(saveFailedMessage), findsOneWidget);
    expect(find.byType(WelcomeScreen), findsOneWidget);
  });
}
