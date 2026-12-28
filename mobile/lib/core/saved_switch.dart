import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// An on/off choice of the player, on until turned off. It is kept outside the provider, so a tap or a sound needs no `ref` to know it.
class SavedSwitch {
  SavedSwitch(this._key);

  final String _key;
  var isOn = true;

  Future<void> load() async {
    try {
      isOn = await SharedPreferencesAsync().getBool(_key) ?? true;
    } on Exception {
      // Runs before the first frame, so settings that cannot be read must not keep the app from opening.
      isOn = true;
    }
  }

  Future<void> save({required bool isOn}) async {
    await SharedPreferencesAsync().setBool(_key, isOn);
    this.isOn = isOn;
  }
}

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
