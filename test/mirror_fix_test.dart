import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:mova/core/mova_core.dart';

/// Regresi untuk perbaikan B2 (kiri-kanan ter-mirror).
///
/// Konvensi yang benar: sisi atas HP condong ke KANAN pengguna -> rotationDeg
/// POSITIF, dan koreksinya "miringkan ke kiri". Sebelum perbaikan, tanda ini
/// terbalik sehingga indikator & instruksi menunjuk arah berlawanan di HP.
void main() {
  group('Perbaikan mirror kiri-kanan (B2)', () {
    // Gravity-reaksi untuk kemiringan `deg` di bidang layar portrait.
    // deg positif = sisi atas condong ke kanan. Service baru dibuat tiap panggil
    // agar tidak terbawa histeresis orientasi antar-pemanggilan.
    SensorSample lean(double deg) {
      final a = deg * math.pi / 180;
      return SensorService().debugBuildSample(
        gravity: Vector3(-math.sin(a) * 9.81, math.cos(a) * 9.81, 0),
      );
    }

    test('condong ke kanan -> rotationDeg positif', () {
      final s = lean(30);
      expect(s.rotationDeg, closeTo(30, 1));
      expect(s.orientation, ScreenOrientation.portrait);
    });

    test('condong ke kiri -> rotationDeg negatif', () {
      expect(lean(-30).rotationDeg, closeTo(-30, 1));
    });

    test('miring ke kanan -> instruksi koreksi ke KIRI (tidak mirror)', () {
      final baseline = PostureBaseline(
        tiltDeg: 90,
        rotationDeg: 0,
        orientation: ScreenOrientation.portrait,
        capturedAt: DateTime(2026, 1, 1),
        sampleCount: 60,
        tiltSpreadDeg: 1,
      );
      final g = PostureGuidance.calculate(sample: lean(35), baseline: baseline);
      expect(g.primaryDirection, CorrectionDirection.tiltLeft);
      expect(g.instruction, contains('ke kiri'));
    });

    test('regresi: HP menyamping tetap terbaca landscape', () {
      final s = SensorService()
          .debugBuildSample(gravity: const Vector3(9.81, 0, 0));
      expect(s.orientation.isLandscape, isTrue);
      expect(s.orientation, ScreenOrientation.landscapeLeft);
    });
  });
}
