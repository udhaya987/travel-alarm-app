import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/distance_formatter.dart';
import '../../state/app_state.dart';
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
          appBar: AppBar(title: const Text('Your Profile')),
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
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: AppColors.primary,
                      child: Text(
                        profile.initials,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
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
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Default radius: ${DistanceFormatter.formatMeters(state.settings.alarmDistanceMeters.toDouble())}',
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_rounded, color: AppColors.primaryDark),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const PersonalInfoScreen()),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.person_outline_rounded, color: AppColors.primary),
                      title: const Text('Personal Information & Places'),
                      subtitle: const Text('Edit name, Home, College/Work'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const PersonalInfoScreen()),
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.lavenderBorder),
                    ListTile(
                      leading: const Icon(Icons.bookmarks_outlined, color: AppColors.primary),
                      title: const Text('Saved Destinations'),
                      subtitle: Text('${state.savedDestinations.length} saved places'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const SavedDestinationsScreen()),
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.lavenderBorder),
                    ListTile(
                      leading: const Icon(Icons.history_rounded, color: AppColors.primary),
                      title: const Text('Journey History'),
                      subtitle: Text('${state.journeyHistory.length} recorded trips'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const JourneyHistoryScreen()),
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.lavenderBorder),
                    ListTile(
                      leading: const Icon(Icons.settings_outlined, color: AppColors.primary),
                      title: const Text('Alarm & Update Settings'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const SettingsScreen()),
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
}
