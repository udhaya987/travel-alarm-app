import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/distance_formatter.dart';
import '../../state/app_state.dart';
import '../../widgets/arrivio_card.dart';

class JourneyHistoryScreen extends StatelessWidget {
  const JourneyHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, state, _) {
        final modeLabel =
            state.settings.transportMode == 'two_wheeler' ? 'Bike' : 'Car';
        return Scaffold(
          backgroundColor: AppColors.surface,
          appBar: AppBar(
            title: const Text('Journey History'),
            actions: [
              if (state.journeyHistory.isNotEmpty)
                TextButton(
                  onPressed: state.clearHistory,
                  child: const Text('Clear'),
                ),
            ],
          ),
          body: state.journeyHistory.isEmpty
              ? const Center(
                  child: Text(
                    'Completed journeys will appear here.',
                    style: TextStyle(color: AppColors.onSurfaceMuted),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: state.journeyHistory.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final item = state.journeyHistory[index];
                    final mins = item.duration.inMinutes.clamp(1, 9999);
                    final dateStr =
                        '${item.completedAt.year}-${item.completedAt.month.toString().padLeft(2, '0')}-${item.completedAt.day.toString().padLeft(2, '0')} '
                        '${item.completedAt.hour.toString().padLeft(2, '0')}:${item.completedAt.minute.toString().padLeft(2, '0')}';

                    return ArrivioCard(
                      padding: const EdgeInsets.all(16),
                      borderRadius: 16,
                      onTap: () {
                        state.selectDestination(item.destination);
                        if (Navigator.of(context).canPop()) {
                          Navigator.of(context).pop();
                        }
                      },
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: AppColors.cyanTint,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  modeLabel == 'Bike'
                                      ? Icons.two_wheeler_rounded
                                      : Icons.directions_car_rounded,
                                  color: AppColors.primary,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.destination.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.onSurface,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      dateStr,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.onSurfaceMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: item.arrivedSafely
                                      ? AppColors.successContainer
                                      : AppColors.errorContainer,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  item.arrivedSafely ? 'Completed' : 'Cancelled',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: item.arrivedSafely
                                        ? AppColors.onSuccessContainer
                                        : AppColors.onErrorContainer,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          const Divider(height: 1, color: AppColors.divider),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _StatCol(label: 'Mode', value: modeLabel),
                              ),
                              Expanded(
                                child: _StatCol(
                                  label: 'Distance',
                                  value: DistanceFormatter.formatMeters(
                                    item.totalDistanceMeters,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: _StatCol(
                                  label: 'Duration',
                                  value:
                                      DistanceFormatter.formatDurationMinutes(
                                    mins,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}

class _StatCol extends StatelessWidget {
  final String label;
  final String value;

  const _StatCol({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.onSurfaceMuted,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.onSurface,
          ),
        ),
      ],
    );
  }
}
