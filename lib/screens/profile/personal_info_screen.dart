import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../models/destination.dart';
import '../../state/app_state.dart';
import '../../widgets/custom_buttons.dart';
import '../destination/destination_search_screen.dart';
import '../destination/map_selection_screen.dart';

enum _ProfilePlaceSlot { home, work, frequent }

class PersonalInfoScreen extends StatefulWidget {
  const PersonalInfoScreen({super.key});

  @override
  State<PersonalInfoScreen> createState() => _PersonalInfoScreenState();
}

class _PersonalInfoScreenState extends State<PersonalInfoScreen> {
  late final TextEditingController _nameController;
  final MapController _mapController = MapController();

  Destination? _home;
  Destination? _work;
  Destination? _frequent;
  _ProfilePlaceSlot _activeSlot = _ProfilePlaceSlot.home;

  @override
  void initState() {
    super.initState();
    final profile = context.read<AppState>().profile;
    _nameController = TextEditingController(text: profile.name);
    _home = profile.homeDestination;
    _work = profile.workOrCollegeDestination;
    _frequent = profile.frequentDestination;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _assignToSlot(_ProfilePlaceSlot slot, Destination dest) {
    setState(() {
      switch (slot) {
        case _ProfilePlaceSlot.home:
          _home = dest.copyWith(category: DestinationCategory.home);
        case _ProfilePlaceSlot.work:
          _work = dest.copyWith(category: DestinationCategory.work);
        case _ProfilePlaceSlot.frequent:
          _frequent = dest.copyWith(
            category: DestinationCategory.favourite,
            isFavourite: true,
          );
      }
    });
  }

  void _onTapEmbeddedMap(LatLng latLng) {
    final slotLabel = switch (_activeSlot) {
      _ProfilePlaceSlot.home => 'Home',
      _ProfilePlaceSlot.work => 'Work / College',
      _ProfilePlaceSlot.frequent => 'Frequent Stop',
    };
    final dest = Destination(
      id: 'profile_${_activeSlot.name}_${latLng.latitude.toStringAsFixed(5)}_${latLng.longitude.toStringAsFixed(5)}',
      name: '$slotLabel (${latLng.latitude.toStringAsFixed(4)}, ${latLng.longitude.toStringAsFixed(4)})',
      subtitle: 'Marked on OpenStreetMap',
      latitude: latLng.latitude,
      longitude: latLng.longitude,
    );
    _assignToSlot(_activeSlot, dest);
  }

  Future<void> _pickBySearch(_ProfilePlaceSlot slot, String title) async {
    final dest = await Navigator.of(context).push<Destination>(
      MaterialPageRoute(
        builder: (_) => DestinationSearchScreen(
          title: title,
          returnSelectionOnly: true,
        ),
      ),
    );
    if (dest != null) _assignToSlot(slot, dest);
  }

  Future<void> _pickOnFullMap(_ProfilePlaceSlot slot) async {
    final dest = await Navigator.of(context).push<Destination>(
      MaterialPageRoute(
        builder: (_) => const MapSelectionScreen(returnSelectionOnly: true),
      ),
    );
    if (dest != null) {
      _assignToSlot(slot, dest);
      _mapController.move(LatLng(dest.latitude, dest.longitude), 14);
    }
  }

  Future<void> _save() async {
    final state = context.read<AppState>();
    await state.saveProfile(
      state.profile.copyWith(
        name: _nameController.text.trim(),
        homeDestination: _home,
        clearHome: _home == null,
        workOrCollegeDestination: _work,
        clearWork: _work == null,
        frequentDestination: _frequent,
        clearFrequent: _frequent == null,
      ),
    );
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final pos = context.watch<AppState>().currentPosition;
    final activeDest = switch (_activeSlot) {
      _ProfilePlaceSlot.home => _home,
      _ProfilePlaceSlot.work => _work,
      _ProfilePlaceSlot.frequent => _frequent,
    };
    final mapCenter = activeDest != null
        ? LatLng(activeDest.latitude, activeDest.longitude)
        : (pos != null ? LatLng(pos.latitude, pos.longitude) : const LatLng(13.0827, 80.2707));

    return Scaffold(
      appBar: AppBar(title: const Text('Personal Information')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Your Name',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              hintText: 'Enter your name',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
          ),
          const SizedBox(height: 20),

          // Interactive Map Pin Card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.lavenderBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Mark Location on Map',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                    ),
                    TextButton.icon(
                      onPressed: () => _pickOnFullMap(_activeSlot),
                      icon: const Icon(Icons.open_in_full_rounded, size: 16),
                      label: const Text('Full Map'),
                    ),
                  ],
                ),
                const Text(
                  'Select a place type below, then tap anywhere on the map to pin it:',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Home'),
                      selected: _activeSlot == _ProfilePlaceSlot.home,
                      onSelected: (_) => setState(() => _activeSlot = _ProfilePlaceSlot.home),
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                        color: _activeSlot == _ProfilePlaceSlot.home
                            ? Colors.white
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    ChoiceChip(
                      label: const Text('Work / College'),
                      selected: _activeSlot == _ProfilePlaceSlot.work,
                      onSelected: (_) => setState(() => _activeSlot = _ProfilePlaceSlot.work),
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                        color: _activeSlot == _ProfilePlaceSlot.work
                            ? Colors.white
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    ChoiceChip(
                      label: const Text('Frequent'),
                      selected: _activeSlot == _ProfilePlaceSlot.frequent,
                      onSelected: (_) => setState(() => _activeSlot = _ProfilePlaceSlot.frequent),
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                        color: _activeSlot == _ProfilePlaceSlot.frequent
                            ? Colors.white
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    height: 210,
                    child: Stack(
                      children: [
                        FlutterMap(
                          mapController: _mapController,
                          options: MapOptions(
                            initialCenter: mapCenter,
                            initialZoom: 13,
                            onTap: (_, latLng) => _onTapEmbeddedMap(latLng),
                          ),
                          children: [
                            TileLayer(
                              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'com.travelalarm.travel_alarm_app',
                            ),
                            MarkerLayer(
                              markers: [
                                if (pos != null)
                                  Marker(
                                    point: LatLng(pos.latitude, pos.longitude),
                                    width: 20,
                                    height: 20,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: AppColors.gpsGood,
                                        shape: BoxShape.circle,
                                        border: Border.all(color: Colors.white, width: 2.5),
                                      ),
                                    ),
                                  ),
                                if (_home != null)
                                  Marker(
                                    point: LatLng(_home!.latitude, _home!.longitude),
                                    width: 36,
                                    height: 36,
                                    child: const Icon(
                                      Icons.home_rounded,
                                      color: AppColors.primary,
                                      size: 30,
                                    ),
                                  ),
                                if (_work != null)
                                  Marker(
                                    point: LatLng(_work!.latitude, _work!.longitude),
                                    width: 36,
                                    height: 36,
                                    child: const Icon(
                                      Icons.work_rounded,
                                      color: AppColors.primaryDark,
                                      size: 28,
                                    ),
                                  ),
                                if (_frequent != null)
                                  Marker(
                                    point: LatLng(_frequent!.latitude, _frequent!.longitude),
                                    width: 36,
                                    height: 36,
                                    child: const Icon(
                                      Icons.star_rounded,
                                      color: AppColors.gpsFair,
                                      size: 30,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                        if (pos != null)
                          Positioned(
                            bottom: 10,
                            right: 10,
                            child: FloatingActionButton.small(
                              heroTag: 'profile_center_me',
                              backgroundColor: AppColors.surface,
                              foregroundColor: AppColors.primary,
                              onPressed: () {
                                _mapController.move(LatLng(pos.latitude, pos.longitude), 15);
                              },
                              child: const Icon(Icons.my_location_rounded),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          _slotCard(
            title: 'Home Destination',
            dest: _home,
            icon: Icons.home_rounded,
            onSearch: () => _pickBySearch(_ProfilePlaceSlot.home, 'Search Home'),
            onMap: () => _pickOnFullMap(_ProfilePlaceSlot.home),
            onClear: () => setState(() => _home = null),
          ),
          const SizedBox(height: 12),
          _slotCard(
            title: 'College / Workplace',
            dest: _work,
            icon: Icons.work_rounded,
            onSearch: () => _pickBySearch(_ProfilePlaceSlot.work, 'Search College / Work'),
            onMap: () => _pickOnFullMap(_ProfilePlaceSlot.work),
            onClear: () => setState(() => _work = null),
          ),
          const SizedBox(height: 12),
          _slotCard(
            title: 'Frequent Destination',
            dest: _frequent,
            icon: Icons.star_rounded,
            onSearch: () => _pickBySearch(_ProfilePlaceSlot.frequent, 'Search Frequent Stop'),
            onMap: () => _pickOnFullMap(_ProfilePlaceSlot.frequent),
            onClear: () => setState(() => _frequent = null),
          ),
          const SizedBox(height: 24),
          PrimaryPillButton(
            label: 'Save Changes',
            icon: Icons.check_rounded,
            onPressed: _save,
          ),
        ],
      ),
    );
  }

  Widget _slotCard({
    required String title,
    required Destination? dest,
    required IconData icon,
    required VoidCallback onSearch,
    required VoidCallback onMap,
    required VoidCallback onClear,
  }) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.lavenderContainer,
          child: Icon(icon, color: AppColors.primaryDark),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
        subtitle: Text(
          dest?.name ?? 'Tap map above or search',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dest != null)
              IconButton(
                tooltip: 'Clear',
                icon: const Icon(Icons.close_rounded, size: 18),
                onPressed: onClear,
              ),
            IconButton(
              tooltip: 'Pin on Map',
              icon: const Icon(Icons.map_outlined, color: AppColors.primary),
              onPressed: onMap,
            ),
            IconButton(
              tooltip: 'Search Place',
              icon: const Icon(Icons.search_rounded, color: AppColors.primaryDark),
              onPressed: onSearch,
            ),
          ],
        ),
        onTap: onMap,
      ),
    );
  }
}
