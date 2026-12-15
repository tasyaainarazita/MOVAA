import 'package:flutter_test/flutter_test.dart';
import 'package:mova/core/mova_core.dart';

SensorSample sampleAt({
  required double tiltDeg,
  required double rotationDeg,
  required ScreenOrientation orientation,
  DateTime? at,
}) {
  return SensorSample(
    timestamp: at ?? DateTime(2026, 1, 1, 10),
    rawAcceleration: const Vector3(0, 9.81, 0),
    gravity: const Vector3(0, 9.81, 0),
    gyroscope: Vector3.zero,
    screenTiltDeg: tiltDeg,
    rotationDeg: rotationDeg,
    orientation: orientation,
    stableOrientation: orientation,
  );
}

PostureBaseline baselineAt({
  required double tiltDeg,
  required double rotationDeg,
  required ScreenOrientation orientation,
}) {
  return PostureBaseline(
    tiltDeg: tiltDeg,
    rotationDeg: rotationDeg,
    orientation: orientation,
    capturedAt: DateTime(2026, 1, 1),
    sampleCount: 60,
    tiltSpreadDeg: 1,
  );
}

void main() {
  group('Landscape — baseline turunan (Tahap 3)', () {
    test('baseline PORTRAIT (rot 0) vs sampel LANDSCAPE (rot -90) → peringatan '
        'PALSU tanpa penyesuaian', () {
      final dev = PostureAnalyzer().computeDeviation(
        sample: sampleAt(
            tiltDeg: 70,
            rotationDeg: -90,
            orientation: ScreenOrientation.landscapeLeft),
        baseline: baselineAt(
            tiltDeg: 70,
            rotationDeg: 0,
            orientation: ScreenOrientation.portrait),
      );
      // Rotasi menyimpang ~90° → engine akan menandai Warning. Inilah alasan
      // baseline landscape perlu DITURUNKAN (rotasi kanonik), bukan memakai
      // rotasi portrait apa adanya.
      expect(dev.isOutOfComfort, isTrue);
    });

    test('baseline TURUNAN (tilt sama, rot -90) vs sampel landscape (rot -90) '
        '→ nyaman', () {
      final dev = PostureAnalyzer().computeDeviation(
        sample: sampleAt(
            tiltDeg: 70,
            rotationDeg: -90,
            orientation: ScreenOrientation.landscapeLeft),
        baseline: baselineAt(
            tiltDeg: 70,
            rotationDeg: -90,
            orientation: ScreenOrientation.landscapeLeft),
      );
      expect(dev.isOutOfComfort, isFalse);
    });

    test('landscape tetap DIEVALUASI: terlalu mendatar → Warning', () {
      final dev = PostureAnalyzer().computeDeviation(
        sample: sampleAt(
            tiltDeg: 45,
            rotationDeg: -90,
            orientation: ScreenOrientation.landscapeLeft),
        baseline: baselineAt(
            tiltDeg: 70,
            rotationDeg: -90,
            orientation: ScreenOrientation.landscapeLeft),
      );
      // 25° lebih mendatar dari baseline > toleransi 15° → Warning (landscape
      // tidak otomatis dianggap Normal).
      expect(dev.isOutOfComfort, isTrue);
    });
  });

  group('Stabilisasi transisi orientasi (Tahap 3)', () {
    test('orientationSettling membekukan evaluasi, reset timer, tanpa koreksi',
        () {
      final analyzer = PostureAnalyzer();
      final baseline = baselineAt(
          tiltDeg: 70, rotationDeg: 0, orientation: ScreenOrientation.portrait);
      final start = DateTime(2026, 1, 1, 10);

      // Akumulasi posisi buruk ~10 detik (timer Warning berjalan).
      for (var i = 0; i <= 20; i++) {
        analyzer.evaluate(
          sample: sampleAt(
            tiltDeg: 40,
            rotationDeg: 0,
            orientation: ScreenOrientation.portrait,
            at: start.add(Duration(milliseconds: 500 * i)),
          ),
          baseline: baseline,
        );
      }
      expect(analyzer.outOfComfortFor, greaterThan(Duration.zero));

      // Transisi orientasi: selama belum stabil, evaluasi dibekukan.
      final e = analyzer.evaluate(
        sample: sampleAt(
          tiltDeg: 40,
          rotationDeg: -90,
          orientation: ScreenOrientation.landscapeLeft,
          at: start.add(const Duration(seconds: 11)),
        ),
        baseline: baseline,
        orientationSettling: true,
      );

      expect(e.status, PostureStatus.unreliable);
      expect(e.correctionTriggered, isFalse);
      expect(analyzer.outOfComfortFor, Duration.zero);
    });
  });
}
