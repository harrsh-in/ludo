import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const LudoApp());
}

class LudoApp extends StatelessWidget {
  const LudoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Ludo',
      home: Scaffold(
        body: Center(child: Text('Ludo')),
      ),
    );
  }
}
