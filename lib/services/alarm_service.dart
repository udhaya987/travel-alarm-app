import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:vibration/vibration.dart';
import '../core/constants/app_constants.dart';

class BluetoothAudioStatus {
  const BluetoothAudioStatus({
    required this.hasAudioOutput,
    required this.deviceName,
    required this.isBleAudio,
    required this.profileType,
  });

  final bool hasAudioOutput;
  final String deviceName;
  final bool isBleAudio;
  final String profileType;

  static const none = BluetoothAudioStatus(
    hasAudioOutput: false,
    deviceName: '',
    isBleAudio: false,
    profileType: 'none',
  );
}

class AlarmService {
  AlarmService._() {
    _player.onPlayerComplete.listen((_) {
      if (_isPreview) {
        _isPlaying = false;
        _isPreview = false;
        playingToneNotifier.value = null;
      }
    });
  }

  static final AlarmService instance = AlarmService._();

  static const MethodChannel _ttsChannel =
      MethodChannel('com.travelalarm.travel_alarm_app/tts');
  static const MethodChannel _audioChannel =
      MethodChannel('com.travelalarm.travel_alarm_app/audio');

  final AudioPlayer _player = AudioPlayer();
  final AudioPlayer _btMediaPlayer = AudioPlayer();
  final ValueNotifier<String?> playingToneNotifier = ValueNotifier<String?>(null);

  Timer? _vibrationTimer;
  Timer? _rampTimer;
  Timer? _voiceTimer;
  Timer? _previewStopTimer;
  bool _isPlaying = false;
  bool _isPreview = false;

  bool get isPlaying => _isPlaying;

  Future<BluetoothAudioStatus> getBluetoothAudioStatus() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return BluetoothAudioStatus.none;
    }
    try {
      final raw = await _audioChannel.invokeMapMethod<String, dynamic>('getBluetoothAudioStatus');
      if (raw == null) return BluetoothAudioStatus.none;
      return BluetoothAudioStatus(
        hasAudioOutput: (raw['hasAudioOutput'] as bool?) ?? false,
        deviceName: (raw['deviceName'] as String?) ?? '',
        isBleAudio: (raw['isBleAudio'] as bool?) ?? false,
        profileType: (raw['profileType'] as String?) ?? 'none',
      );
    } catch (_) {
      return BluetoothAudioStatus.none;
    }
  }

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
      await _btMediaPlayer.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: false,
            stayAwake: true,
            contentType: AndroidContentType.sonification,
            usageType: AndroidUsageType.media,
            audioFocus: AndroidAudioFocus.gainTransientMayDuck,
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
    final resolvedId = AppConstants.resolveToneId(toneId);
    _previewStopTimer?.cancel();
    _previewStopTimer = null;
    if (_isPreview && _isPlaying) {
      await stopAlarm();
    }
    if (_isPlaying) return;
    _isPreview = false;
    _isPlaying = true;
    playingToneNotifier.value = resolvedId;
    await _configureAlarmAudioContext();

    if (soundEnabled) {
      await _playProgressiveAlarm(resolvedId, volume.clamp(0.15, 1.0));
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
    final resolvedId = AppConstants.resolveToneId(toneId);
    await stopAlarm();
    _isPreview = true;
    _isPlaying = true;
    playingToneNotifier.value = resolvedId;
    await _configureAlarmAudioContext();
    await _playAssetTone(resolvedId, volume.clamp(0.15, 1.0), loop: true);
    if (voiceAnnouncement) {
      _speakAnnouncement(null);
    }
    _previewStopTimer = Timer(const Duration(seconds: 6), () {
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
    _previewStopTimer = Timer(const Duration(seconds: 6), () {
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
    playingToneNotifier.value = null;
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
      await _btMediaPlayer.stop();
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
    await _playAssetTone(toneId, startVol, loop: true);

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
        await _btMediaPlayer.setVolume((currentVol * 0.75).clamp(0.15, 0.85));
      } catch (_) {}
      if (step >= totalSteps) {
        timer.cancel();
      }
    });
  }

  Future<void> _playAssetTone(
    String toneId,
    double volume, {
    bool loop = true,
  }) async {
    final resolvedId = AppConstants.resolveToneId(toneId);
    try {
      await _player.setReleaseMode(loop ? ReleaseMode.loop : ReleaseMode.stop);
      await _player.setVolume(volume);
      await _player.play(AssetSource('sounds/$resolvedId.wav'));

      final bt = await getBluetoothAudioStatus();
      if (bt.hasAudioOutput) {
        await _btMediaPlayer.setReleaseMode(loop ? ReleaseMode.loop : ReleaseMode.stop);
        await _btMediaPlayer.setVolume((volume * 0.75).clamp(0.15, 0.85));
        await _btMediaPlayer.play(AssetSource('sounds/$resolvedId.wav'));
      }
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
}
