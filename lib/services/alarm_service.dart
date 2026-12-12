import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:vibration/vibration.dart';

class AlarmService {
  AlarmService._();

  static final AlarmService instance = AlarmService._();

  static const MethodChannel _ttsChannel =
      MethodChannel('com.travelalarm.travel_alarm_app/tts');

  final AudioPlayer _player = AudioPlayer();
  Timer? _vibrationTimer;
  Timer? _rampTimer;
  Timer? _voiceTimer;
  Timer? _previewStopTimer;
  bool _isPlaying = false;
  bool _isPreview = false;

  bool get isPlaying => _isPlaying;

  Future<void> _configureAlarmAudioContext() async {
    try {
      await _player.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: false,
            stayAwake: true,
            contentType: AndroidContentType.sonification,
            usageType: AndroidUsageType.alarm,
            audioFocus: AndroidAudioFocus.gainTransient,
          ),
        ),
      );
    } catch (_) {}
  }

  Future<void> startAlarm({
    required String toneId,
    required bool soundEnabled,
    required bool vibrationEnabled,
    required double volume,
    bool voiceAnnouncementEnabled = true,
    String? destinationName,
  }) async {
    _previewStopTimer?.cancel();
    _previewStopTimer = null;
    if (_isPreview && _isPlaying) {
      await stopAlarm();
    }
    if (_isPlaying) return;
    _isPreview = false;
    _isPlaying = true;
    await _configureAlarmAudioContext();

    if (soundEnabled) {
      await _playProgressiveAlarm(toneId, volume.clamp(0.15, 1.0));
    }

    if (vibrationEnabled) {
      await _startVibrationLoop();
    }

    if (voiceAnnouncementEnabled) {
      _startVoiceLoop(destinationName);
    }
  }

  Future<void> previewTone(
    String toneId,
    double volume, {
    bool voiceAnnouncement = false,
  }) async {
    await stopAlarm();
    _isPreview = true;
    _isPlaying = true;
    await _configureAlarmAudioContext();
    await _playLoopingTone(toneId, volume.clamp(0.15, 1.0), loop: false);
    if (voiceAnnouncement) {
      _speakAnnouncement(null);
    }
    _previewStopTimer = Timer(const Duration(seconds: 4), () {
      if (_isPlaying && _isPreview) {
        stopAlarm();
      }
    });
  }

  Future<void> testAlarm({
    required String toneId,
    required bool soundEnabled,
    required bool vibrationEnabled,
    required bool voiceAnnouncementEnabled,
    required double volume,
  }) async {
    await stopAlarm();
    await startAlarm(
      toneId: toneId,
      soundEnabled: soundEnabled,
      vibrationEnabled: vibrationEnabled,
      volume: volume,
      voiceAnnouncementEnabled: voiceAnnouncementEnabled,
      destinationName: null,
    );
    _isPreview = true;
    _previewStopTimer = Timer(const Duration(seconds: 5), () {
      if (_isPlaying && _isPreview) {
        stopAlarm();
      }
    });
  }

  Future<void> stopAlarm() async {
    _previewStopTimer?.cancel();
    _previewStopTimer = null;
    _isPreview = false;
    _isPlaying = false;
    _vibrationTimer?.cancel();
    _vibrationTimer = null;
    _rampTimer?.cancel();
    _rampTimer = null;
    _voiceTimer?.cancel();
    _voiceTimer = null;
    try {
      await _player.stop();
    } catch (_) {}
    try {
      await Vibration.cancel();
    } catch (_) {}
    try {
      await _ttsChannel.invokeMethod('stop');
    } catch (_) {}
  }

  Future<void> _playProgressiveAlarm(String toneId, double targetVolume) async {
    final startVol = (targetVolume * 0.45).clamp(0.15, targetVolume);
    await _playLoopingTone(toneId, startVol, loop: true);

    int step = 0;
    const totalSteps = 6;
    _rampTimer?.cancel();
    _rampTimer = Timer.periodic(const Duration(seconds: 2), (timer) async {
      if (!_isPlaying) {
        timer.cancel();
        return;
      }
      step++;
      final fraction = (step / totalSteps).clamp(0.0, 1.0);
      final currentVol = startVol + (targetVolume - startVol) * fraction;
      try {
        await _player.setVolume(currentVol);
      } catch (_) {}
      if (step >= totalSteps) {
        timer.cancel();
      }
    });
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

  void _startVoiceLoop(String? destinationName) {
    _voiceTimer?.cancel();
    Future.delayed(const Duration(milliseconds: 1900), () {
      if (_isPlaying) _speakAnnouncement(destinationName);
    });
    _voiceTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (_isPlaying) {
        _speakAnnouncement(destinationName);
      }
    });
  }

  Future<void> _speakAnnouncement(String? destinationName) async {
    final text = destinationName == null || destinationName.trim().isEmpty
        ? 'Wake up! Your destination is approaching!'
        : 'Wake up! $destinationName is approaching!';
    try {
      await _ttsChannel.invokeMethod('speak', {'text': text});
    } catch (_) {}
  }

  Future<void> _startVibrationLoop() async {
    try {
      final hasVibrator = await Vibration.hasVibrator();
      if (hasVibrator != true) return;
      Vibration.vibrate(pattern: [0, 450, 180, 450, 180, 700, 400]);
      _vibrationTimer?.cancel();
      _vibrationTimer = Timer.periodic(const Duration(milliseconds: 2400), (_) {
        if (_isPlaying) {
          Vibration.vibrate(pattern: [0, 450, 180, 450, 180, 700, 400]);
        }
      });
    } catch (_) {}
  }

  Future<File> _ensureToneWavFile(String toneId) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/travel_alarm_v2_$toneId.wav');
    if (await file.exists()) return file;

    final bytes = _generateTriToneAlertWavBytes(toneId);
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  /// Generates a distinctive repeating 3-tone alert pattern + short pause
  /// using alternating high/low pitches and crisp odd harmonics so it cuts
  /// cleanly through background music or headphones.
  Uint8List _generateTriToneAlertWavBytes(String toneId) {
    const sampleRate = 22050;
    const durationMs = 1900; // 3 distinct tones + short pause
    final totalSamples = (sampleRate * durationMs) ~/ 1000;
    final dataSize = totalSamples * 2;
    final byteData = ByteData(44 + dataSize);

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
    byteData.setUint16(20, 1, Endian.little);
    byteData.setUint16(22, 1, Endian.little);
    byteData.setUint32(24, sampleRate, Endian.little);
    byteData.setUint32(28, sampleRate * 2, Endian.little);
    byteData.setUint16(32, 2, Endian.little);
    byteData.setUint16(34, 16, Endian.little);
    writeAscii(36, 'data');
    byteData.setUint32(40, dataSize, Endian.little);

    final (f1, f2, f3) = switch (toneId) {
      'pulse_beacon' => (1046.5, 784.0, 1174.66),
      'high_low_chime' => (1244.5, 622.25, 1480.0),
      'rapid_bell' => (987.77, 1396.91, 740.0),
      'gentle_sunrise' => (523.25, 659.25, 783.99),
      'railway_horn' => (440.0, 554.37, 440.0),
      'radar_ping' => (1567.98, 1567.98, 1046.5),
      'urgent_beeper' => (1760.0, 1318.5, 1760.0),
      _ => (880.0, 1318.5, 659.25), // tritone_siren
    };

    for (int i = 0; i < totalSamples; i++) {
      final tMs = (i * 1000.0) / sampleRate;
      final t = i / sampleRate;

      // 3 alternating bursts: [60..320], [380..640], [700..1080], then pause [1080..1900]
      double freq = 0;
      double localProgress = 0;
      if (tMs >= 60 && tMs < 320) {
        freq = f1;
        localProgress = (tMs - 60) / 260.0;
      } else if (tMs >= 380 && tMs < 640) {
        freq = f2;
        localProgress = (tMs - 380) / 260.0;
      } else if (tMs >= 700 && tMs < 1080) {
        freq = f3;
        localProgress = (tMs - 700) / 380.0;
      }

      double raw = 0;
      if (freq > 0) {
        final env = math.sin(localProgress * math.pi).clamp(0.0, 1.0);
        // Fundamental + 2nd + 3rd harmonic for unmistakable clarity over music
        final wave = 0.65 * math.sin(2 * math.pi * freq * t) +
            0.22 * math.sin(2 * math.pi * freq * 2.0 * t) +
            0.13 * math.sin(2 * math.pi * freq * 3.0 * t);
        raw = wave * env * 0.85;
      }

      final sample = (raw * 32767).round().clamp(-32767, 32767);
      byteData.setInt16(44 + i * 2, sample, Endian.little);
    }

    return byteData.buffer.asUint8List();
  }
}
