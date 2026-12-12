import 'package:flutter/material.dart';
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
  @override
  void dispose() {
    if (AlarmService.instance.isPlaying) {
      AlarmService.instance.stopAlarm();
    }
    super.dispose();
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

        return Scaffold(
          appBar: AppBar(title: const Text('Alarm Sounds')),
          body: ValueListenableBuilder<String?>(
            valueListenable: AlarmService.instance.playingToneNotifier,
            builder: (context, playingToneId, _) {
              return ListView(
                padding: const EdgeInsets.all(20),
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
