import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_soloud/flutter_soloud.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/saved_switch.dart';
import 'package:ludo/core/switch_notifier.dart';

// The sounds of the game. Each is a file in assets/sounds with the same name. tool/make_sounds.dart writes all but the roll, which is a recording. The music there is not one of them: it loops.
enum Sound { roll, move, cut, home }

// The sounds on the speaker. When that fails, the game is silent.
class SoundPlayer {
  // Tests have no speaker.
  // coverage:ignore-start
  final _clips = <Sound, AudioSource>{};
  SoundHandle? _music;
  var _isMusicOn = false;

  Future<void> load() async {
    try {
      // Half the default buffer of 2048, so a sound is heard about 23 ms sooner. Smaller can crackle on a slow phone.
      await SoLoud.instance.init(bufferSize: 1024);
      // A speaker that is off takes a moment to start, so a sound comes late. It stays on while the app is in sight.
      SoLoud.instance.setAudioDeviceIdleTimeout(null);
      AppLifecycleListener(
        onHide: () => SoLoud.instance.setAudioDeviceIdleTimeout(Duration.zero),
        onShow: () => SoLoud.instance.setAudioDeviceIdleTimeout(null),
      );
      for (final sound in Sound.values) {
        _clips[sound] = await SoLoud.instance.loadAsset(
          'assets/sounds/${sound.name}.wav',
        );
      }
      final music = SoLoud.instance.play(
        await SoLoud.instance.loadAsset('assets/sounds/music.wav'),
        volume: 0.5,
        looping: true,
        paused: true,
      );
      // Other sounds must never push it out to make room.
      SoLoud.instance.setProtectVoice(music, true);
      _music = music;
      // It may have been asked for while the files were loading.
      playMusic(isOn: _isMusicOn);
    } catch (_) {
      // Errors of the native library too: a game without sound is better than no game.
    }
  }

  // With a [length] the sound plays faster or slower, so it ends with what it goes with.
  void play(Sound sound, {Duration? length}) {
    if (_clips[sound] case final clip?) {
      SoLoud.instance.play(
        clip,
        scale: length == null
            ? 1
            : SoLoud.instance.getLength(clip).inMicroseconds /
                  length.inMicroseconds,
      );
    }
  }

  // Paused, not stopped, so it goes on from where it was.
  void playMusic({required bool isOn}) {
    _isMusicOn = isOn;
    if (_music case final music?) {
      SoLoud.instance.setPause(music, !isOn, fade: musicFade);
    }
  }

  // coverage:ignore-end
}

// Only tests replace it.
var soundPlayer = SoundPlayer();

final soundSwitch = SavedSwitch('sound');

void playSound(Sound sound, {Duration? length}) {
  if (soundSwitch.isOn) soundPlayer.play(sound, length: length);
}

final soundProvider = NotifierProvider<SwitchNotifier, bool>(
  () => SwitchNotifier(soundSwitch, () => playSound(Sound.move)),
);
