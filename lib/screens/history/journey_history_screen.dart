import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/distance_formatter.dart';
import '../../state/app_state.dart';

class JourneyHistoryScreen extends StatelessWidget {
  const JourneyHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, state, _) {
        return Scaffold(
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
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: state.journeyHistory.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = state.journeyHistory[index];
                    final mins = item.duration.inMinutes.clamp(1, 9999);
                    final dateStr =
                        '${item.completedAt.year}-${item.completedAt.month.toString().padLeft(2, '0')}-${item.completedAt.day.toString().padLeft(2, '0')}';
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppColors.lavenderContainer,
                          child: Icon(
                            item.arrivedSafely ? Icons.check_rounded : Icons.stop_rounded,
                            color: item.arrivedSafely ? AppColors.gpsGood : AppColors.textSecondary,
                          ),
                        ),
                        title: Text(
                          item.destination.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '$dateStr • ${DistanceFormatter.formatMeters(item.totalDistanceMeters)} • ${DistanceFormatter.formatDurationMinutes(mins)}',
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: const Icon(Icons.replay_rounded, color: AppColors.primary),
                        onTap: () {
                          state.selectDestination(item.destination);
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
