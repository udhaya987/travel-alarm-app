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
    final radius = BorderRadius.circular(size * 0.24);
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.06),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: radius,
        border: showBackground
            ? Border.all(color: AppColors.lavenderBorder, width: 1.5)
            : null,
        boxShadow: showBackground
            ? const [
                BoxShadow(
                  color: AppColors.cardShadow,
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.18),
        child: Image.asset(
          'assets/images/app_logo.jpg',
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}
