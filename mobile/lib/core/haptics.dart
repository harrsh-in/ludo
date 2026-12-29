import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/core/saved_switch.dart';
import 'package:ludo/core/switch_notifier.dart';

final hapticsSwitch = SavedSwitch('haptic_feedback');

// One light vibration for every tap. Android leaves it out when the phone has touch feedback off.
void haptic() {
  if (hapticsSwitch.isOn) HapticFeedback.selectionClick();
}

final hapticsProvider = NotifierProvider<SwitchNotifier, bool>(
  () => SwitchNotifier(hapticsSwitch, haptic),
);
