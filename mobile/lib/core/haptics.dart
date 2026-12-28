import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _key = 'haptic_feedback';

// Kept outside the provider, so a tap needs no `ref` to know it.
var _isOn = true;

Future<void> loadHaptics() async {
  try {
    _isOn = await SharedPreferencesAsync().getBool(_key) ?? true;
  } on Exception {
    // Runs before the first frame, so settings that cannot be read must not keep the app from opening.
    _isOn = true;
  }
}

// One light vibration for every tap. Android leaves it out when the phone has touch feedback off.
void haptic() {
  if (_isOn) HapticFeedback.selectionClick();
}

// [tap] with a vibration, for the buttons of Material. Null stays null, so a disabled button stays disabled. Our own tap areas use `Tappable`.
VoidCallback? withHaptic(VoidCallback? tap) => tap == null
    ? null
    : () {
        haptic();
        tap();
      };

class HapticsNotifier extends Notifier<bool> {
  @override
  bool build() => _isOn;

  Future<void> turn({required bool isOn}) async {
    await SharedPreferencesAsync().setBool(_key, isOn);
    state = _isOn = isOn;
    // The tap itself came while it was off, so this one shows what was turned on.
    haptic();
  }
}

final hapticsProvider = NotifierProvider<HapticsNotifier, bool>(
  HapticsNotifier.new,
);
