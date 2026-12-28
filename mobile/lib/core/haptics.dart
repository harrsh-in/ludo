import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/core/saved_switch.dart';
import 'package:ludo/core/switch_notifier.dart';

final hapticsSwitch = SavedSwitch('haptic_feedback');

// One light vibration for every tap. Android leaves it out when the phone has touch feedback off.
void haptic() {
  if (hapticsSwitch.isOn) HapticFeedback.selectionClick();
}

// [tap] with a vibration, for the buttons of Material. Null stays null, so a disabled button stays disabled. Our own tap areas use `Tappable`.
VoidCallback? withHaptic(VoidCallback? tap) => tap == null
    ? null
    : () {
        haptic();
        tap();
      };

final hapticsProvider = NotifierProvider<SwitchNotifier, bool>(
  () => SwitchNotifier(hapticsSwitch, haptic),
);
