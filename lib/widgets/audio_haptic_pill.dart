import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

class AudioHapticPill extends StatefulWidget {
  final String text;
  final bool isTriggered;

  const AudioHapticPill({
    super.key,
    this.text = 'LOUD RING & STRONG VIBRATION ACTIVE',
    this.isTriggered = true,
  });

  @override
  State<AudioHapticPill> createState() => _AudioHapticPillState();
}

class _AudioHapticPillState extends State<AudioHapticPill>
    with SingleTickerProviderStateMixin {
  late AnimationController _equalizerController;

  @override
  void initState() {
    super.initState();
    _equalizerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _equalizerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _equalizerController,
      builder: (context, child) {
        final val = _equalizerController.value;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: AppColors.outlineVariant.withOpacity(0.6),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 10,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Ping Beacon
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary,
                      blurRadius: 8,
                      spreadRadius: 2,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // Animated Sound Equalizer Bars
              if (widget.isTriggered) ...[
                Row(
                  children: [
                    _buildBar(6 + 8 * val),
                    const SizedBox(width: 2),
                    _buildBar(14 - 8 * val),
                    const SizedBox(width: 2),
                    _buildBar(8 + 6 * (1 - val)),
                    const SizedBox(width: 2),
                    _buildBar(12 * val),
                  ],
                ),
                const SizedBox(width: 8),
              ],

              // Label
              Text(
                widget.text,
                style: AppTypography.labelMd.copyWith(
                  color: AppColors.onSurface,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBar(double height) {
    return Container(
      width: 2.5,
      height: height.clamp(4.0, 16.0),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}
