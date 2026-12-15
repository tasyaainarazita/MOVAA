import 'package:flutter_test/flutter_test.dart';
import 'package:mova/core/mova_core.dart';

SensorSample flat(double tiltDeg, DateTime at) => SensorSample(
      timestamp: at,
      rawAcceleration: const Vector3(0, 9.81, 0),
      gravity: const Vector3(0, 9.81, 0),
      gyroscope: Vector3.zero,
      screenTiltDeg: tiltDeg,
      rotationDeg: 0,
      orientation: ScreenOrientation.portrait,
      stableOrientation: ScreenOrientation.portrait,
    );

PostureBaseline baseline70() => PostureBaseline(
      tiltDeg: 70,
      rotationDeg: 0,
      orientation: ScreenOrientation.portrait,
      capturedAt: DateTime(2026, 1, 1),
      sampleCount: 60,
      tiltSpreadDeg: 1,
    );

void main() {
  // Ambang pendek untuk pengujian (produksi tetap 1/3/5 menit).
  const cfg = PostureConfig(
    alertLevel1: Duration(seconds: 2),
    alertLevel2: Duration(seconds: 4),
    alertLevel3: Duration(seconds: 6),
    alertRepeatCooldown: Duration(seconds: 3),
    alertSnooze: Duration(seconds: 5),
  );
  final start = DateTime(2026, 1, 1, 10);

  group('Progressive Posture Alert (Tahap 4)', () {
    test('Warning < Level 1 tidak memicu peringatan', () {
      final a = PostureAnalyzer(config: cfg);
      for (var i = 0; i < 3; i++) {
        final e = a.evaluate(
          sample: flat(40, start.add(Duration(milliseconds: 500 * i))),
          baseline: baseline70(),
        );
        expect(e.alertLevel, 0);
      }
    });

    test('Level 1, 2, 3 muncul berurutan, Level 1 & 2 masing-masing sekali',
        () {
      final a = PostureAnalyzer(config: cfg);
      final fired = <int>[];
      for (var i = 0; i <= 13; i++) {
        final e = a.evaluate(
          sample: flat(40, start.add(Duration(milliseconds: 500 * i))),
          baseline: baseline70(),
        );
        if (e.alertLevel > 0) fired.add(e.alertLevel);
      }
      expect(fired, containsAllInOrder(<int>[1, 2, 3]));
      expect(fired.where((l) => l == 1).length, 1);
      expect(fired.where((l) => l == 2).length, 1);
      expect(fired.where((l) => l == 3).length, greaterThanOrEqualTo(1));
    });

    test('kembali Normal stabil mereset level & timer', () {
      final a = PostureAnalyzer(config: cfg);
      var t = 0;
      for (; t <= 6; t++) {
        a.evaluate(
          sample: flat(40, start.add(Duration(milliseconds: 500 * t))),
          baseline: baseline70(),
        );
      }
      expect(a.alertLevel, greaterThanOrEqualTo(1));
      for (var i = 0; i < 12; i++) {
        a.evaluate(
          sample: flat(70, start.add(Duration(milliseconds: 500 * t))),
          baseline: baseline70(),
        );
        t++;
      }
      expect(a.alertLevel, 0);
      expect(a.outOfComfortFor, Duration.zero);
    });

    test('snooze menahan peringatan selama durasinya', () {
      final a = PostureAnalyzer(config: cfg);
      var t = 0;
      for (; t <= 6; t++) {
        a.evaluate(
          sample: flat(40, start.add(Duration(milliseconds: 500 * t))),
          baseline: baseline70(),
        );
      }
      a.snooze(start.add(Duration(milliseconds: 500 * t)));
      for (var i = 0; i < 8; i++) {
        final e = a.evaluate(
          sample: flat(40, start.add(Duration(milliseconds: 500 * t))),
          baseline: baseline70(),
        );
        t++;
        expect(e.alertLevel, 0);
      }
    });
  });
}
