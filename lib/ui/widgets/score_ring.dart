import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/mova_colors.dart';

/// Cincin skor 0..100 dengan angka di tengah.
class ScoreRing extends StatelessWidget {
  const ScoreRing({
    super.key,
    required this.score,
    this.size = 120,
    this.label,
    this.caption,
  });

  final double score; // 0..100
  final double size;
  final String? label;
  final String? caption;

  Color get _color {
    if (score >= 75) return MovaColors.good;
    if (score >= 50) return MovaColors.yellowDark;
    return MovaColors.alert;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(score.clamp(0, 100) / 100, _color),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(score.toStringAsFixed(0),
                  style: TextStyle(
                      fontSize: size * 0.27,
                      fontWeight: FontWeight.w800,
                      color: MovaColors.charcoal,
                      height: 1)),
              if (label != null)
                Text(label!,
                    style: const TextStyle(
                        fontSize: 11.5, color: MovaColors.textMuted)),
            ],
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.progress, this.color);
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - 8;
    final stroke = size.width * 0.085;

    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = MovaColors.surfaceAlt;
    canvas.drawCircle(center, radius, track);

    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.progress != progress || old.color != color;
}
