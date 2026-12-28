// Writes the sounds of the game into assets/sounds. All of them are our own, made from waves and noise. Run from mobile/: dart run tool/make_sounds.dart
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const _rate = 22050;
// Seeded, so every run writes the same files. The game's own randomness is SecureGameRng.
final _noise = Random(1);

// A part of a sound: [wave] from [start] for [length] seconds, fading out by [fade].
typedef _Note = ({
  double start,
  double length,
  double fade,
  double volume,
  double Function(double time) wave,
});

double _tone(double pitch, double time) => sin(2 * pi * pitch * time);

// A knock of wood or of the die: a tone with its octave.
_Note _knock(
  double start,
  double pitch, {
  double volume = 0.6,
  double noise = 0,
}) => (
  start: start,
  length: 0.09,
  fade: 0.018,
  volume: volume,
  wave: (time) =>
      (1 - noise) * (_tone(pitch, time) + 0.4 * _tone(2 * pitch, time)) / 1.4 +
      noise * (2 * _noise.nextDouble() - 1),
);

_Note _bell(double start, double pitch, double length) => (
  start: start,
  length: length,
  fade: length / 3,
  volume: 0.45,
  wave: (time) => (_tone(pitch, time) + 0.3 * _tone(3 * pitch, time)) / 1.3,
);

final _sounds = <String, List<_Note>>{
  // The die leaves the hand, then lands where its throw bounces (lib/core/die_throw.dart).
  'roll': [
    _knock(0, 900, volume: 0.25, noise: 0.7),
    _knock(0.4, 620, noise: 0.5),
    _knock(0.6, 700, volume: 0.45, noise: 0.5),
    _knock(0.7, 760, volume: 0.25, noise: 0.5),
  ],
  'move': [_knock(0, 520)],
  // A fall from high to low.
  'cut': [
    (
      start: 0,
      length: 0.3,
      fade: 0.12,
      volume: 0.6,
      // The angle of a pitch that falls from 760 to 160.
      wave: (time) => sin(2 * pi * (760 * time - 1000 * time * time)),
    ),
  ],
  // Three notes that rise.
  'home': [
    _bell(0, 523.25, 0.14),
    _bell(0.11, 659.25, 0.14),
    _bell(0.22, 783.99, 0.4),
  ],
};

// A mono 16 bit WAV file.
Uint8List _wave(List<_Note> notes) {
  final seconds = notes
      .map((note) => note.start + note.length)
      .reduce(max<double>);
  final samples = Float64List((seconds * _rate).ceil());
  for (final note in notes) {
    final first = (note.start * _rate).round();
    final count = (note.length * _rate).floor();
    for (var index = 0; index < count; index++) {
      final time = index / _rate;
      // Short ramps at both ends keep the sound from clicking.
      final ramp = min(1, min(time, note.length - time) / 0.003);
      samples[first + index] +=
          note.volume * ramp * exp(-time / note.fade) * note.wave(time);
    }
  }
  final dataLength = samples.length * 2;
  final file = ByteData(44 + dataLength);
  void write(int offset, String text) =>
      file.buffer.asUint8List().setAll(offset, text.codeUnits);
  write(0, 'RIFF');
  file.setUint32(4, 36 + dataLength, Endian.little);
  write(8, 'WAVEfmt ');
  file
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little)
    ..setUint16(22, 1, Endian.little)
    ..setUint32(24, _rate, Endian.little)
    ..setUint32(28, _rate * 2, Endian.little)
    ..setUint16(32, 2, Endian.little)
    ..setUint16(34, 16, Endian.little);
  write(36, 'data');
  file.setUint32(40, dataLength, Endian.little);
  for (final (index, sample) in samples.indexed) {
    file.setInt16(
      44 + index * 2,
      (sample.clamp(-1, 1) * 32767).round(),
      Endian.little,
    );
  }
  return file.buffer.asUint8List();
}

void main() {
  Directory('assets/sounds').createSync(recursive: true);
  for (final MapEntry(key: name, value: notes) in _sounds.entries) {
    File('assets/sounds/$name.wav').writeAsBytesSync(_wave(notes));
  }
}
