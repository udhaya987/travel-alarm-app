import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/distance_formatter.dart';
import '../../models/destination.dart';
import '../../models/journey.dart';
import '../../services/location_service.dart';
import '../../services/notification_service.dart';
import '../../state/app_state.dart';
import '../../widgets/arrivio_card.dart';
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
  bool _locationDialogOpen = false;
  bool _userDismissedLocationPrompt = false;
  bool _dismissedUpdateBanner = false;
  bool _exitDialogOpen = false;
  StreamSubscription<void>? _exitNavSub;
  int _tabIndex = 1;
  DateTime? _lastBackPress;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _exitNavSub = NotificationService.instance.onExitNavigationRequested.listen((_) {
      if (mounted && !_exitDialogOpen) {
        _confirmExitNavigationFromHome();
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _checkLocationOnEntry();
      if (!mounted) return;
      final pending = await NotificationService.instance.consumePendingExitRequest();
      if (pending && mounted && !_exitDialogOpen) {
        await _confirmExitNavigationFromHome();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _exitNavSub?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    final appState = context.read<AppState>();
    if (state == AppLifecycleState.resumed) {
      appState.setAppInBackground(false);
      _handleAppResumed();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      appState.setAppInBackground(true);
    }
  }

  Future<void> _confirmExitNavigationFromHome() async {
    final appState = context.read<AppState>();
    if (appState.journeyStatus != JourneyStatus.tracking &&
        appState.journeyStatus != JourneyStatus.snoozed &&
        appState.journeyStatus != JourneyStatus.ringing) {
      return;
    }
    if (_exitDialogOpen) return;
    _exitDialogOpen = true;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Exit navigation?'),
        content: const Text(
          'Stop background GPS tracking and turn off the wake-up alarm for this destination?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Exit navigation'),
          ),
        ],
      ),
    );
    _exitDialogOpen = false;
    if (confirmed == true && mounted) {
      await appState.dismissAndCompleteJourney(arrivedSafely: false);
    }
  }

  Future<void> _handleAppResumed() async {
    final appState = context.read<AppState>();
    await appState.refreshLocationPermissionAndFix();
    if (!mounted) return;
    if (appState.permissionState == LocationPermissionState.grantedAlways ||
        appState.permissionState == LocationPermissionState.grantedWhileInUse) {
      _userDismissedLocationPrompt = false;
      return;
    }
    if (appState.permissionState == LocationPermissionState.serviceDisabled &&
        !_locationDialogOpen &&
        !_userDismissedLocationPrompt) {
      await _showTurnOnLocationDialog();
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
    if (_locationDialogOpen || !mounted) return;
    _locationDialogOpen = true;
    try {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: Icon(Icons.location_on_rounded, color: AppColors.primary, size: 36),
          title: const Text('Turn On Location'),
          content: const Text(
            'DestAlert needs your device GPS turned on to track your distance and wake you up before your destination.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                _userDismissedLocationPrompt = true;
                Navigator.of(ctx).pop();
              },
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
    } finally {
      _locationDialogOpen = false;
    }
  }

  Future<void> _showPermissionSettingsDialog() async {
    if (_locationDialogOpen || !mounted) return;
    _locationDialogOpen = true;
    try {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.location_off_rounded, color: AppColors.gpsFair, size: 36),
          title: const Text('Location Permission Needed'),
          content: const Text(
            'Location permission is currently disabled. Please allow Location access in App Settings so DestAlert can wake you before your stop.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                _userDismissedLocationPrompt = true;
                Navigator.of(ctx).pop();
              },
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
    } finally {
      _locationDialogOpen = false;
    }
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
        final selected = state.selectedDestination;
        final isActiveJourney = state.journeyStatus == JourneyStatus.tracking ||
            state.journeyStatus == JourneyStatus.paused ||
            state.journeyStatus == JourneyStatus.ringing ||
            state.journeyStatus == JourneyStatus.snoozed;

        final isLandscape =
            MediaQuery.orientationOf(context) == Orientation.landscape;
        final mainTabContent = SafeArea(
          left: !isLandscape,
          child: switch (_tabIndex) {
            0 => const SavedDestinationsScreen(),
            2 => const JourneyHistoryScreen(),
            3 => const UserProfileScreen(),
            _ => RefreshIndicator(
                onRefresh: state.refreshLocationPermissionAndFix,
                child: ListView(
                  cacheExtent: 1000,
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
                  children: [
                    // Header
                    Padding(
                      padding: const EdgeInsets.only(top: 4, bottom: 2),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const TravelAlarmLogo(size: 42),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _greeting(state.profile.displayName),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    height: 1.2,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                const Text(
                                  'Ready for your journey?',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.lavenderBorder),
                        ),
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          tooltip: 'Settings',
                          icon: const Icon(
                            Icons.settings_outlined,
                            size: 20,
                            color: AppColors.textPrimary,
                          ),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const SettingsScreen()),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const UserProfileScreen()),
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.lavenderBorder),
                          ),
                          child: CircleAvatar(
                            radius: 18,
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
                      ),
                    ],
                  ),
                  ),
                  const SizedBox(height: 12),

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

                  // Unified Stitch Focal Card: Where are you going?
                  ArrivioCard(
                    padding: const EdgeInsets.all(16),
                    borderRadius: 16,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Where are you going?',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.1,
                            color: AppColors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceSubtle,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.divider),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.my_location_rounded,
                                color: AppColors.brandBlue,
                                size: 18,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Current location',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.onSurfaceMuted,
                                      ),
                                    ),
                                    Text(
                                      state.currentPosition != null
                                          ? '${state.currentPosition!.latitude.toStringAsFixed(4)}, ${state.currentPosition!.longitude.toStringAsFixed(4)}'
                                          : 'Acquiring GPS location...',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.onSurface,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        InkWell(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const DestinationSearchScreen(),
                            ),
                          ),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.divider),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.search_rounded,
                                  color: AppColors.brandBlue,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    selected?.name ?? 'Search destination or stop',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: selected == null
                                          ? AppColors.onSurfaceMuted
                                          : AppColors.onSurface,
                                      fontWeight: selected == null
                                          ? FontWeight.w400
                                          : FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.arrow_forward_rounded,
                                  color: AppColors.onSurfaceMuted,
                                  size: 18,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        InkWell(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const MapSelectionScreen(),
                            ),
                          ),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                            decoration: BoxDecoration(
                              color: AppColors.cyanTint.withValues(alpha: 0.7),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.map_outlined,
                                  color: AppColors.primary,
                                  size: 18,
                                ),
                                const SizedBox(width: 10),
                                const Expanded(
                                  child: Text(
                                    'Select on Map',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.onCyanTint,
                                    ),
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: AppColors.primary,
                                  size: 20,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (selected != null) ...[
                          const SizedBox(height: 8),
                          InkWell(
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const MapSelectionScreen(),
                              ),
                            ),
                            borderRadius: BorderRadius.circular(10),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.pin_drop_rounded,
                                    size: 15,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      '${selected.latitude.toStringAsFixed(4)}, ${selected.longitude.toStringAsFixed(4)} • Adjust on map',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Alarm distance',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: AppColors.onSurfaceMuted,
                              ),
                            ),
                            Row(
                              children: [
                                Text(
                                  state.settings.alarmDistanceMeters >= 1000
                                      ? '${(state.settings.alarmDistanceMeters / 1000).toStringAsFixed(state.settings.alarmDistanceMeters % 1000 == 0 ? 0 : 1)} km'
                                      : '${state.settings.alarmDistanceMeters} m',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                InkWell(
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => const AlarmDistanceScreen(),
                                    ),
                                  ),
                                  child: Text(
                                    'Customize',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        DistanceSelector(
                          selectedMeters: state.settings.alarmDistanceMeters,
                          showSlider: false,
                          onChanged: (meters) {
                            state.updateSettings(
                              state.settings.copyWith(
                                alarmDistanceMeters: meters,
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 14),
                        PrimaryPillButton(
                          label: 'Start Journey',
                          icon: Icons.navigation_rounded,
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
                                builder: (_) =>
                                    const JourneyConfirmationScreen(),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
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
            },
        );
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            if (_tabIndex != 1) {
              setState(() => _tabIndex = 1);
              return;
            }
            final now = DateTime.now();
            if (_lastBackPress != null &&
                now.difference(_lastBackPress!) < const Duration(seconds: 2)) {
              SystemNavigator.pop();
              return;
            }
            _lastBackPress = now;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Press back again to exit'),
                duration: Duration(seconds: 2),
              ),
            );
          },
          child: Scaffold(
            backgroundColor: AppColors.background,
            body: isLandscape
                ? Row(
                    children: [
                      SafeArea(
                        right: false,
                        child: NavigationRail(
                          selectedIndex: _tabIndex,
                          onDestinationSelected: (idx) =>
                              setState(() => _tabIndex = idx),
                          labelType: NavigationRailLabelType.all,
                          backgroundColor: AppColors.surface,
                          indicatorColor: AppColors.cyanTint,
                          selectedIconTheme:
                              IconThemeData(color: AppColors.primary),
                          selectedLabelTextStyle: TextStyle(
                            color: AppColors.primary,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                          unselectedLabelTextStyle: const TextStyle(
                            color: AppColors.onSurfaceMuted,
                            fontSize: 11,
                          ),
                          destinations: const [
                            NavigationRailDestination(
                              icon: Icon(Icons.bookmark_border_rounded),
                              selectedIcon: Icon(Icons.bookmark_rounded),
                              label: Text(
                                'Saved Places',
                                textAlign: TextAlign.center,
                              ),
                            ),
                            NavigationRailDestination(
                              icon: Icon(Icons.home_outlined),
                              selectedIcon: Icon(Icons.home_rounded),
                              label: Text('Home'),
                            ),
                            NavigationRailDestination(
                              icon: Icon(Icons.history_rounded),
                              selectedIcon: Icon(Icons.history_rounded),
                              label: Text('History'),
                            ),
                            NavigationRailDestination(
                              icon: Icon(Icons.person_outline_rounded),
                              selectedIcon: Icon(Icons.person_rounded),
                              label: Text('Profile'),
                            ),
                          ],
                        ),
                      ),
                      const VerticalDivider(width: 1, color: AppColors.divider),
                      Expanded(child: mainTabContent),
                    ],
                  )
                : mainTabContent,
            bottomNavigationBar: isLandscape
                ? null
                : Container(
                    decoration: const BoxDecoration(
                      border: Border(
                        top: BorderSide(color: AppColors.lavenderBorder),
                      ),
                    ),
                    child: NavigationBar(
                      height: 64,
                      selectedIndex: _tabIndex,
                      onDestinationSelected: (idx) =>
                          setState(() => _tabIndex = idx),
                      destinations: const [
                        NavigationDestination(
                          icon: Icon(Icons.bookmark_border_rounded),
                          selectedIcon: Icon(Icons.bookmark_rounded),
                          label: 'Saved Places',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.home_outlined),
                          selectedIcon: Icon(Icons.home_rounded),
                          label: 'Home',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.history_rounded),
                          selectedIcon: Icon(Icons.history_rounded),
                          label: 'History',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.person_outline_rounded),
                          selectedIcon: Icon(Icons.person_rounded),
                          label: 'Profile',
                        ),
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
