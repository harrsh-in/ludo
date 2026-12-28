import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/core/haptics.dart';
import 'package:ludo/core/save_or_tell.dart';
import 'package:ludo/core/widgets/haptic_icon_button.dart';
import 'package:material_ui/material_ui.dart';

// The Sound / Haptics switch. It names only vibration until the app has sounds.
class VibrationButton extends ConsumerWidget {
  const VibrationButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef widgetRef) {
    final isOn = widgetRef.watch(hapticsProvider);
    return HapticIconButton(
      icon: isOn ? Icons.vibration : Icons.mobile_off,
      tooltip: isOn ? 'Turn vibration off' : 'Turn vibration on',
      onPressed: () => saveOrTell(
        ScaffoldMessenger.of(context),
        () => widgetRef.read(hapticsProvider.notifier).turn(isOn: !isOn),
      ),
    );
  }
}
