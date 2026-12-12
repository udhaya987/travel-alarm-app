import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../models/destination.dart';
import '../../state/app_state.dart';
import '../../widgets/destination_cards.dart';
import 'destination_search_screen.dart';

class SavedDestinationsScreen extends StatelessWidget {
  const SavedDestinationsScreen({super.key});

  Future<void> _addDestination(BuildContext context) async {
    final dest = await Navigator.of(context).push<Destination>(
      MaterialPageRoute(
        builder: (_) => const DestinationSearchScreen(
          title: 'Add Saved Destination',
          returnSelectionOnly: true,
        ),
      ),
    );
    if (dest != null && context.mounted) {
      await context.read<AppState>().saveDestination(
            dest.copyWith(isFavourite: true, category: DestinationCategory.favourite),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, state, _) {
        return Scaffold(
          appBar: AppBar(title: const Text('Saved Destinations')),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _addDestination(context),
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add_location_alt_rounded),
            label: const Text('Add Place'),
          ),
          body: state.savedDestinations.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.bookmarks_outlined, size: 52, color: AppColors.secondary),
                        const SizedBox(height: 12),
                        const Text(
                          'No saved destinations yet',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Tap "Add Place" to save your regular bus stops or stations.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: state.savedDestinations.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final dest = state.savedDestinations[index];
                    return Dismissible(
                      key: ValueKey(dest.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        decoration: BoxDecoration(
                          color: AppColors.gpsLost,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: const Icon(Icons.delete_rounded, color: Colors.white),
                      ),
                      onDismissed: (_) => state.deleteSavedDestination(dest.id),
                      child: DestinationShortcutCard(
                        title: dest.name,
                        subtitle: dest.subtitle.isEmpty
                            ? '${dest.latitude.toStringAsFixed(4)}, ${dest.longitude.toStringAsFixed(4)}'
                            : dest.subtitle,
                        icon: iconForCategory(dest.category),
                        onTap: () {
                          state.selectDestination(dest);
                          Navigator.of(context).pop();
                        },
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}
