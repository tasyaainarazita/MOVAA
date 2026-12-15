import 'package:flutter_test/flutter_test.dart';
import 'package:mova/core/mova_core.dart';

/// Sampel sintetis dengan getaran linear (`jitter`) dan kecepatan sudut
/// (`angular`) yang dikontrol, untuk menguji penaksir aktivitas tanpa HP.
SensorSample act({required double jitter, required double angular}) {
  return SensorSample(
    timestamp: DateTime(2026, 1, 1),
    rawAcceleration: Vector3(0, 9.81 + jitter, 0), // linear = (0, jitter, 0)
    gravity: const Vector3(0, 9.81, 0),
    gyroscope: Vector3(angular, 0, 0),
    screenTiltDeg: 90,
    rotationDeg: 0,
    orientation: ScreenOrientation.portrait,
    stableOrientation: ScreenOrientation.portrait,
  );
}

void feed(
  ActivityEstimator e, {
  required double jitter,
  required double angular,
  required int n,
}) {
  for (var i = 0; i < n; i++) {
    e.update(act(jitter: jitter, angular: angular));
  }
}

void main() {
  group('ActivityEstimator — hanya Diam/Berjalan (Tahap 5)', () {
    test('sebelum data cukup: unknown ("Mendeteksi aktivitas…")', () {
      final e = ActivityEstimator();
      e.update(act(jitter: 0.1, angular: 0.05));
      expect(e.current, ActivityContext.unknown);
      expect(ActivityContext.unknown.label, 'Mendeteksi aktivitas…');
    });

    test('HP diam di meja → Diam', () {
      final e = ActivityEstimator();
      feed(e, jitter: 0.03, angular: 0.01, n: 40);
      expect(e.current, ActivityContext.still);
    });

    test('dipegang sambil duduk (sedikit gemetar) → Diam', () {
      final e = ActivityEstimator();
      feed(e, jitter: 0.35, angular: 0.15, n: 40);
      expect(e.current, ActivityContext.still);
    });

    test('berjalan sungguhan (guncangan + ayunan) → Berjalan', () {
      final e = ActivityEstimator();
      feed(e, jitter: 2.2, angular: 0.7, n: 40);
      expect(e.current, ActivityContext.walking);
    });

    test('berjalan dengan HP dipegang stabil (ayunan kecil) → Berjalan', () {
      final e = ActivityEstimator();
      feed(e, jitter: 1.9, angular: 0.1, n: 40);
      expect(e.current, ActivityContext.walking);
    });

    test('diguncang sebentar lalu berhenti → tetap Diam', () {
      final e = ActivityEstimator();
      feed(e, jitter: 0.1, angular: 0.05, n: 40);
      expect(e.current, ActivityContext.still);
      feed(e, jitter: 2.5, angular: 0.5, n: 6); // guncangan singkat
      expect(e.current, ActivityContext.still);
    });

    test('diputar kiri/kanan saat diam → tetap Diam', () {
      final e = ActivityEstimator();
      feed(e, jitter: 0.1, angular: 0.05, n: 40);
      expect(e.current, ActivityContext.still);
      feed(e, jitter: 0.2, angular: 1.6, n: 10); // rotasi cepat, getaran kecil
      expect(e.current, ActivityContext.still);
    });

    test('getaran sedang + rotasi kecil TIDAK pernah jadi inVehicle', () {
      final e = ActivityEstimator();
      feed(e, jitter: 0.8, angular: 0.1, n: 60);
      expect(e.current, isNot(ActivityContext.inVehicle));
    });
  });
}
