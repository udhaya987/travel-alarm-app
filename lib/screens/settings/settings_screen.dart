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

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _checkingUpdates = false;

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

  Future<void> _showTonePicker(AppState state) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final currentToneId = state.settings.toneId;
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Choose Alarm Sound',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Tap a tone to select it, or press play to preview.',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 380),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: AppConstants.alarmTones.length,
                        separatorBuilder: (_, __) =>
                            const Divider(height: 1, color: AppColors.lavenderBorder),
                        itemBuilder: (_, idx) {
                          final tone = AppConstants.alarmTones[idx];
                          final selected = tone.id == currentToneId;
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              selected
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.radio_button_off_rounded,
                              color: selected ? AppColors.primary : AppColors.textSecondary,
                            ),
                            title: Text(
                              tone.name,
                              style: TextStyle(
                                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              tone.subtitle,
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: IconButton(
                              tooltip: 'Preview ${tone.name}',
                              icon: Icon(Icons.play_circle_fill_rounded, color: AppColors.primary),
                              onPressed: () {
                                AlarmService.instance.previewTone(
                                  tone.id,
                                  state.settings.alarmVolume,
                                );
                              },
                            ),
                            onTap: () async {
                              await state.updateSettings(
                                state.settings.copyWith(toneId: tone.id),
                              );
                              setModalState(() {});
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _editUpdateUrl(AppState state) async {
    final controller = TextEditingController(text: state.settings.updateManifestUrl);
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Update Manifest URL'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'https://your-domain.com/releases/manifest.json'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (updated != null && updated.isNotEmpty) {
      await state.updateSettings(state.settings.copyWith(updateManifestUrl: updated));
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
                            onPressed: () => AlarmService.instance.previewTone(s.toneId, s.alarmVolume),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.lavenderBorder),
                    ListTile(
                      title: const Text('Alarm Tone'),
                      subtitle: Text(
                        AppConstants.alarmTones
                            .firstWhere(
                              (t) => t.id == s.toneId,
                              orElse: () => AppConstants.alarmTones.first,
                            )
                            .name,
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _showTonePicker(state),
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
                      const Text(
                        'Theme Colour',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 12,
                        runSpacing: 10,
                        children: AppColors.themePresets.map((preset) {
                          final selected = s.themeColorKey == preset.key;
                          return InkWell(
                            borderRadius: BorderRadius.circular(24),
                            onTap: () => state.updateSettings(
                              s.copyWith(themeColorKey: preset.key),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: preset.primary,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: selected ? AppColors.textPrimary : Colors.transparent,
                                      width: 2.5,
                                    ),
                                  ),
                                  child: selected
                                      ? const Icon(Icons.check_rounded, color: Colors.white, size: 20)
                                      : null,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  preset.label,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                                    color: selected ? AppColors.textPrimary : AppColors.textSecondary,
                                  ),
                                ),
                              ],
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
                    ListTile(
                      title: const Text('Update Server Endpoint'),
                      subtitle: Text(
                        s.updateManifestUrl,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: const Icon(Icons.edit_rounded, size: 18),
                      onTap: () => _editUpdateUrl(state),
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
                      title: const Text('About Arrivio'),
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
