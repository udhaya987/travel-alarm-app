import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../models/destination.dart';
import '../../state/app_state.dart';
import '../../widgets/destination_cards.dart';
import 'map_selection_screen.dart';

class DestinationSearchScreen extends StatefulWidget {
  const DestinationSearchScreen({
    super.key,
    this.title = 'Search Destination',
    this.returnSelectionOnly = false,
  });

  final String title;
  final bool returnSelectionOnly;

  @override
  State<DestinationSearchScreen> createState() => _DestinationSearchScreenState();
}

class _DestinationSearchScreenState extends State<DestinationSearchScreen> {
  final TextEditingController _controller = TextEditingController();
  List<Destination> _results = const [];
  bool _searching = false;
  String? _error;
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    final q = value.trim();
    if (q.length < 2) {
      if (q.isEmpty) {
        setState(() {
          _results = const [];
          _error = null;
        });
      }
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted && _controller.text.trim() == q) {
        _performSearch();
      }
    });
  }

  Future<void> _performSearch() async {
    final q = _controller.text.trim();
    if (q.isEmpty) return;
    setState(() {
      _searching = true;
      _error = null;
    });
    final res = await context.read<AppState>().searchDestinations(q);
    if (!mounted) return;
    setState(() {
      _searching = false;
      _results = res;
      if (res.isEmpty) {
        _error = 'No matching stops or places found. Try a broader name or pick on the map.';
      }
    });
  }

  void _choose(Destination dest) {
    final state = context.read<AppState>();
    if (widget.returnSelectionOnly) {
      Navigator.of(context).pop(dest);
      return;
    }
    state.selectDestination(dest);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _performSearch(),
                    decoration: InputDecoration(
                      hintText: 'Bus stop, railway station, airport, city...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _controller.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () {
                                _controller.clear();
                                setState(() => _results = const []);
                              },
                            )
                          : null,
                    ),
                    onChanged: _onQueryChanged,
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _searching ? null : _performSearch,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    minimumSize: const Size(68, 52),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _searching
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Find'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: () async {
                if (widget.returnSelectionOnly) {
                  final picked = await Navigator.of(context).push<Destination>(
                    MaterialPageRoute(
                      builder: (_) => const MapSelectionScreen(returnSelectionOnly: true),
                    ),
                  );
                  if (picked != null && mounted) {
                    Navigator.of(context).pop(picked);
                  }
                } else {
                  final confirmed = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(builder: (_) => const MapSelectionScreen()),
                  );
                  if (confirmed == true && mounted) {
                    Navigator.of(context).pop();
                  }
                }
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.cyanTint.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.add_location_alt_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Choose destination on map',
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
            const SizedBox(height: 14),
            if (_error != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.pastelPink.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(_error!, style: const TextStyle(fontSize: 13)),
              ),
            Expanded(
              child: _results.isNotEmpty
                  ? ListView.separated(
                      itemCount: _results.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final dest = _results[index];
                        return DestinationShortcutCard(
                          title: dest.name,
                          subtitle: dest.subtitle.isEmpty
                              ? '${dest.latitude.toStringAsFixed(4)}, ${dest.longitude.toStringAsFixed(4)}'
                              : dest.subtitle,
                          icon: iconForCategory(dest.category),
                          onTap: () => _choose(dest),
                        );
                      },
                    )
                  : ListView(
                      children: [
                        if (state.savedDestinations.isNotEmpty) ...[
                          const Text(
                            'Saved Places',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ...state.savedDestinations.map(
                            (d) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: DestinationShortcutCard(
                                title: d.name,
                                subtitle: d.subtitle,
                                icon: iconForCategory(d.category),
                                onTap: () => _choose(d),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
