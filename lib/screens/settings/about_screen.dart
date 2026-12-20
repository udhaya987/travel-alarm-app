import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../state/app_state.dart';
import '../../widgets/travel_alarm_logo.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final info = context.watch<AppState>().installedAppInfo;

    return Scaffold(
      appBar: AppBar(title: const Text('About DestAlert')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 12),
          const Center(child: TravelAlarmLogo(size: 88)),
          const SizedBox(height: 16),
          const Text(
            AppConstants.appName,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            AppConstants.tagline,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
          Text(
            'Version ${info?.version ?? '1.0.0'} (Build ${info?.buildNumber ?? 1})',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
          const SizedBox(height: 24),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Android Background & GPS Notes',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                  SizedBox(height: 8),
                  Text(
                    '• DestAlert uses an Android foreground location service with a persistent notification so GPS tracking continues when the screen is locked.\n'
                    '• For reliable wake-ups on battery-restricted devices, allow location access and disable aggressive battery optimization for DestAlert.\n'
                    '• When Bluetooth earphones, headphones, or a speaker are connected, alarm audio routes exclusively to Bluetooth; otherwise it plays on the phone speaker.',
                    style: TextStyle(fontSize: 13, height: 1.45, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
