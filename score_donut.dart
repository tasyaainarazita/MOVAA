import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/mova_colors.dart';

/// Donut ring untuk skor posisi (UI Naomi).
class ScoreDonut extends StatelessWidget {
  const ScoreDonut({
    required this.score,
    super.key,
    this.diameter = 96,
    this.label,
  });

  /// Skor 0-100.
  final int score;
  final double diameter;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: diameter,
      height: diameter,
      child: CustomPaint(
        painter: _DonutPainter(progress: (score / 100).clamp(0.0, 1.0)),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                '$score',
                style: TextStyle(
                  fontSize: diameter * 0.26,
                  fontWeight: FontWeight.w800,
                  color: MovaColors.textPrimary,
                ),
              ),
              Text(
                label ?? 'skor',
                style: TextStyle(
                  fontSize: diameter * 0.11,
                  color: MovaColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const double stroke = 11;
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = (math.min(size.width, size.height) - stroke) / 2;
    final Rect rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = MovaColors.ringSoft,
    );

    if (progress <= 0) {
      return;
    }

    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..shader = const LinearGradient(
          colors: <Color>[MovaColors.ringStrong, MovaColors.lavenderDeep],
          begin: Alignment.topCenter,
          end: Alignment.bottomRight,
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_DonutPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
