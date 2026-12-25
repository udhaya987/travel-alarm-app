import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../state/app_state.dart';
import '../../widgets/arrivio_card.dart';

class AccentThemeScreen extends StatefulWidget {
  const AccentThemeScreen({super.key});

  @override
  State<AccentThemeScreen> createState() => _AccentThemeScreenState();
}

class _AccentThemeScreenState extends State<AccentThemeScreen> {
  double _hue = 208.0;
  double _saturation = 0.85;
  double _lightness = 0.45;

  @override
  void initState() {
    super.initState();
    final active = AppColors.presetForKey(
      context.read<AppState>().settings.themeColorKey,
    );
    final hsl = HSLColor.fromColor(active.primary);
    _hue = hsl.hue;
    _saturation = hsl.saturation.clamp(0.05, 1.0);
    _lightness = hsl.lightness.clamp(0.20, 0.85);
  }

  void _applyCustomHsl(AppState state) {
    final color = HSLColor.fromAHSL(1.0, _hue, _saturation, _lightness).toColor();
    final key = 'custom:${color.toARGB32().toRadixString(16).padLeft(8, '0')}';
    state.setThemeColor(key);
  }

  void _rollRandomColor(AppState state) {
    final rng = math.Random();
    setState(() {
      _hue = rng.nextDouble() * 360.0;
      _saturation = 0.55 + rng.nextDouble() * 0.40;
      _lightness = 0.35 + rng.nextDouble() * 0.30;
    });
    _applyCustomHsl(state);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final currentKey = state.settings.themeColorKey;
    final activePreset = AppColors.presetForKey(currentKey);

    return Scaffold(
      appBar: AppBar(title: const Text('Accent')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          const Text(
            'Choose your accent',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Shape the 3-colour theme used across buttons, highlights, and selections.',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),

          // Live Preview Pill Card
          ArrivioCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: activePreset.lightContainer,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: activePreset.secondary, width: 1.5),
                  ),
                  child: Center(
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: activePreset.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Preview only',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                        ),
                      ),
                      Text(
                        '${activePreset.label} • Buttons & highlights',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: activePreset.primary,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'Accent',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          const Text(
            'App presets',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),

          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 520 ? 4 : 3;
              final spacing = 12.0;
              final itemWidth =
                  (constraints.maxWidth - spacing * (cols - 1)) / cols;
              return Wrap(
                spacing: spacing,
                runSpacing: 14,
                children: AppColors.themePresets.map((preset) {
                  final selected =
                      !currentKey.startsWith('custom:') &&
                      AppColors.presetForKey(currentKey).key == preset.key;
                  return SizedBox(
                    width: itemWidth,
                    child: InkWell(
                      onTap: () {
                        final hsl = HSLColor.fromColor(preset.primary);
                        setState(() {
                          _hue = hsl.hue;
                          _saturation = hsl.saturation.clamp(0.05, 1.0);
                          _lightness = hsl.lightness.clamp(0.20, 0.85);
                        });
                        state.setThemeColor(preset.key);
                      },
                      borderRadius: BorderRadius.circular(18),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AspectRatio(
                            aspectRatio: 1,
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: selected
                                      ? preset.primary
                                      : AppColors.divider,
                                  width: selected ? 2.5 : 1,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Stack(
                                children: [
                                  Column(
                                    children: [
                                      Expanded(
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Container(
                                                color: preset.primaryDark,
                                              ),
                                            ),
                                            Expanded(
                                              child: Container(
                                                color: preset.primary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Expanded(
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Container(
                                                color: preset.secondary,
                                              ),
                                            ),
                                            Expanded(
                                              child: Container(
                                                color: preset.lightContainer,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (selected)
                                    Center(
                                      child: Container(
                                        padding: const EdgeInsets.all(5),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(alpha: 0.92),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          Icons.check_rounded,
                                          size: 18,
                                          color: preset.primaryDark,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            preset.label,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight:
                                  selected ? FontWeight.w800 : FontWeight.w500,
                              color: selected
                                  ? preset.primaryDark
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
          const SizedBox(height: 24),

          // Color Studio
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Color studio',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Drag the dial to choose hue and saturation',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () => _rollRandomColor(state),
                icon: const Icon(Icons.casino_outlined, size: 18),
                label: const Text('Roll color'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  side: const BorderSide(color: AppColors.divider),
                  shape: const StadiumBorder(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          Center(
            child: _HueSaturationWheel(
              hue: _hue,
              saturation: _saturation,
              onChanged: (h, s) {
                setState(() {
                  _hue = h;
                  _saturation = s;
                });
                _applyCustomHsl(state);
              },
            ),
          ),
          const SizedBox(height: 16),

          _SliderRow(
            label: 'Saturation',
            percent: (_saturation * 100).round(),
            value: _saturation,
            min: 0.05,
            max: 1.0,
            activeColor: activePreset.primary,
            onChanged: (val) {
              setState(() => _saturation = val);
              _applyCustomHsl(state);
            },
          ),
          const SizedBox(height: 8),
          _SliderRow(
            label: 'Lightness',
            percent: (_lightness * 100).round(),
            value: _lightness,
            min: 0.20,
            max: 0.85,
            activeColor: activePreset.primary,
            onChanged: (val) {
              setState(() => _lightness = val);
              _applyCustomHsl(state);
            },
          ),
        ],
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.percent,
    required this.value,
    required this.min,
    required this.max,
    required this.activeColor,
    required this.onChanged,
  });

  final String label;
  final int percent;
  final double value;
  final double min;
  final double max;
  final Color activeColor;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              '$percent%',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          activeColor: activeColor,
          inactiveColor: AppColors.divider,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _HueSaturationWheel extends StatelessWidget {
  const _HueSaturationWheel({
    required this.hue,
    required this.saturation,
    required this.onChanged,
  });

  final double hue;
  final double saturation;
  final void Function(double hue, double saturation) onChanged;

  void _handleOffset(Offset localPosition, double size) {
    final radius = size / 2;
    final dx = localPosition.dx - radius;
    final dy = localPosition.dy - radius;
    final dist = math.sqrt(dx * dx + dy * dy);
    final sat = (dist / radius).clamp(0.05, 1.0);
    final angleRad = math.atan2(dy, dx);
    final deg = ((angleRad * 180 / math.pi) + 360.0) % 360.0;
    onChanged(deg, sat);
  }

  @override
  Widget build(BuildContext context) {
    const double wheelSize = 210;
    final radius = wheelSize / 2;
    final angle = hue * math.pi / 180.0;
    final r = saturation * (radius - 10);
    final knobX = radius + r * math.cos(angle);
    final knobY = radius + r * math.sin(angle);

    return GestureDetector(
      onPanDown: (d) => _handleOffset(d.localPosition, wheelSize),
      onPanUpdate: (d) => _handleOffset(d.localPosition, wheelSize),
      child: SizedBox(
        width: wheelSize,
        height: wheelSize,
        child: CustomPaint(
          painter: _ColorWheelPainter(knobOffset: Offset(knobX, knobY)),
        ),
      ),
    );
  }
}

class _ColorWheelPainter extends CustomPainter {
  const _ColorWheelPainter({required this.knobOffset});

  final Offset knobOffset;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final sweepColors = <Color>[
      for (int i = 0; i <= 360; i += 30)
        HSLColor.fromAHSL(1.0, i % 360.0, 1.0, 0.5).toColor(),
    ];
    final huePaint = Paint()
      ..shader = SweepGradient(colors: sweepColors).createShader(rect);
    canvas.drawCircle(center, radius, huePaint);

    final satPaint = Paint()
      ..shader = RadialGradient(
        colors: [Colors.white, Colors.white.withValues(alpha: 0.0)],
      ).createShader(rect);
    canvas.drawCircle(center, radius, satPaint);

    final knobOutline = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;
    final knobFill = Paint()
      ..color = Colors.black.withValues(alpha: 0.25)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(knobOffset, 10, knobFill);
    canvas.drawCircle(knobOffset, 10, knobOutline);
  }

  @override
  bool shouldRepaint(covariant _ColorWheelPainter oldDelegate) =>
      oldDelegate.knobOffset != knobOffset;
}
