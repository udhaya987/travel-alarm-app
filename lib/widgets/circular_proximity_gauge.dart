import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

class CircularProximityGauge extends StatefulWidget {
  final double distanceKm;
  final double progress; // 0.0 to 1.0
  final double size;

  const CircularProximityGauge({
    super.key,
    required this.distanceKm,
    required this.progress,
    this.size = 220,
  });

  @override
  State<CircularProximityGauge> createState() => _CircularProximityGaugeState();
}

class _CircularProximityGaugeState extends State<CircularProximityGauge>
    with SingleTickerProviderStateMixin {
  late AnimationController _glowController;

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _glowController,
      builder: (context, child) {
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size(widget.size, widget.size),
                painter: _ProximityArcPainter(
                  progress: widget.progress.clamp(0.0, 1.0),
                  glowFactor: _glowController.value,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'DISTANCE REMAINING',
                    style: AppTypography.labelMd.copyWith(
                      letterSpacing: 1.2,
                      color: AppColors.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.distanceKm < 1.0
                        ? '${(widget.distanceKm * 1000).toInt()}'
                        : widget.distanceKm.toStringAsFixed(1),
                    style: AppTypography.displayLgMobile.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.distanceKm < 1.0 ? 'METRES' : 'KILOMETRES',
                    style: AppTypography.labelLg.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ProximityArcPainter extends CustomPainter {
  final double progress;
  final double glowFactor;

  _ProximityArcPainter({
    required this.progress,
    required this.glowFactor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - 24) / 2;
    const strokeWidth = 12.0;

    // Background track
    final bgPaint = Paint()
      ..color = AppColors.surfaceContainerLowest
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius, bgPaint);

    // Geofence Halo Zone Marker (at 500m / target end)
    final haloPaint = Paint()
      ..color = AppColors.secondary.withOpacity(0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2 + (2 * pi * 0.75),
      2 * pi * 0.25,
      false,
      haloPaint,
    );

    // Glow Shadow
    final glowPaint = Paint()
      ..color = AppColors.primary.withOpacity(0.3 + 0.2 * glowFactor)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth + 4
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    final sweepAngle = 2 * pi * (progress > 0 ? progress : 0.05);

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      sweepAngle,
      false,
      glowPaint,
    );

    // Active Progress Arc
    final activePaint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      sweepAngle,
      false,
      activePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ProximityArcPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.glowFactor != glowFactor;
  }
}
