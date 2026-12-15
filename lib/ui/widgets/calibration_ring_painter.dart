import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/mova_colors.dart';

/// Ring progres kalibrasi (UI Naomi): lingkaran bergradasi biru→lavender dengan
/// ikon ponsel di tengah. Digambar manual, tanpa aset gambar.
class CalibrationRingPainter extends CustomPainter {
  const CalibrationRingPainter({required this.progress, this.strokeWidth = 16});

  /// 0.0 - 1.0
  final double progress;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final Rect rect = Rect.fromCircle(center: center, radius: radius);

    final Paint track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..color = MovaColors.ringSoft;
    canvas.drawCircle(center, radius, track);

    final Paint fill = Paint()
      ..shader = const LinearGradient(
        colors: <Color>[Color(0xFFF4F8FE), Color(0xFFF7F4FB)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(rect);
    canvas.drawCircle(center, radius - strokeWidth / 2, fill);

    if (progress <= 0) {
      return;
    }

    final Paint arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..shader = const SweepGradient(
        startAngle: 0,
        endAngle: math.pi * 2,
        colors: <Color>[
          MovaColors.ringStrong,
          MovaColors.lavenderDeep,
          MovaColors.ringStrong,
        ],
        transform: GradientRotation(-math.pi / 2),
      ).createShader(rect);

    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * progress.clamp(0.0, 1.0),
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(CalibrationRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.strokeWidth != strokeWidth;
}

/// Ikon ponsel sederhana hasil gambar manual, dipakai di tengah ring.
class PhoneGlyph extends StatelessWidget {
  const PhoneGlyph({super.key, this.size = 56, this.tiltDegrees = 0});

  final double size;
  final double tiltDegrees;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: tiltDegrees * math.pi / 180,
      child: Container(
        width: size * 0.56,
        height: size,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(size * 0.16),
          border: Border.all(color: MovaColors.ringStrong, width: 2.2),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Padding(
              padding: EdgeInsets.only(top: size * 0.09),
              child: Container(
                width: size * 0.18,
                height: size * 0.035,
                decoration: BoxDecoration(
                  color: MovaColors.ringSoft,
                  borderRadius: BorderRadius.circular(size),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.only(bottom: size * 0.07),
              child: Container(
                width: size * 0.2,
                height: size * 0.035,
                decoration: BoxDecoration(
                  color: MovaColors.ringSoft,
                  borderRadius: BorderRadius.circular(size),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ring kalibrasi lengkap: painter + ikon ponsel + persentase + caption.
class CalibrationRing extends StatelessWidget {
  const CalibrationRing({
    required this.progress,
    super.key,
    this.diameter = 220,
    this.caption,
  });

  final double progress;
  final double diameter;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: diameter,
      height: diameter,
      child: CustomPaint(
        painter: CalibrationRingPainter(progress: progress),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              PhoneGlyph(size: diameter * 0.3),
              const SizedBox(height: 12),
              Text(
                '${(progress * 100).round()}%',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: MovaColors.textPrimary,
                ),
              ),
              if (caption != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    caption!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: MovaColors.textSecondary,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
