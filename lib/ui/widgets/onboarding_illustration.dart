import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/mova_colors.dart';

/// Ilustrasi kartu onboarding (UI Naomi): gelombang organik pastel + glyph
/// (tunas daun / konteks / hati). Digambar penuh dengan CustomPainter.
class OnboardingIllustration extends StatelessWidget {
  const OnboardingIllustration({required this.variant, super.key});

  /// 0 = Posisi, 1 = Konteks, 2 = Kebiasaan sehat.
  final int variant;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(MovaSizes.cardRadius),
      child: AspectRatio(
        aspectRatio: 1.35,
        child: CustomPaint(painter: _IllustrationPainter(variant: variant)),
      ),
    );
  }
}

class _IllustrationPainter extends CustomPainter {
  const _IllustrationPainter({required this.variant});

  final int variant;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;

    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          colors: <Color>[Color(0xFFEFF3FB), Color(0xFFF3EFF8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(rect),
    );

    _drawWave(
      canvas,
      size,
      heightFactor: 0.62,
      amplitude: size.height * 0.08,
      color: MovaColors.ringSoft.withValues(alpha: 0.85),
      phase: 0,
    );
    _drawWave(
      canvas,
      size,
      heightFactor: 0.74,
      amplitude: size.height * 0.06,
      color: MovaColors.lavender.withValues(alpha: 0.75),
      phase: math.pi / 2,
    );

    switch (variant) {
      case 0:
        _drawSprout(canvas, size);
      case 1:
        _drawContextGlyphs(canvas, size);
      default:
        _drawHeart(canvas, size);
    }
  }

  void _drawWave(
    Canvas canvas,
    Size size, {
    required double heightFactor,
    required double amplitude,
    required Color color,
    required double phase,
  }) {
    final Path path = Path()..moveTo(0, size.height * heightFactor);
    for (double x = 0; x <= size.width; x += 4) {
      final double y = size.height * heightFactor +
          math.sin((x / size.width * math.pi * 2) + phase) * amplitude;
      path.lineTo(x, y);
    }
    path
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _drawSprout(Canvas canvas, Size size) {
    final Offset base = Offset(size.width * 0.5, size.height * 0.68);
    final Paint stem = Paint()
      ..color = MovaColors.good.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round;

    final Path stemPath = Path()
      ..moveTo(base.dx, base.dy)
      ..quadraticBezierTo(
        base.dx - size.width * 0.03,
        base.dy - size.height * 0.16,
        base.dx,
        base.dy - size.height * 0.3,
      );
    canvas.drawPath(stemPath, stem);

    _drawLeaf(
      canvas,
      center: Offset(base.dx - size.width * 0.085, base.dy - size.height * 0.24),
      width: size.width * 0.17,
      height: size.height * 0.14,
      rotation: -0.7,
      color: MovaColors.good.withValues(alpha: 0.55),
    );
    _drawLeaf(
      canvas,
      center: Offset(base.dx + size.width * 0.08, base.dy - size.height * 0.3),
      width: size.width * 0.15,
      height: size.height * 0.12,
      rotation: 0.6,
      color: MovaColors.good.withValues(alpha: 0.4),
    );
  }

  void _drawLeaf(
    Canvas canvas, {
    required Offset center,
    required double width,
    required double height,
    required double rotation,
    required Color color,
  }) {
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(rotation);
    final Path leaf = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(width * 0.5, -height * 0.6, width, 0)
      ..quadraticBezierTo(width * 0.5, height * 0.6, 0, 0)
      ..close();
    canvas
      ..drawPath(leaf, Paint()..color = color)
      ..restore();
  }

  void _drawContextGlyphs(Canvas canvas, Size size) {
    final Paint soft = Paint()
      ..color = MovaColors.ringStrong.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;

    final Offset head = Offset(size.width * 0.38, size.height * 0.34);
    canvas
      ..drawCircle(
        head,
        size.height * 0.05,
        Paint()..color = MovaColors.ringStrong.withValues(alpha: 0.6),
      )
      ..drawLine(
        head + Offset(0, size.height * 0.07),
        head + Offset(0, size.height * 0.2),
        soft,
      )
      ..drawLine(
        head + Offset(0, size.height * 0.2),
        head + Offset(-size.width * 0.05, size.height * 0.32),
        soft,
      )
      ..drawLine(
        head + Offset(0, size.height * 0.2),
        head + Offset(size.width * 0.06, size.height * 0.31),
        soft,
      )
      ..drawLine(
        head + Offset(-size.width * 0.05, size.height * 0.12),
        head + Offset(size.width * 0.05, size.height * 0.14),
        soft,
      );

    final Offset wheelCenter = Offset(size.width * 0.66, size.height * 0.5);
    final double wheelRadius = size.height * 0.1;
    canvas.drawCircle(
      wheelCenter,
      wheelRadius,
      Paint()
        ..color = MovaColors.lavenderDeep.withValues(alpha: 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2,
    );
    for (int i = 0; i < 4; i++) {
      final double angle = math.pi / 2 * i;
      canvas.drawLine(
        wheelCenter,
        wheelCenter + Offset(math.cos(angle), math.sin(angle)) * wheelRadius,
        Paint()
          ..color = MovaColors.lavenderDeep.withValues(alpha: 0.4)
          ..strokeWidth = 2.2,
      );
    }
  }

  void _drawHeart(Canvas canvas, Size size) {
    final Offset center = Offset(size.width * 0.5, size.height * 0.42);
    final double scale = size.height * 0.16;
    final Path heart = Path()
      ..moveTo(center.dx, center.dy + scale * 0.75)
      ..cubicTo(
        center.dx - scale * 1.6,
        center.dy - scale * 0.4,
        center.dx - scale * 0.5,
        center.dy - scale * 1.4,
        center.dx,
        center.dy - scale * 0.5,
      )
      ..cubicTo(
        center.dx + scale * 0.5,
        center.dy - scale * 1.4,
        center.dx + scale * 1.6,
        center.dy - scale * 0.4,
        center.dx,
        center.dy + scale * 0.75,
      )
      ..close();
    canvas.drawPath(
      heart,
      Paint()..color = MovaColors.warning.withValues(alpha: 0.55),
    );
  }

  @override
  bool shouldRepaint(_IllustrationPainter oldDelegate) =>
      oldDelegate.variant != variant;
}
