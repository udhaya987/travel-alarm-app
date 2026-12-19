import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../models/destination.dart';
import '../../models/user_profile.dart';
import '../../services/alarm_service.dart';
import '../../state/app_state.dart';
import '../../widgets/custom_buttons.dart';
import '../../widgets/distance_selector.dart';
import '../../widgets/travel_alarm_logo.dart';
import '../destination/destination_search_screen.dart';
import '../home/home_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  final TextEditingController _nameController = TextEditingController();

  int _step = 0;
  Destination? _homeDest;
  Destination? _workDest;
  Destination? _frequentDest;
  int _preferredDistance = AppConstants.defaultDistanceMeters;
  String _preferredTone = AppConstants.defaultToneId;
  bool _soundEnabled = true;
  bool _vibrationEnabled = true;

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickPlace(String title, ValueChanged<Destination> onPicked) async {
    final result = await Navigator.of(context).push<Destination>(
      MaterialPageRoute(
        builder: (_) => DestinationSearchScreen(
          title: title,
          returnSelectionOnly: true,
        ),
      ),
    );
    if (result != null) {
      onPicked(result);
    }
  }

  Future<void> _finish() async {
    final appState = context.read<AppState>();
    final profile = UserProfile(
      name: _nameController.text.trim(),
      onboardingCompleted: true,
      homeDestination: _homeDest,
      workOrCollegeDestination: _workDest,
      frequentDestination: _frequentDest,
      preferredDistanceMeters: _preferredDistance,
      preferredToneId: _preferredTone,
      soundEnabled: _soundEnabled,
      vibrationEnabled: _vibrationEnabled,
    );
    await appState.saveProfile(profile);
    await appState.updateSettings(
      appState.settings.copyWith(
        alarmDistanceMeters: _preferredDistance,
        toneId: _preferredTone,
        soundEnabled: _soundEnabled,
        vibrationEnabled: _vibrationEnabled,
      ),
    );

    for (final dest in [_homeDest, _workDest, _frequentDest]) {
      if (dest != null) {
        await appState.saveDestination(dest);
      }
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  void _nextStep() {
    if (_step < 2) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    } else {
      _finish();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: AppColors.cyanTint,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.secondaryCyan.withValues(alpha: 0.35),
                      ),
                    ),
                    child: const TravelAlarmLogo(size: 26, showBackground: false),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'DestAlert',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _finish,
                    child: const Text(
                      'Skip',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurfaceMuted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(3, (i) {
                  final active = _step == i;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: active ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: active ? AppColors.primary : AppColors.divider,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: PageView(
                  controller: _pageController,
                  onPageChanged: (i) => setState(() => _step = i),
                  children: [
                    _buildIdentityStep(),
                    _buildPlacesStep(),
                    _buildAlarmPreferencesStep(),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              PrimaryPillButton(
                label: _step == 2 ? 'Get Started' : 'Continue',
                icon: _step == 2 ? Icons.check_rounded : Icons.arrow_forward_rounded,
                onPressed: _nextStep,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIdentityStep() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.divider),
            ),
            child: Column(
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 112,
                      height: 112,
                      decoration: BoxDecoration(
                        color: AppColors.cyanTint,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.secondaryCyan.withValues(alpha: 0.4),
                        ),
                      ),
                    ),
                    Icon(
                      Icons.location_on_rounded,
                      size: 54,
                      color: AppColors.primary,
                    ),
                    Positioned(
                      right: 14,
                      bottom: 14,
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.divider),
                        ),
                        child: const Icon(
                          Icons.notifications_active_rounded,
                          size: 18,
                          color: AppColors.brandBlue,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const Text(
                  'Sleep peacefully while you travel',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Set your stop and wake-up radius. DestAlert monitors your GPS in the background and alerts you right on time.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: AppColors.onSurfaceMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'What should we call you?',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Used only for your personal greeting on this device.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              hintText: 'Your first name (optional)',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlacesStep() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Your frequent stops (Optional)',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Save common destinations for one-tap alarm setup.',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 18),
          _placeTile(
            title: 'Home Destination',
            value: _homeDest?.name ?? 'Tap to set your home stop',
            icon: Icons.home_rounded,
            onTap: () => _pickPlace('Select Home Destination', (d) {
              setState(() => _homeDest = d.copyWith(category: DestinationCategory.home));
            }),
          ),
          const SizedBox(height: 12),
          _placeTile(
            title: 'College or Workplace',
            value: _workDest?.name ?? 'Tap to set college or office',
            icon: Icons.work_rounded,
            onTap: () => _pickPlace('Select College or Work', (d) {
              setState(() => _workDest = d.copyWith(category: DestinationCategory.work));
            }),
          ),
          const SizedBox(height: 12),
          _placeTile(
            title: 'Frequent Destination',
            value: _frequentDest?.name ?? 'Tap to add a regular stop',
            icon: Icons.star_rounded,
            onTap: () => _pickPlace('Select Frequent Destination', (d) {
              setState(() => _frequentDest = d.copyWith(category: DestinationCategory.favourite, isFavourite: true));
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildAlarmPreferencesStep() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Preferred Wake-Up Settings',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Choose how early you want your alarm to ring.',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: DistanceSelector(
                selectedMeters: _preferredDistance,
                onChanged: (v) => setState(() => _preferredDistance = v),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Alarm Sound',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  ...AppConstants.alarmTones.map((tone) {
                    final selected = _preferredTone == tone.id;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Radio<String>(
                        value: tone.id,
                        groupValue: _preferredTone,
                        onChanged: (v) => setState(() => _preferredTone = v!),
                      ),
                      title: Text(tone.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(tone.subtitle, style: const TextStyle(fontSize: 12)),
                      trailing: IconButton(
                        icon: Icon(
                          selected ? Icons.volume_up_rounded : Icons.play_arrow_rounded,
                          color: AppColors.primary,
                        ),
                        onPressed: () => AlarmService.instance.previewTone(tone.id, 0.8),
                      ),
                      onTap: () => setState(() => _preferredTone = tone.id),
                    );
                  }),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Alarm Sound'),
                    value: _soundEnabled,
                    onChanged: (v) => setState(() => _soundEnabled = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Vibration'),
                    value: _vibrationEnabled,
                    onChanged: (v) => setState(() => _vibrationEnabled = v),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _placeTile({
    required String title,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.lavenderBorder),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.lavenderContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.primaryDark),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}
