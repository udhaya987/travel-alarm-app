import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';
import 'package:vibration/vibration.dart';

class AlarmService {
  AlarmService._();

  static final AlarmService instance = AlarmService._();

  final AudioPlayer _player = AudioPlayer();
  Timer? _vibrationTimer;
  bool _isPlaying = false;

  bool get isPlaying => _isPlaying;

  Future<void> startAlarm({
    required String toneId,
    required bool soundEnabled,
    required bool vibrationEnabled,
    required double volume,
  }) async {
    if (_isPlaying) return;
    _isPlaying = true;

    if (soundEnabled) {
      await _playLoopingTone(toneId, volume.clamp(0.1, 1.0));
    }

    if (vibrationEnabled) {
      await _startVibrationLoop();
    }
  }

  Future<void> previewTone(String toneId, double volume) async {
    await stopAlarm();
    _isPlaying = true;
    await _playLoopingTone(toneId, volume.clamp(0.1, 1.0), loop: false);
    Future.delayed(const Duration(seconds: 3), () {
      if (_isPlaying) {
        stopAlarm();
      }
    });
  }

  Future<void> stopAlarm() async {
    _isPlaying = false;
    _vibrationTimer?.cancel();
    _vibrationTimer = null;
    try {
      await _player.stop();
    } catch (_) {}
    try {
      await Vibration.cancel();
    } catch (_) {}
  }

  Future<void> _playLoopingTone(
    String toneId,
    double volume, {
    bool loop = true,
  }) async {
    try {
      final file = await _ensureToneWavFile(toneId);
      await _player.setReleaseMode(loop ? ReleaseMode.loop : ReleaseMode.stop);
      await _player.setVolume(volume);
      await _player.play(DeviceFileSource(file.path));
    } catch (_) {}
  }

  Future<void> _startVibrationLoop() async {
    try {
      final hasVibrator = await Vibration.hasVibrator();
      if (hasVibrator != true) return;
      Vibration.vibrate(pattern: [0, 600, 300, 600, 300]);
      _vibrationTimer?.cancel();
      _vibrationTimer = Timer.periodic(const Duration(milliseconds: 2200), (_) {
        if (_isPlaying) {
          Vibration.vibrate(pattern: [0, 600, 300, 600, 300]);
        }
      });
    } catch (_) {}
  }

  Future<File> _ensureToneWavFile(String toneId) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/travel_alarm_$toneId.wav');
    if (await file.exists()) return file;

    final bytes = _generateToneWavBytes(toneId);
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  Uint8List _generateToneWavBytes(String toneId) {
    const sampleRate = 22050;
    const durationSeconds = 2;
    const totalSamples = sampleRate * durationSeconds;
    final dataSize = totalSamples * 2;
    final byteData = ByteData(44 + dataSize);

    // RIFF WAV header
    void writeAscii(int offset, String s) {
      for (int i = 0; i < s.length; i++) {
        byteData.setUint8(offset + i, s.codeUnitAt(i));
      }
    }

    writeAscii(0, 'RIFF');
    byteData.setUint32(4, 36 + dataSize, Endian.little);
    writeAscii(8, 'WAVE');
    writeAscii(12, 'fmt ');
    byteData.setUint32(16, 16, Endian.little);
    byteData.setUint16(20, 1, Endian.little); // PCM
    byteData.setUint16(22, 1, Endian.little); // Mono
    byteData.setUint32(24, sampleRate, Endian.little);
    byteData.setUint32(28, sampleRate * 2, Endian.little);
    byteData.setUint16(32, 2, Endian.little);
    byteData.setUint16(34, 16, Endian.little);
    writeAscii(36, 'data');
    byteData.setUint32(40, dataSize, Endian.little);

    final (f1, f2) = switch (toneId) {
      'morning_bell' => (660.0, 880.0),
      'transit_alert' => (920.0, 620.0),
      'deep_pulse' => (440.0, 554.37),
      _ => (587.33, 783.99), // gentle_chime
    };

    for (int i = 0; i < totalSamples; i++) {
      final t = i / sampleRate;
      final cycle = (t * 2.0) % 1.0;
      final env = cycle < 0.75 ? math.sin((cycle / 0.75) * math.pi) : 0.0;
      final freq = (t % 1.0) < 0.5 ? f1 : f2;
      final sample = (math.sin(2 * math.pi * freq * t) * env * 0.78 * 32767).round();
      byteData.setInt16(44 + i * 2, sample.clamp(-32767, 32767), Endian.little);
    }

    return byteData.buffer.asUint8List();
  }
}
