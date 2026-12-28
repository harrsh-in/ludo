import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/core/saved_switch.dart';

// [SavedSwitch] for a screen.
class SwitchNotifier extends Notifier<bool> {
  SwitchNotifier(this._saved, this._onTurned);

  final SavedSwitch _saved;
  final void Function() _onTurned;

  @override
  bool build() => _saved.isOn;

  Future<void> turn({required bool isOn}) async {
    await _saved.save(isOn: isOn);
    state = isOn;
    // The tap itself came while it was off, so this shows what was turned on.
    _onTurned();
  }
}
