import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_soloud/flutter_soloud.dart';
import 'package:ludo/core/saved_switch.dart';

// The sounds of the game. Each is a file in assets/sounds with the same name. tool/make_sounds.dart writes all but the roll, which is a recording.
enum Sound { roll, move, cut, home }

// The sounds on the speaker. When that fails, the game is silent.
class SoundPlayer {
  // Tests have no speaker.
  // coverage:ignore-start
  final _clips = <Sound, AudioSource>{};

  Future<void> load() async {
    try {
      await SoLoud.instance.init();
      for (final sound in Sound.values) {
        _clips[sound] = await SoLoud.instance.loadAsset(
          'assets/sounds/${sound.name}.wav',
        );
      }
    } catch (_) {
      // Errors of the native library too: a game without sound is better than no game.
    }
  }

  void play(Sound sound) {
    if (_clips[sound] case final clip?) SoLoud.instance.play(clip);
  }

  // coverage:ignore-end
}

// Only tests replace it.
var soundPlayer = SoundPlayer();

final soundSwitch = SavedSwitch('sound');

void playSound(Sound sound) {
  if (soundSwitch.isOn) soundPlayer.play(sound);
}

final soundProvider = NotifierProvider<SwitchNotifier, bool>(
  () => SwitchNotifier(soundSwitch, () => playSound(Sound.move)),
);
