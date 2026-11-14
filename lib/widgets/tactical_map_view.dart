import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

class TacticalMapView extends StatefulWidget {
  final double height;
  final bool showControls;
  final bool interactive;
  final String destinationName;
  final int triggerRadiusMeters;
  final VoidCallback? onTap;

  const TacticalMapView({
    super.key,
    this.height = 340,
    this.showControls = true,
    this.interactive = true,
    this.destinationName = 'Chennai Central',
    this.triggerRadiusMeters = 500,
    this.onTap,
  });

  @override
  State<TacticalMapView> createState() => _TacticalMapViewState();
}

class _TacticalMapViewState extends State<TacticalMapView>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  double _zoom = 1.0;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose) {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: widget.height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.outlineVariant.withOpacity(0.6),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            // Custom Painter Tactical Grid and Map features
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  return CustomPaint(
                    painter: _TacticalMapPainter(
                      pulseValue: _pulseController.value,
                      zoom: _zoom,
                      radiusMeters: widget.triggerRadiusMeters,
                    ),
                  );
                },
              ),
            ),

            // Subtle dark tactical gradient overlay for contrast
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.surface.withOpacity(0.7),
                      Colors.transparent,
                      AppColors.surface.withOpacity(0.5),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),

            // Top-left GPS Status HUD Chip
            Positioned(
              top: 12,
              left: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer.withOpacity(0.92),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppColors.outlineVariant.withOpacity(0.7),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 6,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.secondary,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.secondary,
                            blurRadius: 6,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'GPS ±8m • High Precision',
                      style: AppTypography.labelMd.copyWith(
                        color: AppColors.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Top-right Map Controls (Recenter & Zoom)
            if (widget.showControls)
              Positioned(
                top: 12,
                right: 12,
                child: Column(
                  children: [
                    _buildHudButton(
                      icon: Icons.my_location,
                      tooltip: 'Center Location',
                      onPressed: () {
                        setState(() {
                          _zoom = 1.0;
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerHigh.withOpacity(0.9),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.outlineVariant.withOpacity(0.7),
                        ),
                      ),
                      child: Column(
                        children: [
                          _buildHudButton(
                            icon: Icons.add,
                            tooltip: 'Zoom In',
                            onPressed: () {
                              setState(() {
                                _zoom = (_zoom + 0.15).clamp(0.8, 1.8);
                              });
                            },
                          ),
                          Container(
                            height: 1,
                            width: 24,
                            color: AppColors.outlineVariant.withOpacity(0.4),
                          ),
                          _buildHudButton(
                            icon: Icons.remove,
                            tooltip: 'Zoom Out',
                            onPressed: () {
                              setState(() {
                                _zoom = (_zoom - 0.15).clamp(0.8, 1.8);
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

            // Commuter Label Pill
            Positioned(
              left: 48,
              bottom: 40,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerHigh.withOpacity(0.9),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.outlineVariant),
                ),
                child: Text(
                  'You (In Transit)',
                  style: AppTypography.labelMd.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

            // Destination Pin Tag & Badge
            Positioned(
              right: 60,
              top: 50,
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withOpacity(0.4),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.notifications_active,
                          size: 14,
                          color: AppColors.onPrimary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${widget.triggerRadiusMeters}m Wake Zone',
                          style: AppTypography.labelMd.copyWith(
                            color: AppColors.onPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withOpacity(0.5),
                          blurRadius: 12,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.location_on,
                      color: AppColors.onPrimary,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHudButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: 20,
            color: AppColors.onSurface,
          ),
        ),
      ),
    );
  }
}

class _TacticalMapPainter extends CustomPainter {
  final double pulseValue;
  final double zoom;
  final int radiusMeters;

  _TacticalMapPainter({
    required this.pulseValue,
    required this.zoom,
    required this.radiusMeters,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Grid Background (Tactical map grid lines)
    final gridPaint = Paint()
      ..color = AppColors.outlineVariant.withOpacity(0.15)
      ..strokeWidth = 1.0;

    const spacing = 36.0;
    for (double x = 0; x < w; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, h), gridPaint);
    }
    for (double y = 0; y < h; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(w, y), gridPaint);
    }

    // 2. Tactical Water Body / Canal line
    final waterPaint = Paint()
      ..color = const Color(0xFF132F4C).withOpacity(0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16.0
      ..strokeCap = StrokeCap.round;

    final canalPath = Path()
      ..moveTo(0, h * 0.4)
      ..cubicTo(w * 0.3, h * 0.35, w * 0.6, h * 0.55, w, h * 0.3);
    canvas.drawPath(canalPath, waterPaint);

    // 3. Arterial Roads
    final roadPaint = Paint()
      ..color = AppColors.surfaceContainerHigh.withOpacity(0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.0;

    canvas.drawLine(Offset(0, h * 0.7), Offset(w, h * 0.7), roadPaint);
    canvas.drawLine(Offset(w * 0.5, 0), Offset(w * 0.5, h), roadPaint);

    // 4. Origin & Target coordinates
    final origin = Offset(w * 0.22, h * 0.75);
    final target = Offset(w * 0.76, h * 0.28);

    // 5. Geofence Circle with radial gradient fill & dashed border
    final geofenceRadius = (radiusMeters / 10.0 * zoom).clamp(40.0, 95.0);
    final geofenceFill = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.primary.withOpacity(0.35),
          AppColors.secondary.withOpacity(0.18),
          AppColors.primary.withOpacity(0.0),
        ],
        stops: const [0.0, 0.7, 1.0],
      ).createShader(Rect.fromCircle(center: target, radius: geofenceRadius));

    canvas.drawCircle(target, geofenceRadius, geofenceFill);

    final geofenceBorder = Paint()
      ..color = AppColors.primary.withOpacity(0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    canvas.drawCircle(target, geofenceRadius, geofenceBorder);

    // Outer faint dashed boundary
    final outerBorder = Paint()
      ..color = AppColors.secondary.withOpacity(0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawCircle(target, geofenceRadius + 6, outerBorder);

    // 6. Polyline Trajectory (Curved track with gradient)
    final routePath = Path()
      ..moveTo(origin.dx, origin.dy)
      ..cubicTo(
        w * 0.35,
        h * 0.65,
        w * 0.55,
        h * 0.45,
        target.dx,
        target.dy,
      );

    final routePaint = Paint()
      ..shader = const LinearGradient(
        colors: [AppColors.secondary, AppColors.primary],
      ).createShader(Rect.fromPoints(origin, target))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(routePath, routePaint);

    // 7. Pulse animation on origin (Commuter)
    final pulsePaint = Paint()
      ..color = AppColors.secondary.withOpacity(0.5 * (1.0 - pulseValue))
      ..style = PaintingStyle.fill;

    canvas.drawCircle(origin, 10 + 16 * pulseValue, pulsePaint);

    final originCorePaint = Paint()
      ..color = AppColors.secondary
      ..style = PaintingStyle.fill;
    canvas.drawCircle(origin, 8, originCorePaint);
  }

  @override
  bool shouldRepaint(covariant _TacticalMapPainter oldDelegate) {
    return oldDelegate.pulseValue != pulseValue ||
        oldDelegate.zoom != zoom ||
        oldDelegate.radiusMeters != radiusMeters;
  }
}
