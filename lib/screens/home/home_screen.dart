import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/distance_formatter.dart';
import '../../models/destination.dart';
import '../../models/journey.dart';
import '../../services/location_service.dart';
import '../../state/app_state.dart';
import '../../widgets/custom_buttons.dart';
import '../../widgets/destination_cards.dart';
import '../../widgets/distance_selector.dart';
import '../../widgets/travel_alarm_logo.dart';
import '../destination/alarm_distance_screen.dart';
import '../destination/destination_search_screen.dart';
import '../destination/map_selection_screen.dart';
import '../destination/saved_destinations_screen.dart';
import '../history/journey_history_screen.dart';
import '../profile/user_profile_screen.dart';
import '../settings/settings_screen.dart';
import '../tracking/journey_confirmation_screen.dart';
import '../tracking/live_tracking_screen.dart';
import '../updates/app_update_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  bool _promptedLocationOnEntry = false;
  bool _dismissedUpdateBanner = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkLocationOnEntry());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<AppState>().refreshLocationPermissionAndFix();
    }
  }

  Future<void> _checkLocationOnEntry() async {
    if (_promptedLocationOnEntry || !mounted) return;
    _promptedLocationOnEntry = true;

    final state = context.read<AppState>();
    await state.refreshLocationPermissionAndFix();
    if (!mounted) return;

    final perm = state.permissionState;
    if (perm == LocationPermissionState.serviceDisabled) {
      await _showTurnOnLocationDialog();
    } else if (perm == LocationPermissionState.denied) {
      await state.requestLocationPermission();
      if (mounted && state.permissionState == LocationPermissionState.serviceDisabled) {
        await _showTurnOnLocationDialog();
      }
    } else if (perm == LocationPermissionState.deniedForever) {
      await _showPermissionSettingsDialog();
    }
  }

  Future<void> _showTurnOnLocationDialog() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.location_on_rounded, color: AppColors.primary, size: 36),
        title: const Text('Turn On Location'),
        content: const Text(
          'Arrivio needs your device GPS turned on to track your distance and wake you up before your destination.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Not Now'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await LocationService().openLocationSettings();
            },
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('Turn On'),
          ),
        ],
      ),
    );
  }

  Future<void> _showPermissionSettingsDialog() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.location_off_rounded, color: AppColors.gpsFair, size: 36),
        title: const Text('Location Permission Needed'),
        content: const Text(
          'Location permission is currently disabled. Please allow Location access in App Settings so Arrivio can wake you before your stop.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Later'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await LocationService().openAppSettings();
            },
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  String _greeting(String name) {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning, $name!';
    if (hour < 17) return 'Good afternoon, $name!';
    return 'Good evening, $name!';
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, state, _) {
        final pos = state.currentPosition;
        final gpsReady = state.permissionState == LocationPermissionState.grantedAlways ||
            state.permissionState == LocationPermissionState.grantedWhileInUse;
        final selected = state.selectedDestination;
        final isActiveJourney = state.journeyStatus == JourneyStatus.tracking ||
            state.journeyStatus == JourneyStatus.paused ||
            state.journeyStatus == JourneyStatus.ringing ||
            state.journeyStatus == JourneyStatus.snoozed;

        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            child: RefreshIndicator(
              onRefresh: state.refreshLocationPermissionAndFix,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
                children: [
                  // Header
                  Row(
                    children: [
                      const TravelAlarmLogo(size: 42),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _greeting(state.profile.displayName),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const Text(
                              'Ready for your journey?',
                              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Settings',
                        icon: const Icon(Icons.settings_outlined, color: AppColors.textPrimary),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const SettingsScreen()),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const UserProfileScreen()),
                        ),
                        child: CircleAvatar(
                          radius: 19,
                          backgroundColor: AppColors.lavenderContainer,
                          child: Text(
                            state.profile.initials,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // GPS & Connectivity Pill
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            await state.requestLocationPermission();
                            if (!context.mounted) return;
                            if (state.permissionState ==
                                LocationPermissionState.serviceDisabled) {
                              await _showTurnOnLocationDialog();
                            } else if (state.permissionState ==
                                LocationPermissionState.deniedForever) {
                              await _showPermissionSettingsDialog();
                            }
                          },
                          borderRadius: BorderRadius.circular(30),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(color: AppColors.lavenderBorder),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.circle,
                                  size: 10,
                                  color: !gpsReady
                                      ? AppColors.gpsLost
                                      : (pos != null && pos.accuracy <= 25
                                          ? AppColors.gpsGood
                                          : AppColors.gpsFair),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    !gpsReady
                                        ? 'Tap to enable GPS location'
                                        : (state.gpsSignalLost
                                            ? 'GPS signal lost • Reconnecting...'
                                            : (pos == null
                                                ? 'Acquiring GPS fix...'
                                                : 'GPS Ready • ±${pos.accuracy.round()}m')),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      fontFeatures: [FontFeature.tabularFigures()],
                                    ),
                                  ),
                                ),
                                Container(
                                  margin: const EdgeInsets.only(left: 6),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: state.isOnline
                                        ? AppColors.gpsGood.withValues(alpha: 0.12)
                                        : AppColors.gpsLost.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    state.isOnline ? 'Connected' : 'No Internet',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: state.isOnline
                                          ? AppColors.gpsGood
                                          : AppColors.gpsLost,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (!state.isOnline) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.gpsFair.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: AppColors.gpsFair.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.wifi_off_rounded,
                            color: AppColors.gpsFair,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'Internet connection is required to search for destinations and retrieve accurate route information. Please turn on your internet connection.',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textPrimary,
                                height: 1.35,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: () => state.checkInternetNow(),
                            child: const Text(
                              'RETRY',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  if (isActiveJourney && selected != null) ...[
                    _activeJourneyBanner(context, state, selected),
                    const SizedBox(height: 16),
                  ],

                  if (state.latestUpdateResult?.updateAvailable == true &&
                      state.latestUpdateResult?.manifest != null &&
                      (!_dismissedUpdateBanner ||
                          state.latestUpdateResult!.isMandatory)) ...[
                    _updateReminderBanner(context, state),
                    const SizedBox(height: 16),
                  ],

                  // Destination Search Card (Stitch-inspired focal card)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppColors.lavenderBorder),
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.cardShadow,
                          blurRadius: 16,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Where are you heading?',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        InkWell(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const DestinationSearchScreen()),
                          ),
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.lavenderBorder),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.search_rounded, color: AppColors.primary),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    selected?.name ?? 'Search bus stop, railway station, city...',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: selected == null
                                          ? AppColors.textMuted
                                          : AppColors.textPrimary,
                                      fontWeight:
                                          selected == null ? FontWeight.w400 : FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute(builder: (_) => const MapSelectionScreen()),
                                ),
                                icon: const Icon(Icons.map_outlined, size: 18),
                                label: const Text('Pick on Map'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const SavedDestinationsScreen(),
                                  ),
                                ),
                                icon: const Icon(Icons.bookmarks_outlined, size: 18),
                                label: const Text('Saved'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Quick Alarm Distance Selector Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppColors.lavenderBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Wake-Up Distance',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => const AlarmDistanceScreen()),
                              ),
                              child: const Text('Customize'),
                            ),
                          ],
                        ),
                        DistanceSelector(
                          selectedMeters: state.settings.alarmDistanceMeters,
                          showSlider: false,
                          onChanged: (meters) {
                            state.updateSettings(
                              state.settings.copyWith(alarmDistanceMeters: meters),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Primary Start CTA
                  PrimaryPillButton(
                    label: 'Start Arrivio',
                    icon: Icons.notifications_active_rounded,
                    onPressed: () {
                      if (selected == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Please select a destination first.'),
                          ),
                        );
                        return;
                      }
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const JourneyConfirmationScreen(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 22),

                  // Quick Shortcuts: Home, College/Work, Favourites
                  if (state.profile.homeDestination != null ||
                      state.profile.workOrCollegeDestination != null ||
                      state.savedDestinations.isNotEmpty) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Quick Destinations',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const SavedDestinationsScreen()),
                          ),
                          child: const Text('See all'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (state.profile.homeDestination != null) ...[
                      DestinationShortcutCard(
                        title: 'Home • ${state.profile.homeDestination!.name}',
                        subtitle: state.profile.homeDestination!.subtitle,
                        icon: Icons.home_rounded,
                        isSelected: selected?.id == state.profile.homeDestination!.id,
                        onTap: () => state.selectDestination(state.profile.homeDestination!),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (state.profile.workOrCollegeDestination != null) ...[
                      DestinationShortcutCard(
                        title: 'Work / College • ${state.profile.workOrCollegeDestination!.name}',
                        subtitle: state.profile.workOrCollegeDestination!.subtitle,
                        icon: Icons.work_rounded,
                        isSelected: selected?.id == state.profile.workOrCollegeDestination!.id,
                        onTap: () =>
                            state.selectDestination(state.profile.workOrCollegeDestination!),
                      ),
                      const SizedBox(height: 8),
                    ],
                    ...state.savedDestinations.take(3).map(
                          (d) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: DestinationShortcutCard(
                              title: d.name,
                              subtitle: d.subtitle.isEmpty
                                  ? '${d.latitude.toStringAsFixed(4)}, ${d.longitude.toStringAsFixed(4)}'
                                  : d.subtitle,
                              icon: iconForCategory(d.category),
                              isSelected: selected?.id == d.id,
                              onTap: () => state.selectDestination(d),
                            ),
                          ),
                        ),
                  ],

                  // Recent Journeys
                  if (state.journeyHistory.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Recent Journeys',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const JourneyHistoryScreen()),
                          ),
                          child: const Text('History'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ...state.journeyHistory.take(2).map(
                          (j) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: DestinationShortcutCard(
                              title: j.destination.name,
                              subtitle:
                                  '${DistanceFormatter.formatMeters(j.totalDistanceMeters)} • Tap to reuse',
                              icon: Icons.history_rounded,
                              onTap: () => state.selectDestination(j.destination),
                            ),
                          ),
                        ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _activeJourneyBanner(
    BuildContext context,
    AppState state,
    Destination selected,
  ) {
    final rem = state.liveRoadDistanceMeters ?? state.remainingDistanceMeters;
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const LiveTrackingScreen()),
      ),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            const Icon(Icons.near_me_rounded, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    state.journeyStatus == JourneyStatus.paused
                        ? 'Journey Paused'
                        : 'Tracking to ${selected.name}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    rem != null
                        ? '${DistanceFormatter.formatMeters(rem)} remaining • Tap to view'
                        : 'Tap to open live tracking',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _updateReminderBanner(BuildContext context, AppState state) {
    final result = state.latestUpdateResult!;
    final manifest = result.manifest!;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.lavenderContainer,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.primary,
            child: const Icon(Icons.system_update_rounded, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.isMandatory
                      ? 'Required Update v${manifest.latestVersion}'
                      : 'Update Available • v${manifest.latestVersion}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  manifest.releaseNotes.isNotEmpty
                      ? manifest.releaseNotes.first
                      : 'New improvements and fixes are ready.',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => AppUpdateScreen(checkResult: result),
                ),
              );
            },
            child: const Text('Update'),
          ),
          if (!result.isMandatory)
            IconButton(
              icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.textMuted),
              onPressed: () => setState(() => _dismissedUpdateBanner = true),
            ),
        ],
      ),
    );
  }
}
