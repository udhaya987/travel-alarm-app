import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/distance_formatter.dart';
import '../../state/app_state.dart';
import '../../widgets/arrivio_card.dart';
import '../destination/saved_destinations_screen.dart';
import '../history/journey_history_screen.dart';
import '../settings/settings_screen.dart';
import 'personal_info_screen.dart';

class UserProfileScreen extends StatelessWidget {
  const UserProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, state, _) {
        final profile = state.profile;
        return Scaffold(
          backgroundColor: AppColors.surface,
          appBar: AppBar(
            title: const Text('Profile'),
            actions: [
              IconButton(
                tooltip: 'Settings',
                icon: const Icon(Icons.settings_outlined),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                ),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ArrivioCard(
                padding: const EdgeInsets.all(16),
                borderRadius: 16,
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: AppColors.cyanTint,
                      child: Text(
                        profile.initials,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.displayName,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Default radius: ${DistanceFormatter.formatMeters(state.settings.alarmDistanceMeters.toDouble())}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.onSurfaceMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const PersonalInfoScreen(),
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: const StadiumBorder(),
                      ),
                      child: const Text('Edit'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'PERSONAL INFORMATION',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: AppColors.secondaryText,
                ),
              ),
              const SizedBox(height: 8),
              ArrivioCard(
                padding: EdgeInsets.zero,
                borderRadius: 16,
                child: Material(
                  type: MaterialType.transparency,
                  child: Column(
                    children: [
                    _InfoRow(
                      label: 'Home Place',
                      value: profile.homeDestination?.name ?? 'Not set',
                    ),
                    const Divider(height: 1, color: AppColors.divider),
                    _InfoRow(
                      label: 'College / Work',
                      value: profile.workOrCollegeDestination?.name ?? 'Not set',
                    ),
                    const Divider(height: 1, color: AppColors.divider),
                    _InfoRow(
                      label: 'Completed Journeys',
                      value: '${state.journeyHistory.length}',
                    ),
                  ],
                ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'SHORTCUTS',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: AppColors.secondaryText,
                ),
              ),
              const SizedBox(height: 8),
              ArrivioCard(
                padding: EdgeInsets.zero,
                borderRadius: 16,
                child: Material(
                  type: MaterialType.transparency,
                  child: Column(
                    children: [
                    ListTile(
                      leading: Icon(
                        Icons.person_outline_rounded,
                        color: AppColors.primary,
                      ),
                      title: const Text('Personal Information & Places'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const PersonalInfoScreen(),
                        ),
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.divider),
                    ListTile(
                      leading: Icon(
                        Icons.bookmark_border_rounded,
                        color: AppColors.primary,
                      ),
                      title: const Text('Saved Places'),
                      subtitle: Text('${state.savedDestinations.length} saved'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const SavedDestinationsScreen(),
                        ),
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.divider),
                    ListTile(
                      leading: Icon(
                        Icons.history_rounded,
                        color: AppColors.primary,
                      ),
                      title: const Text('Journey History'),
                      subtitle: Text('${state.journeyHistory.length} trips'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const JourneyHistoryScreen(),
                        ),
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.divider),
                    ListTile(
                      leading: Icon(
                        Icons.tune_rounded,
                        color: AppColors.primary,
                      ),
                      title: const Text('App Preferences & Alarm Settings'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const SettingsScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.onSurfaceMuted,
            ),
          ),
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
