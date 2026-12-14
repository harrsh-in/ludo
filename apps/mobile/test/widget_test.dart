import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/board/board_view.dart';
import 'package:ludo/main.dart';

void main() {
  testWidgets('app starts on the match preview with the board in its card', (tester) async {
    await tester.pumpWidget(const LudoApp());

    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).title, 'Ludo');
    expect(find.text('Your turn to roll'), findsOneWidget);
    expect(find.descendant(of: find.byType(BoardCard), matching: find.byType(LudoBoard)), findsOneWidget);
    // Stop the countdown ticker.
    await tester.pumpWidget(const SizedBox());
  });
}
