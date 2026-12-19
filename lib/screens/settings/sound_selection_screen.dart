import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../services/alarm_service.dart';
import '../../state/app_state.dart';

class SoundSelectionScreen extends StatefulWidget {
  const SoundSelectionScreen({super.key});

  @override
  State<SoundSelectionScreen> createState() => _SoundSelectionScreenState();
}

class _SoundSelectionScreenState extends State<SoundSelectionScreen> {
  String? _stagedPath;
  String? _stagedName;
  bool _picking = false;

  @override
  void dispose() {
    if (AlarmService.instance.isPlaying) {
      AlarmService.instance.stopAlarm();
    }
    super.dispose();
  }

  Future<void> _pickCustomAudio() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['mp3', 'wav', 'ogg', 'm4a'],
        allowMultiple: false,
      );
      if (result == null || result.files.isEmpty) return;
      final picked = result.files.first;
      final rawPath = picked.path;
      if (rawPath == null || rawPath.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to read the selected audio file on this platform.'),
          ),
        );
        return;
      }

      final sourceFile = File(rawPath);
      if (!sourceFile.existsSync()) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Selected audio file could not be found.')),
        );
        return;
      }

      // Copy into app documents directory so Android scoped-storage permissions persist across restarts.
      final docsDir = await getApplicationDocumentsDirectory();
      final ext = (picked.extension ?? 'mp3').toLowerCase();
      final savedFile = File('${docsDir.path}/custom_ringtone.$ext');
      await sourceFile.copy(savedFile.path);

      if (!mounted) return;
      setState(() {
        _stagedPath = savedFile.path;
        _stagedName = picked.name;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open audio file. Please pick an MP3, WAV, OGG, or M4A file.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _picking = false);
      }
    }
  }

  IconData _iconForTone(String id) {
    return switch (id) {
      'classic_mechanical_bell' => Icons.alarm_rounded,
      'digital_futuristic' => Icons.graphic_eq_rounded,
      'orchestral_wake' => Icons.music_note_rounded,
      'marimba_alert' => Icons.piano_rounded,
      'metallic_chime' => Icons.notifications_none_rounded,
      'drum_wake' => Icons.surround_sound_rounded,
      'air_horn' => Icons.campaign_rounded,
      'heartbeat_alarm' => Icons.favorite_rounded,
      'birdsong_wake' => Icons.wb_sunny_rounded,
      'industrial_siren' => Icons.warning_amber_rounded,
      _ => Icons.volume_up_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, state, _) {
        final s = state.settings;
        final activeToneId = AppConstants.resolveToneId(s.toneId);
        final customPath = _stagedPath ?? s.customRingtonePath;
        final customName = _stagedName ?? s.customRingtoneName;
        final customExists = !kIsWeb &&
            customPath != null &&
            customPath.isNotEmpty &&
            File(customPath).existsSync();
        final isCustomSelected = activeToneId == AppConstants.customToneId && customExists;

        return Scaffold(
          backgroundColor: AppColors.surface,
          appBar: AppBar(title: const Text('Alarm Sounds')),
          body: ValueListenableBuilder<String?>(
            valueListenable: AlarmService.instance.playingToneNotifier,
            builder: (context, playingToneId, _) {
              final isCustomPlaying = playingToneId == AppConstants.customToneId;
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Playback & Haptics',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(Icons.volume_up_rounded, color: AppColors.primary, size: 20),
                              const SizedBox(width: 8),
                              const Text('Volume', style: TextStyle(fontSize: 13)),
                              Expanded(
                                child: Slider(
                                  value: s.alarmVolume,
                                  min: 0.2,
                                  max: 1.0,
                                  onChanged: (v) =>
                                      state.updateSettings(s.copyWith(alarmVolume: v)),
                                ),
                              ),
                              Text(
                                '${(s.alarmVolume * 100).round()}%',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Vibration'),
                            subtitle: const Text('Vibrate simultaneously with alarm sound'),
                            value: s.vibrationEnabled,
                            onChanged: (v) =>
                                state.updateSettings(s.copyWith(vibrationEnabled: v)),
                          ),
                          const SizedBox(height: 6),
                          OutlinedButton.icon(
                            onPressed: () {
                              AlarmService.instance.testAlarm(
                                toneId: activeToneId,
                                soundEnabled: s.soundEnabled,
                                vibrationEnabled: s.vibrationEnabled,
                                voiceAnnouncementEnabled: s.voiceAnnouncementEnabled,
                                volume: s.alarmVolume,
                                customRingtonePath: s.customRingtonePath,
                              );
                            },
                            icon: const Icon(Icons.notifications_active_rounded),
                            label: const Text('Test Selected Alarm'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Padding(
                    padding: EdgeInsets.only(left: 4, bottom: 10),
                    child: Text(
                      'CUSTOM RINGTONE FROM PHONE',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isCustomSelected ? AppColors.paleBlue : AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isCustomSelected ? AppColors.primary : AppColors.lavenderBorder,
                        width: isCustomSelected ? 1.6 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: isCustomSelected
                                    ? AppColors.primary
                                    : AppColors.lavenderContainer,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.library_music_rounded,
                                color: isCustomSelected ? Colors.white : AppColors.primaryDark,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Choose from Phone',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    customName != null && customName.isNotEmpty
                                        ? (customExists
                                            ? customName
                                            : '$customName (file unavailable – fallback active)')
                                        : 'Supports MP3, WAV, OGG, and M4A audio files',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _picking ? null : _pickCustomAudio,
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 38),
                                  padding: const EdgeInsets.symmetric(horizontal: 10),
                                ),
                                icon: const Icon(Icons.folder_open_rounded, size: 18),
                                label: Text(_picking ? 'Opening...' : 'Browse'),
                              ),
                            ),
                            if (customExists) ...[
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    if (isCustomPlaying) {
                                      AlarmService.instance.stopAlarm();
                                    } else {
                                      AlarmService.instance.previewTone(
                                        AppConstants.customToneId,
                                        s.alarmVolume,
                                        customRingtonePath: customPath,
                                      );
                                    }
                                  },
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(0, 38),
                                    padding: const EdgeInsets.symmetric(horizontal: 10),
                                  ),
                                  icon: Icon(
                                    isCustomPlaying
                                        ? Icons.stop_rounded
                                        : Icons.play_arrow_rounded,
                                    size: 18,
                                  ),
                                  label: Text(isCustomPlaying ? 'Stop' : 'Preview'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: FilledButton(
                                  onPressed: isCustomSelected && _stagedPath == null
                                      ? null
                                      : () async {
                                          await state.updateSettings(
                                            s.copyWith(
                                              toneId: AppConstants.customToneId,
                                              customRingtonePath: customPath,
                                              customRingtoneName: customName ?? 'Custom Tone',
                                            ),
                                          );
                                          if (!mounted) return;
                                          setState(() {
                                            _stagedPath = null;
                                            _stagedName = null;
                                          });
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                '${customName ?? 'Custom ringtone'} set as alarm sound',
                                              ),
                                              duration: const Duration(seconds: 2),
                                            ),
                                          );
                                        },
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    minimumSize: const Size(0, 38),
                                    padding: const EdgeInsets.symmetric(horizontal: 8),
                                    shape: const StadiumBorder(),
                                  ),
                                  child: Text(
                                    isCustomSelected && _stagedPath == null
                                        ? 'Selected'
                                        : 'Use Tone',
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Padding(
                    padding: EdgeInsets.only(left: 4, bottom: 10),
                    child: Text(
                      '10 ORIGINAL ALARM SOUNDS',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  ...AppConstants.alarmTones.map((tone) {
                    final isSelected = tone.id == activeToneId;
                    final isPlaying = playingToneId == tone.id;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.paleBlue : AppColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: isSelected ? AppColors.primary : AppColors.lavenderBorder,
                          width: isSelected ? 1.6 : 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.lavenderContainer,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  _iconForTone(tone.id),
                                  color: isSelected ? Colors.white : AppColors.primaryDark,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            tone.name,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                        if (isSelected) ...[
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.primary,
                                              borderRadius: BorderRadius.circular(20),
                                            ),
                                            child: const Text(
                                              'Default',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      tone.subtitle,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => AlarmService.instance.previewTone(
                                    tone.id,
                                    s.alarmVolume,
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(0, 38),
                                    padding: const EdgeInsets.symmetric(horizontal: 10),
                                    side: BorderSide(
                                      color: isPlaying
                                          ? AppColors.primary
                                          : AppColors.lavenderBorder,
                                    ),
                                  ),
                                  icon: Icon(
                                    isPlaying ? Icons.graphic_eq_rounded : Icons.play_arrow_rounded,
                                    size: 18,
                                  ),
                                  label: Text(isPlaying ? 'Playing' : 'Play'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: isPlaying
                                      ? () => AlarmService.instance.stopAlarm()
                                      : null,
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(0, 38),
                                    padding: const EdgeInsets.symmetric(horizontal: 10),
                                  ),
                                  icon: const Icon(Icons.stop_rounded, size: 18),
                                  label: const Text('Stop'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: FilledButton(
                                  onPressed: isSelected
                                      ? null
                                      : () async {
                                          await state.updateSettings(
                                            s.copyWith(toneId: tone.id),
                                          );
                                          if (!context.mounted) return;
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text('${tone.name} set as default alarm'),
                                              duration: const Duration(seconds: 2),
                                            ),
                                          );
                                        },
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    minimumSize: const Size(0, 38),
                                    padding: const EdgeInsets.symmetric(horizontal: 10),
                                    shape: const StadiumBorder(),
                                  ),
                                  child: Text(isSelected ? 'Selected' : 'Select'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              );
            },
          ),
        );
      },
    );
  }
}
