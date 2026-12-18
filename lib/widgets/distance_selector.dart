import 'package:flutter/material.dart';
import '../core/constants/app_constants.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/distance_formatter.dart';

class DistanceSelector extends StatelessWidget {
  const DistanceSelector({
    super.key,
    required this.selectedMeters,
    required this.onChanged,
    this.showSlider = true,
  });

  final int selectedMeters;
  final ValueChanged<int> onChanged;
  final bool showSlider;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: AppConstants.distancePresetsMeters.map((preset) {
            final selected = selectedMeters == preset;
            return ChoiceChip(
              label: Text(DistanceFormatter.formatMeters(preset.toDouble())),
              selected: selected,
              onSelected: (_) => onChanged(preset),
              selectedColor: AppColors.lavenderContainer,
              backgroundColor: AppColors.surface,
              labelStyle: TextStyle(
                color: selected ? AppColors.primaryDark : AppColors.textPrimary,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                fontSize: 13,
              ),
              side: BorderSide(
                color: selected ? AppColors.secondary : AppColors.lavenderBorder,
              ),
              shape: const StadiumBorder(),
            );
          }).toList(),
        ),
        if (showSlider) ...[
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Custom radius',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                DistanceFormatter.formatMeters(selectedMeters.toDouble()),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDark,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          Slider(
            value: selectedMeters
                .clamp(
                  AppConstants.minCustomDistanceMeters,
                  AppConstants.maxCustomDistanceMeters,
                )
                .toDouble(),
            min: AppConstants.minCustomDistanceMeters.toDouble(),
            max: AppConstants.maxCustomDistanceMeters.toDouble(),
            divisions: 99,
            activeColor: AppColors.primary,
            inactiveColor: AppColors.lavenderBorder,
            onChanged: (val) => onChanged((val / 50).round() * 50),
          ),
        ],
      ],
    );
  }
}
