import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../models/destination.dart';
import '../../state/app_state.dart';
import '../../widgets/custom_buttons.dart';
import '../destination/destination_search_screen.dart';

class PersonalInfoScreen extends StatefulWidget {
  const PersonalInfoScreen({super.key});

  @override
  State<PersonalInfoScreen> createState() => _PersonalInfoScreenState();
}

class _PersonalInfoScreenState extends State<PersonalInfoScreen> {
  late final TextEditingController _nameController;
  Destination? _home;
  Destination? _work;
  Destination? _frequent;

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

  Future<void> _pick(String title, ValueChanged<Destination> onPicked) async {
    final dest = await Navigator.of(context).push<Destination>(
      MaterialPageRoute(
        builder: (_) => DestinationSearchScreen(
          title: title,
          returnSelectionOnly: true,
        ),
      ),
    );
    if (dest != null) onPicked(dest);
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
          _slotCard(
            title: 'Home Destination',
            dest: _home,
            icon: Icons.home_rounded,
            onPick: () => _pick('Pick Home', (d) {
              setState(() => _home = d.copyWith(category: DestinationCategory.home));
            }),
            onClear: () => setState(() => _home = null),
          ),
          const SizedBox(height: 12),
          _slotCard(
            title: 'College / Workplace',
            dest: _work,
            icon: Icons.work_rounded,
            onPick: () => _pick('Pick College / Work', (d) {
              setState(() => _work = d.copyWith(category: DestinationCategory.work));
            }),
            onClear: () => setState(() => _work = null),
          ),
          const SizedBox(height: 12),
          _slotCard(
            title: 'Frequent Destination',
            dest: _frequent,
            icon: Icons.star_rounded,
            onPick: () => _pick('Pick Frequent Stop', (d) {
              setState(() => _frequent = d.copyWith(category: DestinationCategory.favourite, isFavourite: true));
            }),
            onClear: () => setState(() => _frequent = null),
          ),
          const SizedBox(height: 28),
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
    required VoidCallback onPick,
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
          dest?.name ?? 'Not set',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dest != null)
              IconButton(
                icon: const Icon(Icons.close_rounded, size: 18),
                onPressed: onClear,
              ),
            IconButton(
              icon: const Icon(Icons.edit_location_alt_rounded, color: AppColors.primary),
              onPressed: onPick,
            ),
          ],
        ),
        onTap: onPick,
      ),
    );
  }
}
