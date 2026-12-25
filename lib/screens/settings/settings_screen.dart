import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/distance_formatter.dart';
import '../../services/alarm_service.dart';
import '../../state/app_state.dart';
import '../../widgets/travel_alarm_logo.dart';
import '../destination/alarm_distance_screen.dart';
import '../updates/app_update_screen.dart';
import 'about_screen.dart';
import 'accent_theme_screen.dart';
import 'sound_selection_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _checkingUpdates = false;

  @override
  void initState() {
    super.initState();
    AlarmService.instance.refreshBluetoothAudioStatus();
  }

  Future<void> _checkUpdates(AppState state) async {
    setState(() => _checkingUpdates = true);
    final res = await state.checkForUpdates();
    if (!mounted) return;
    setState(() => _checkingUpdates = false);

    if (res.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.errorMessage!)),
      );
      return;
    }

    if (res.updateAvailable && res.manifest != null) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => AppUpdateScreen(checkResult: res),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("You're using the latest version.")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, state, _) {
        final s = state.settings;
        final appInfo = state.installedAppInfo;
        final lastCheck = state.lastUpdateCheck;
        final lastCheckText = lastCheck == null
            ? 'Never'
            : '${lastCheck.year}-${lastCheck.month.toString().padLeft(2, '0')}-${lastCheck.day.toString().padLeft(2, '0')}';

        return Scaffold(
          backgroundColor: AppColors.surface,
          appBar: AppBar(title: const Text('Settings')),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _sectionTitle('Alarm Preferences'),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      title: const Text('Default Wake-Up Distance'),
                      subtitle: Text(
                        DistanceFormatter.formatMeters(s.alarmDistanceMeters.toDouble()),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const AlarmDistanceScreen()),
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.lavenderBorder),
                    SwitchListTile(
                      title: const Text('Alarm Sound'),
                      value: s.soundEnabled,
                      onChanged: (v) => state.updateSettings(s.copyWith(soundEnabled: v)),
                    ),
                    SwitchListTile(
                      title: const Text('Vibration'),
                      value: s.vibrationEnabled,
                      onChanged: (v) => state.updateSettings(s.copyWith(vibrationEnabled: v)),
                    ),
                    SwitchListTile(
                      title: const Text('Voice Announcement'),
                      subtitle: const Text('"Wake up! Your destination is approaching!"'),
                      value: s.voiceAnnouncementEnabled,
                      onChanged: (v) =>
                          state.updateSettings(s.copyWith(voiceAnnouncementEnabled: v)),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                      child: Row(
                        children: [
                          const Text('Volume', style: TextStyle(fontSize: 13)),
                          Expanded(
                            child: Slider(
                              value: s.alarmVolume,
                              min: 0.2,
                              max: 1.0,
                              onChanged: (v) => state.updateSettings(s.copyWith(alarmVolume: v)),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Preview Alarm Tone',
                            icon: Icon(Icons.volume_up_rounded, color: AppColors.primary),
                            onPressed: () => AlarmService.instance.previewTone(
                              s.toneId,
                              s.alarmVolume,
                              customRingtonePath: s.customRingtonePath,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.lavenderBorder),
                    ValueListenableBuilder<BluetoothAudioStatus>(
                      valueListenable: AlarmService.instance.bluetoothStatusNotifier,
                      builder: (context, bt, _) {
                        final statusLine = bt.hasAudioOutput
                            ? 'Bluetooth Connected – ${bt.deviceName}'
                            : 'Bluetooth Disconnected – Phone Speaker';
                        final outputLine = bt.hasAudioOutput
                            ? 'Alarm Output – Bluetooth'
                            : 'Alarm Output – Phone Speaker';
                        return ListTile(
                          leading: Icon(
                            bt.hasAudioOutput
                                ? Icons.bluetooth_audio_rounded
                                : Icons.volume_up_rounded,
                            color: bt.hasAudioOutput
                                ? AppColors.primary
                                : AppColors.textSecondary,
                          ),
                          title: const Text('Alarm Output'),
                          subtitle: Text('$statusLine\n$outputLine'),
                          isThreeLine: true,
                          trailing: IconButton(
                            tooltip: 'Refresh Audio Output',
                            icon: const Icon(Icons.refresh_rounded, size: 20),
                            onPressed: () =>
                                AlarmService.instance.refreshBluetoothAudioStatus(),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1, color: AppColors.lavenderBorder),
                    ListTile(
                      title: const Text('Alarm Tone'),
                      subtitle: Text(
                        s.toneId == AppConstants.customToneId &&
                                s.customRingtoneName != null &&
                                s.customRingtoneName!.isNotEmpty
                            ? 'Custom: ${s.customRingtoneName}'
                            : AppConstants.alarmTones
                                .firstWhere(
                                  (t) => t.id == AppConstants.resolveToneId(s.toneId),
                                  orElse: () => AppConstants.alarmTones.first,
                                )
                                .name,
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const SoundSelectionScreen()),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                      child: OutlinedButton.icon(
                        onPressed: () {
                          AlarmService.instance.testAlarm(
                            toneId: s.toneId,
                            soundEnabled: s.soundEnabled,
                            vibrationEnabled: s.vibrationEnabled,
                            voiceAnnouncementEnabled: s.voiceAnnouncementEnabled,
                            volume: s.alarmVolume,
                            customRingtonePath: s.customRingtonePath,
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text('Playing 5s wake-up alarm test...'),
                              duration: const Duration(seconds: 5),
                              action: SnackBarAction(
                                label: 'STOP',
                                onPressed: () => AlarmService.instance.stopAlarm(),
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.notifications_active_rounded),
                        label: const Text('Test Wake-Up Alarm (Sound, Voice & Vibration)'),
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.lavenderBorder),
                    ListTile(
                      title: const Text('Snooze Duration'),
                      trailing: DropdownButton<int>(
                        value: s.snoozeMinutes,
                        underline: const SizedBox.shrink(),
                        items: const [1, 2, 5, 10]
                            .map((m) => DropdownMenuItem(value: m, child: Text('$m min')))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            state.updateSettings(s.copyWith(snoozeMinutes: val));
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _sectionTitle('Appearance'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Accent & Theme Colour',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const AccentThemeScreen(),
                              ),
                            ),
                            icon: const Icon(Icons.palette_outlined, size: 18),
                            label: const Text('Color Studio'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10,
                        runSpacing: 12,
                        children: AppColors.themePresets.map((preset) {
                          final selected =
                              !s.themeColorKey.startsWith('custom:') &&
                              AppColors.presetForKey(s.themeColorKey).key == preset.key;
                          return InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => state.setThemeColor(preset.key),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minWidth: 68, maxWidth: 92),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: selected
                                            ? preset.primary
                                            : AppColors.divider,
                                        width: selected ? 2.5 : 1,
                                      ),
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: Stack(
                                      children: [
                                        Column(
                                          children: [
                                            Expanded(
                                              child: Row(
                                                children: [
                                                  Expanded(child: Container(color: preset.primaryDark)),
                                                  Expanded(child: Container(color: preset.primary)),
                                                ],
                                              ),
                                            ),
                                            Expanded(
                                              child: Row(
                                                children: [
                                                  Expanded(child: Container(color: preset.secondary)),
                                                  Expanded(child: Container(color: preset.lightContainer)),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (selected)
                                          Center(
                                            child: Container(
                                              padding: const EdgeInsets.all(2),
                                              decoration: BoxDecoration(
                                                color: Colors.white.withValues(alpha: 0.9),
                                                shape: BoxShape.circle,
                                              ),
                                              child: Icon(
                                                Icons.check_rounded,
                                                color: preset.primaryDark,
                                                size: 16,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    preset.label,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: selected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: selected
                                          ? AppColors.textPrimary
                                          : AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const Divider(height: 24, color: AppColors.lavenderBorder),
                      const Text(
                        'Font Size',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: const [
                          (0.85, 'Small'),
                          (1.0, 'Normal'),
                          (1.15, 'Large'),
                          (1.3, 'Extra Large'),
                        ].map((item) {
                          final scale = item.$1;
                          final label = item.$2;
                          final selected = (s.fontScale - scale).abs() < 0.05;
                          return ChoiceChip(
                            label: Text(label),
                            selected: selected,
                            selectedColor: AppColors.primary,
                            labelStyle: TextStyle(
                              color: selected ? Colors.white : AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                            onSelected: (_) => state.updateSettings(
                              s.copyWith(fontScale: scale),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _sectionTitle('App Updates'),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const TravelAlarmLogo(size: 36),
                      title: Text(
                        'Version ${appInfo?.version ?? '1.0.0'} (Build ${appInfo?.buildNumber ?? 1})',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text('Last checked: $lastCheckText'),
                      trailing: FilledButton(
                        onPressed: _checkingUpdates ? null : () => _checkUpdates(state),
                        style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
                        child: _checkingUpdates
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Check'),
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.lavenderBorder),
                    SwitchListTile(
                      title: const Text('Automatic Update Checks'),
                      value: s.autoCheckUpdates,
                      onChanged: (v) => state.updateSettings(s.copyWith(autoCheckUpdates: v)),
                    ),
                    SwitchListTile(
                      title: const Text('Update Notifications'),
                      value: s.updateNotifications,
                      onChanged: (v) => state.updateSettings(s.copyWith(updateNotifications: v)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _sectionTitle('System & About'),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(Icons.security_rounded, color: AppColors.primary),
                      title: const Text('Android App Permissions'),
                      subtitle: const Text('Location, background access, notifications & battery'),
                      trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                      onTap: openAppSettings,
                    ),
                    const Divider(height: 1, color: AppColors.lavenderBorder),
                    ListTile(
                      leading: Icon(Icons.info_outline_rounded, color: AppColors.primary),
                      title: const Text('About DestAlert'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const AboutScreen()),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.0,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}
