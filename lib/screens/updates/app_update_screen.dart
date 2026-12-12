import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../services/update_service.dart';
import '../../state/app_state.dart';
import '../../widgets/custom_buttons.dart';
import '../../widgets/travel_alarm_logo.dart';

class AppUpdateScreen extends StatefulWidget {
  const AppUpdateScreen({super.key, required this.checkResult});

  final UpdateCheckResult checkResult;

  @override
  State<AppUpdateScreen> createState() => _AppUpdateScreenState();
}

class _AppUpdateScreenState extends State<AppUpdateScreen> {
  bool _downloading = false;
  double _progress = 0.0;
  String? _error;

  Future<void> _startUpdate() async {
    setState(() {
      _downloading = true;
      _progress = 0.0;
      _error = null;
    });
    final err = await context.read<AppState>().downloadAndInstallUpdate((p) {
      if (mounted) setState(() => _progress = p);
    });
    if (!mounted) return;
    setState(() {
      _downloading = false;
      _error = err;
    });
  }

  @override
  Widget build(BuildContext context) {
    final manifest = widget.checkResult.manifest!;
    final mandatory = widget.checkResult.isMandatory;

    return PopScope(
      canPop: !mandatory,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Update Available'),
          automaticallyImplyLeading: !mandatory,
        ),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: Column(
                children: [
                  const TravelAlarmLogo(size: 72),
                  const SizedBox(height: 14),
                  Text(
                    'Travel Alarm v${manifest.latestVersion}',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Released ${manifest.releaseDate} • ${manifest.fileSize}',
                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (mandatory)
              Container(
                padding: const EdgeInsets.all(14),
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: AppColors.pastelPink.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Text(
                  'This is a required security & reliability update. Please update now to continue receiving the latest protections.',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "What's New",
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 10),
                    ...manifest.releaseNotes.map(
                      (note) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.check_circle_rounded,
                                size: 16, color: AppColors.gpsGood),
                            const SizedBox(width: 8),
                            Expanded(child: Text(note, style: const TextStyle(fontSize: 13))),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (_downloading) ...[
              LinearProgressIndicator(
                value: _progress > 0 ? _progress : null,
                minHeight: 8,
                borderRadius: BorderRadius.circular(8),
              ),
              const SizedBox(height: 8),
              Text(
                'Downloading & verifying SHA-256... ${(_progress * 100).round()}%',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 14),
            ],
            if (_error != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: AppColors.gpsLost.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _error!,
                  style: const TextStyle(fontSize: 12, color: AppColors.gpsLost),
                ),
              ),
            ],
            PrimaryPillButton(
              label: _error != null ? 'Retry Update' : 'Update Now',
              icon: Icons.download_rounded,
              onPressed: _downloading ? null : _startUpdate,
            ),
            if (!mandatory) ...[
              const SizedBox(height: 10),
              TextButton(
                onPressed: _downloading ? null : () => Navigator.of(context).pop(),
                child: const Text('Remind Me Later'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
