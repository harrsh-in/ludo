import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/main.dart';

void main() {
  testWidgets('app starts and shows its title', (tester) async {
    await tester.pumpWidget(const LudoApp());

    expect(find.text('Ludo'), findsOneWidget);
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).title, 'Ludo');
  });
}
