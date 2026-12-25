import 'dart:async';
import 'dart:io';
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
    _audioChannel.setMethodCallHandler((call) async {
      if (call.method == 'onBluetoothAudioChanged' && call.arguments is Map) {
        final raw = Map<String, dynamic>.from(call.arguments as Map);
        final status = _statusFromMap(raw);
        bluetoothStatusNotifier.value = status;
        await _handleBluetoothRouteChange(status);
      }
    });
  }

  static final AlarmService instance = AlarmService._();

  static const MethodChannel _ttsChannel =
      MethodChannel('com.travelalarm.travel_alarm_app/tts');
  static const MethodChannel _audioChannel =
      MethodChannel('com.travelalarm.travel_alarm_app/audio');
  static const MethodChannel _bgBridgeChannel =
      MethodChannel('com.travelalarm.travel_alarm_app/navigation_notification');

  final AudioPlayer _player = AudioPlayer();
  final AudioPlayer _btMediaPlayer = AudioPlayer();
  final ValueNotifier<String?> playingToneNotifier = ValueNotifier<String?>(null);
  final ValueNotifier<BluetoothAudioStatus> bluetoothStatusNotifier =
      ValueNotifier<BluetoothAudioStatus>(BluetoothAudioStatus.none);

  Timer? _vibrationTimer;
  Timer? _rampTimer;
  Timer? _voiceTimer;
  Timer? _previewStopTimer;
  Timer? _btWatchdogTimer;
  bool _isPlaying = false;
  bool _isPreview = false;
  bool _activeSoundEnabled = true;
  bool _activeRouteIsBluetooth = false;
  bool _isSwitchingRoute = false;
  String _activeToneId = AppConstants.defaultToneId;
  String? _activeCustomRingtonePath;
  double _currentVolume = 0.85;

  bool get isPlaying => _isPlaying;
  bool get isBluetoothRouteActive => _activeRouteIsBluetooth;

  BluetoothAudioStatus _statusFromMap(Map<String, dynamic> raw) {
    return BluetoothAudioStatus(
      hasAudioOutput: (raw['hasAudioOutput'] as bool?) ?? false,
      deviceName: (raw['deviceName'] as String?) ?? '',
      isBleAudio: (raw['isBleAudio'] as bool?) ?? false,
      profileType: (raw['profileType'] as String?) ?? 'none',
    );
  }

  Future<BluetoothAudioStatus> getBluetoothAudioStatus() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return BluetoothAudioStatus.none;
    }
    try {
      final raw = await _audioChannel.invokeMapMethod<String, dynamic>('getBluetoothAudioStatus');
      if (raw != null) {
        final status = _statusFromMap(raw);
        bluetoothStatusNotifier.value = status;
        return status;
      }
    } catch (_) {
      // Background isolate fallback via DestalertNavNotifPlugin
      try {
        final raw = await _bgBridgeChannel.invokeMapMethod<String, dynamic>('getBluetoothAudioStatus');
        if (raw != null) {
          final status = _statusFromMap(raw);
          bluetoothStatusNotifier.value = status;
          return status;
        }
      } catch (_) {}
    }
    return BluetoothAudioStatus.none;
  }

  Future<BluetoothAudioStatus> refreshBluetoothAudioStatus() => getBluetoothAudioStatus();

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
    String? customRingtonePath,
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
    _activeToneId = resolvedId;
    _activeCustomRingtonePath = customRingtonePath;
    _activeSoundEnabled = soundEnabled;
    _currentVolume = volume.clamp(0.15, 1.0);
    playingToneNotifier.value = resolvedId;
    await _configureAlarmAudioContext();

    if (soundEnabled) {
      await _playProgressiveAlarm(
        resolvedId,
        _currentVolume,
        customRingtonePath: customRingtonePath,
      );
      _startBluetoothWatchdog();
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
    String? customRingtonePath,
  }) async {
    final resolvedId = AppConstants.resolveToneId(toneId);
    await stopAlarm();
    _isPreview = true;
    _isPlaying = true;
    _activeCustomRingtonePath = customRingtonePath;
    playingToneNotifier.value = resolvedId;
    await _configureAlarmAudioContext();
    await _playAssetTone(
      resolvedId,
      volume.clamp(0.15, 1.0),
      loop: true,
      customRingtonePath: customRingtonePath,
    );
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
    String? customRingtonePath,
  }) async {
    await stopAlarm();
    await startAlarm(
      toneId: toneId,
      soundEnabled: soundEnabled,
      vibrationEnabled: vibrationEnabled,
      volume: volume,
      voiceAnnouncementEnabled: voiceAnnouncementEnabled,
      destinationName: null,
      customRingtonePath: customRingtonePath,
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
    _btWatchdogTimer?.cancel();
    _btWatchdogTimer = null;
    _activeSoundEnabled = false;
    _activeRouteIsBluetooth = false;
    _isSwitchingRoute = false;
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
    } catch (_) {
      try {
        await _bgBridgeChannel.invokeMethod('stopTts');
      } catch (_) {}
    }
  }

  Future<void> _playProgressiveAlarm(
    String toneId,
    double targetVolume, {
    String? customRingtonePath,
  }) async {
    final startVol = (targetVolume * 0.45).clamp(0.15, targetVolume);
    await _playAssetTone(
      toneId,
      startVol,
      loop: true,
      customRingtonePath: customRingtonePath,
    );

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
      _currentVolume = currentVol;
      try {
        if (_activeRouteIsBluetooth) {
          await _btMediaPlayer.setVolume(currentVol);
        } else {
          await _player.setVolume(currentVol);
        }
      } catch (_) {}
      if (step >= totalSteps) {
        timer.cancel();
      }
    });
  }

  Source _sourceForTone(String toneId, String? customPath) {
    if ((toneId == AppConstants.customToneId || customPath != null) &&
        !kIsWeb &&
        customPath != null &&
        customPath.isNotEmpty) {
      try {
        if (File(customPath).existsSync()) {
          return DeviceFileSource(customPath);
        }
      } catch (_) {}
    }
    final fallbackId = toneId == AppConstants.customToneId
        ? AppConstants.defaultToneId
        : AppConstants.resolveToneId(toneId);
    return AssetSource(AppConstants.assetPathForTone(fallbackId));
  }

  Future<void> _playAssetTone(
    String toneId,
    double volume, {
    bool loop = true,
    String? customRingtonePath,
  }) async {
    final resolvedId = AppConstants.resolveToneId(toneId);
    _activeToneId = resolvedId;
    _activeCustomRingtonePath = customRingtonePath ?? _activeCustomRingtonePath;
    _currentVolume = volume;
    final source = _sourceForTone(resolvedId, _activeCustomRingtonePath);
    try {
      final bt = await refreshBluetoothAudioStatus();
      _activeRouteIsBluetooth = bt.hasAudioOutput;
      if (bt.hasAudioOutput) {
        // Exclusive Bluetooth-only output: ensure built-in phone speaker player is stopped
        await _player.stop();
        await _btMediaPlayer.setReleaseMode(loop ? ReleaseMode.loop : ReleaseMode.stop);
        await _btMediaPlayer.setVolume(volume);
        await _btMediaPlayer.play(source);
      } else {
        // Phone speaker fallback when no Bluetooth audio output device is connected
        await _btMediaPlayer.stop();
        await _player.setReleaseMode(loop ? ReleaseMode.loop : ReleaseMode.stop);
        await _player.setVolume(volume);
        await _player.play(source);
      }
    } catch (_) {
      // Graceful fallback to default built-in tone if custom file is unreadable
      try {
        final fallback = AssetSource('sounds/${AppConstants.defaultToneId}.wav');
        if (_activeRouteIsBluetooth) {
          await _btMediaPlayer.play(fallback);
        } else {
          await _player.play(fallback);
        }
      } catch (_) {}
    }
  }

  void _startBluetoothWatchdog() {
    _btWatchdogTimer?.cancel();
    _btWatchdogTimer = Timer.periodic(const Duration(milliseconds: 1500), (timer) async {
      if (!_isPlaying || _isPreview || !_activeSoundEnabled) {
        timer.cancel();
        return;
      }
      final bt = await refreshBluetoothAudioStatus();
      await _handleBluetoothRouteChange(bt);
    });
  }

  Future<void> _handleBluetoothRouteChange(BluetoothAudioStatus observed) async {
    if (!_isPlaying || _isPreview || !_activeSoundEnabled || _isSwitchingRoute) {
      return;
    }
    if (observed.hasAudioOutput == _activeRouteIsBluetooth) {
      return;
    }
    _isSwitchingRoute = true;
    try {
      // 1. Stop current alarm playback immediately on disconnect/route change
      await _btMediaPlayer.stop();
      await _player.stop();
      try {
        await _ttsChannel.invokeMethod('stop');
      } catch (_) {}

      // 2. Re-check whether another Bluetooth audio device is available
      final verified = await getBluetoothAudioStatus();
      if (!_isPlaying) return;
      _activeRouteIsBluetooth = verified.hasAudioOutput;

      // 3. Resume exclusively on verified Bluetooth device or fallback to phone speaker
      final source = _sourceForTone(_activeToneId, _activeCustomRingtonePath);
      if (verified.hasAudioOutput) {
        await _btMediaPlayer.setReleaseMode(ReleaseMode.loop);
        await _btMediaPlayer.setVolume(_currentVolume);
        await _btMediaPlayer.play(source);
      } else {
        await _player.setReleaseMode(ReleaseMode.loop);
        await _player.setVolume(_currentVolume);
        await _player.play(source);
      }
    } catch (_) {
    } finally {
      _isSwitchingRoute = false;
    }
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
      await _ttsChannel.invokeMethod('speak', {
        'text': text,
        'useBluetoothMedia': _activeRouteIsBluetooth,
      });
    } catch (_) {
      try {
        await _bgBridgeChannel.invokeMethod('speakTts', {
          'text': text,
          'useBluetoothMedia': _activeRouteIsBluetooth,
        });
      } catch (_) {}
    }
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
