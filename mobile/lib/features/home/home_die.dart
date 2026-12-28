import 'package:ludo/core/layout.dart';
import 'package:ludo/engine/secure_rng.dart';
import 'package:ludo/features/game/die_view.dart';
import 'package:material_ui/material_ui.dart';

// The die on the mark of Home, thrown once as the screen opens.
class HomeDie extends StatefulWidget {
  const HomeDie({super.key});

  @override
  State<HomeDie> createState() => _HomeDieState();
}

class _HomeDieState extends State<HomeDie> {
  int? _value;
  Duration? _rollTime;

  @override
  void initState() {
    super.initState();
    // The die is thrown on a change, so it rests for one frame first.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _value = SecureGameRng.rollDice();
        _rollTime = SecureGameRng.delay(rollTime);
      });
    });
  }

  @override
  Widget build(BuildContext context) =>
      DieView(value: _value, rollTime: _rollTime, size: dieSize, angled: true);
}
