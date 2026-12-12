import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';

class TravelAlarmLogo extends StatelessWidget {
  const TravelAlarmLogo({
    super.key,
    this.size = 64,
    this.showBackground = true,
  });

  final double size;
  final bool showBackground;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _TravelAlarmLogoPainter(showBackground: showBackground),
      ),
    );
  }
}

class _TravelAlarmLogoPainter extends CustomPainter {
  _TravelAlarmLogoPainter({required this.showBackground});

  final bool showBackground;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    if (showBackground) {
      final bgPaint = Paint()..color = AppColors.lavenderContainer;
      final borderPaint = Paint()
        ..color = AppColors.lavenderBorder
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.025;
      final rrect = RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.04, h * 0.04, w * 0.92, h * 0.92),
        Radius.circular(w * 0.28),
      );
      canvas.drawRRect(rrect, bgPaint);
      canvas.drawRRect(rrect, borderPaint);
    }

    // Subtle travel motion arc behind pin
    final arcPaint = Paint()
      ..color = AppColors.secondary.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.045
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.45), width: w * 0.68, height: h * 0.68),
      math.pi * 1.12,
      math.pi * 0.76,
      false,
      arcPaint,
    );

    // Location Pin body
    final pinPath = Path()
      ..moveTo(w * 0.5, h * 0.84)
      ..cubicTo(w * 0.30, h * 0.64, w * 0.24, h * 0.52, w * 0.24, h * 0.40)
      ..arcToPoint(
        Offset(w * 0.76, h * 0.40),
        radius: Radius.circular(w * 0.26),
        clockwise: true,
      )
      ..cubicTo(w * 0.76, h * 0.52, w * 0.70, h * 0.64, w * 0.5, h * 0.84)
      ..close();

    final pinPaint = Paint()..color = AppColors.primary;
    canvas.drawPath(pinPath, pinPaint);

    // Alarm Bell dome inside pin
    final bellPaint = Paint()..color = Colors.white;
    final bellPath = Path()
      ..moveTo(w * 0.39, h * 0.47)
      ..lineTo(w * 0.39, h * 0.38)
      ..arcToPoint(
        Offset(w * 0.61, h * 0.38),
        radius: Radius.circular(w * 0.11),
        clockwise: true,
      )
      ..lineTo(w * 0.61, h * 0.47)
      ..lineTo(w * 0.64, h * 0.50)
      ..lineTo(w * 0.36, h * 0.50)
      ..close();
    canvas.drawPath(bellPath, bellPaint);

    // Bell clapper dot (GPS Emerald)
    final clapperPaint = Paint()..color = AppColors.gpsGood;
    canvas.drawCircle(Offset(w * 0.5, h * 0.535), w * 0.035, clapperPaint);

    // Top bell crown
    canvas.drawCircle(Offset(w * 0.5, h * 0.245), w * 0.032, bellPaint);
  }

  @override
  bool shouldRepaint(covariant _TravelAlarmLogoPainter oldDelegate) =>
      oldDelegate.showBackground != showBackground;
}
