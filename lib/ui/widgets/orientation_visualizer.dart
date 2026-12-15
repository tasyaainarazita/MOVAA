import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/mova_core.dart';
import '../theme/mova_colors.dart';

/// Visualizer orientasi PERANGKAT terhadap baseline personal.
///
/// Penting (batasan jujur): yang digambar adalah orientasi fisik ponsel
/// (tilt & rotation) relatif terhadap posisi acuan pengguna — BUKAN sudut
/// leher, kepala, atau vertebra. Titik target = baseline; titik bergerak =
/// posisi ponsel sekarang. Sage = dalam zona nyaman, terracotta = perlu koreksi.
class OrientationVisualizer extends StatelessWidget {
  const OrientationVisualizer({
    super.key,
    required this.guidance,
    this.size = 240,
    this.compact = false,
  });

  /// Null bila belum ada data (belum kalibrasi / sensor mati).
  final PostureGuidance? guidance;
  final double size;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _VisualizerPainter(guidance: guidance, compact: compact),
      ),
    );
  }
}

class _VisualizerPainter extends CustomPainter {
  _VisualizerPainter({required this.guidance, required this.compact});

  final PostureGuidance? guidance;
  final bool compact;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final r = size.width / 2 - 10;

    // Lingkaran latar lembut.
    canvas.drawCircle(
      center,
      r,
      Paint()..color = MovaColors.surfaceAlt.withValues(alpha: 0.6),
    );

    final g = guidance;
    final inComfort = g?.isWithinComfort ?? true;
    final accent = inComfort ? MovaColors.good : MovaColors.alert;

    // Zona target (comfort) di tengah.
    final targetR = r * 0.42;
    canvas.drawCircle(
      center,
      targetR,
      Paint()
        ..color = (inComfort ? MovaColors.good : MovaColors.olive)
            .withValues(alpha: 0.16),
    );
    canvas.drawCircle(
      center,
      targetR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = accent.withValues(alpha: 0.5),
    );

    // Crosshair target.
    final cross = Paint()
      ..color = MovaColors.textFaint
      ..strokeWidth = 1.2;
    canvas.drawLine(
        center.translate(-targetR * 0.5, 0), center.translate(targetR * 0.5, 0), cross);
    canvas.drawLine(
        center.translate(0, -targetR * 0.5), center.translate(0, targetR * 0.5), cross);

    if (g == null) {
      _drawPhone(canvas, center, 0, MovaColors.textFaint, size);
      return;
    }

    // Petakan deviasi ke posisi titik.
    //  - rotationDelta: miring samping -> geser X (kiri/kanan).
    //  - tiltDelta > 0 (ponsel lebih mendatar / kepala menunduk) -> geser ke BAWAH.
    final maxDeg = 45.0;
    final dx = (g.rotationDeltaDeg.clamp(-maxDeg, maxDeg) / maxDeg) * (r * 0.8);
    final dy = (g.tiltDeltaDeg.clamp(-maxDeg, maxDeg) / maxDeg) * (r * 0.8);
    final dot = center.translate(dx, dy);

    // Garis dari pusat ke posisi aktual.
    canvas.drawLine(
      center,
      dot,
      Paint()
        ..color = accent.withValues(alpha: 0.35)
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );

    // Glyph ponsel pada posisi aktual, dirotasi sesuai rotationDelta.
    final rollRad = (g.rotationDeltaDeg.clamp(-maxDeg, maxDeg)) * math.pi / 180;
    _drawPhone(canvas, dot, rollRad, accent, size);

    // Panah arah koreksi (hanya bila di luar zona).
    if (!inComfort) {
      final dir = (center - dot);
      final len = dir.distance;
      if (len > 1) {
        final unit = dir / len;
        final tip = dot + unit * (compact ? 18 : 26);
        _drawArrow(canvas, dot, tip, accent);
      }
    }
  }

  void _drawPhone(
      Canvas canvas, Offset at, double rotation, Color color, Size size) {
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate(rotation);
    final w = size.width * (compact ? 0.11 : 0.13);
    final h = w * 1.9;
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: w, height: h),
      Radius.circular(w * 0.22),
    );
    canvas.drawRRect(rect, Paint()..color = color);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset.zero, width: w * 0.72, height: h * 0.74),
        Radius.circular(w * 0.1),
      ),
      Paint()..color = MovaColors.surface,
    );
    canvas.restore();
  }

  void _drawArrow(Canvas canvas, Offset from, Offset to, Color color) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(from, to, paint);
    final angle = math.atan2(to.dy - from.dy, to.dx - from.dx);
    const head = 7.0;
    canvas.drawLine(
        to,
        to.translate(-head * math.cos(angle - 0.5), -head * math.sin(angle - 0.5)),
        paint);
    canvas.drawLine(
        to,
        to.translate(-head * math.cos(angle + 0.5), -head * math.sin(angle + 0.5)),
        paint);
  }

  @override
  bool shouldRepaint(covariant _VisualizerPainter old) =>
      old.guidance?.actualTiltDeg != guidance?.actualTiltDeg ||
      old.guidance?.actualRotationDeg != guidance?.actualRotationDeg ||
      old.guidance?.isWithinComfort != guidance?.isWithinComfort;
}
