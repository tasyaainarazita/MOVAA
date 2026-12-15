import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../naomi_models.dart';
import '../theme/mova_colors.dart';

/// Hero status circle pada Beranda (UI Naomi): ring progres lembut + wajah
/// minimalis yang berubah sesuai status posisi.
class HeroStatusCircle extends StatelessWidget {
  const HeroStatusCircle({
    required this.status,
    required this.progress,
    super.key,
    this.diameter = 210,
  });

  final HeroStatus status;

  /// Rasio skor sesi (0.0 - 1.0) yang digambar sebagai ring.
  final double progress;

  final double diameter;

  Color get _accent => switch (status) {
        HeroStatus.good => MovaColors.ringStrong,
        HeroStatus.needsAdjustment => MovaColors.warning,
        HeroStatus.paused => MovaColors.lavenderDeep,
      };

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: diameter,
      height: diameter,
      child: CustomPaint(
        painter: _HeroCirclePainter(
          progress: progress.clamp(0.0, 1.0),
          accent: _accent,
          status: status,
        ),
      ),
    );
  }
}

class _HeroCirclePainter extends CustomPainter {
  const _HeroCirclePainter({
    required this.progress,
    required this.accent,
    required this.status,
  });

  final double progress;
  final Color accent;
  final HeroStatus status;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double outerRadius = math.min(size.width, size.height) / 2;
    const double stroke = 12;
    final double ringRadius = outerRadius - stroke / 2;
    final Rect ringRect = Rect.fromCircle(center: center, radius: ringRadius);

    final Paint rayPaint = Paint()
      ..color = accent.withValues(alpha: 0.22)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 12; i++) {
      final double angle = (math.pi * 2 / 12) * i - math.pi / 2;
      final Offset start =
          center + Offset(math.cos(angle), math.sin(angle)) * (ringRadius - 26);
      final Offset end =
          center + Offset(math.cos(angle), math.sin(angle)) * (ringRadius - 18);
      canvas.drawLine(start, end, rayPaint);
    }

    final Paint bubble = Paint()
      ..shader = LinearGradient(
        colors: <Color>[
          accent.withValues(alpha: 0.18),
          MovaColors.lavender.withValues(alpha: 0.22),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(ringRect);
    canvas.drawCircle(center, ringRadius - 30, bubble);

    final Paint track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = MovaColors.ringSoft;
    canvas.drawCircle(center, ringRadius, track);

    final Paint arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = accent;
    canvas.drawArc(ringRect, -math.pi / 2, math.pi * 2 * progress, false, arc);

    _paintFace(canvas, center, ringRadius - 30);
  }

  void _paintFace(Canvas canvas, Offset center, double radius) {
    final Paint ink = Paint()
      ..color = MovaColors.textPrimary
      ..style = PaintingStyle.fill;

    final double eyeOffset = radius * 0.32;
    final double eyeY = center.dy - radius * 0.18;
    final double eyeRadius = radius * 0.075;

    if (status == HeroStatus.paused) {
      final Paint linePaint = Paint()
        ..color = MovaColors.textPrimary
        ..strokeWidth = radius * 0.075
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(center.dx - eyeOffset - eyeRadius, eyeY),
        Offset(center.dx - eyeOffset + eyeRadius, eyeY),
        linePaint,
      );
      canvas.drawLine(
        Offset(center.dx + eyeOffset - eyeRadius, eyeY),
        Offset(center.dx + eyeOffset + eyeRadius, eyeY),
        linePaint,
      );
    } else {
      canvas.drawCircle(Offset(center.dx - eyeOffset, eyeY), eyeRadius, ink);
      canvas.drawCircle(Offset(center.dx + eyeOffset, eyeY), eyeRadius, ink);
    }

    final Paint mouth = Paint()
      ..color = MovaColors.textPrimary
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.08
      ..strokeCap = StrokeCap.round;

    final Rect mouthRect = Rect.fromCenter(
      center: Offset(center.dx, center.dy + radius * 0.18),
      width: radius * 0.75,
      height: radius * 0.5,
    );

    switch (status) {
      case HeroStatus.good:
        canvas.drawArc(mouthRect, math.pi * 0.15, math.pi * 0.7, false, mouth);
      case HeroStatus.needsAdjustment:
        canvas.drawArc(
          mouthRect.translate(0, radius * 0.12),
          -math.pi * 0.85,
          math.pi * 0.7,
          false,
          mouth,
        );
      case HeroStatus.paused:
        canvas.drawLine(
          Offset(center.dx - radius * 0.26, center.dy + radius * 0.3),
          Offset(center.dx + radius * 0.26, center.dy + radius * 0.3),
          mouth,
        );
    }
  }

  @override
  bool shouldRepaint(_HeroCirclePainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.accent != accent ||
      oldDelegate.status != status;
}
