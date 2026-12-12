import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/distance_formatter.dart';
import '../../state/app_state.dart';
import '../../widgets/custom_buttons.dart';
import '../../widgets/distance_selector.dart';

class AlarmDistanceScreen extends StatefulWidget {
  const AlarmDistanceScreen({super.key});

  @override
  State<AlarmDistanceScreen> createState() => _AlarmDistanceScreenState();
}

class _AlarmDistanceScreenState extends State<AlarmDistanceScreen> {
  late int _selectedMeters;

  @override
  void initState() {
    super.initState();
    _selectedMeters = context.read<AppState>().settings.alarmDistanceMeters;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final suggested = state.suggestedDistanceMeters;

    return Scaffold(
      appBar: AppBar(title: const Text('Alarm Wake-Up Distance')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.lavenderContainer,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.lavenderBorder),
            ),
            child: Column(
              children: [
                const Text(
                  'WAKE-UP RADIUS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  DistanceFormatter.formatMeters(_selectedMeters.toDouble()),
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Your alarm triggers when you enter this distance before your stop.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.auto_awesome_rounded, color: AppColors.primary),
              title: Text(
                'Smart Suggestion: ${DistanceFormatter.formatMeters(suggested.toDouble())}',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
              subtitle: const Text(
                'Based on current speed and GPS accuracy.',
                style: TextStyle(fontSize: 12),
              ),
              trailing: TextButton(
                onPressed: () => setState(() => _selectedMeters = suggested),
                child: const Text('Apply'),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: DistanceSelector(
                selectedMeters: _selectedMeters,
                onChanged: (v) => setState(() => _selectedMeters = v),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Range: ${AppConstants.minCustomDistanceMeters}m to ${AppConstants.maxCustomDistanceMeters}m',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
          const SizedBox(height: 24),
          PrimaryPillButton(
            label: 'Save Wake-Up Distance',
            icon: Icons.check_rounded,
            onPressed: () async {
              await state.updateSettings(
                state.settings.copyWith(alarmDistanceMeters: _selectedMeters),
              );
              await state.saveProfile(
                state.profile.copyWith(preferredDistanceMeters: _selectedMeters),
              );
              if (!context.mounted) return;
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }
}
