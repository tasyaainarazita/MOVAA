import 'dart:collection';
import 'dart:math' as math;

import '../sensors/sensor_sample.dart';
import 'posture_state.dart';

/// Penaksir aktivitas 2 kelas: **Diam** dan **Berjalan**.
///
/// Desain (revisi B1):
///   * Hanya dua kelas aktif. Kategori "Di kendaraan" DIHAPUS dari deteksi
///     otomatis (nilai enumnya dipertahankan hanya untuk jalur injeksi manual
///     lewat [PostureMonitor.setActivity], mis. dari Activity Recognition API).
///   * Sebelum data cukup, status = [ActivityContext.unknown] agar UI bisa
///     menampilkan "Membaca aktivitas…" alih-alih mengarang klasifikasi.
///   * RMS getaran + rata-rata rotasi dihitung pada jendela bergerak (~1.6 dtk),
///     lalu perpindahan status butuh beberapa sampel berturut (streak) supaya
///     HP yang hanya digoyang/dimiringkan sebentar tidak langsung dibaca
///     "berjalan", dan sebaliknya.
class ActivityEstimator {
  ActivityEstimator({this.windowSize = 40});

  /// Banyak sampel yang dipakai menghitung rata-rata bergerak (~40 @ 25 Hz).
  final int windowSize;

  final Queue<double> _jitter = Queue<double>();
  final Queue<double> _angular = Queue<double>();

  // Berapa sampel berturut mendukung sebuah transisi sebelum status berubah.
  static const int _toWalkStreak = 8;
  static const int _toStillStreak = 12;

  ActivityContext _current = ActivityContext.unknown;
  int _walkStreak = 0;
  int _stillStreak = 0;

  ActivityContext get current => _current;

  void reset() {
    _jitter.clear();
    _angular.clear();
    _current = ActivityContext.unknown;
    _walkStreak = 0;
    _stillStreak = 0;
  }

  /// Masukkan satu sampel, dapatkan taksiran aktivitas terkini.
  ActivityContext update(SensorSample sample) {
    _push(_jitter, sample.jitter);
    _push(_angular, sample.angularSpeed);

    // Belum cukup data untuk menilai -> jujur: tetap "unknown".
    if (_jitter.length < windowSize ~/ 2) return _current;

    final jitterRms = _rms(_jitter);
    final angularMean = _mean(_angular);

    // Berjalan terdeteksi bila:
    //   (a) guncangan linear kuat DISERTAI ayunan tangan (rotasi), atau
    //   (b) guncangan SANGAT kuat sendiri (langkah berulang) walau HP dipegang
    //       stabil tanpa ayunan.
    // Duduk/mengetuk layar jarang mencapai ambang ini, jadi false positive tetap
    // rendah. (Catatan: ini heuristik magnitudo, belum deteksi irama/cadence
    // langkah secara eksplisit — bisa disempurnakan nanti.)
    final looksWalking =
        (jitterRms >= 1.1 && angularMean >= 0.25) || jitterRms >= 1.8;

    // Diam: nyaris tanpa guncangan. Ambang rotasi dibuat longgar supaya
    // memiringkan HP sebentar (rotasi naik, tapi getaran tetap kecil) tetap
    // dihitung diam.
    final looksStill = jitterRms < 0.6 && angularMean < 0.6;

    if (looksWalking) {
      _walkStreak++;
      _stillStreak = 0;
    } else if (looksStill) {
      _stillStreak++;
      _walkStreak = 0;
    } else {
      // Ambigu (mis. sedang berpindah posisi): jangan buru-buru berganti.
      _walkStreak = 0;
      _stillStreak = 0;
    }

    if (_current != ActivityContext.walking && _walkStreak >= _toWalkStreak) {
      _current = ActivityContext.walking;
    } else if (_current != ActivityContext.still &&
        _stillStreak >= _toStillStreak) {
      _current = ActivityContext.still;
    } else if (_current == ActivityContext.unknown && _stillStreak >= 3) {
      // Keputusan awal begitu data cukup dan perangkat tenang.
      _current = ActivityContext.still;
    }

    return _current;
  }

  void _push(Queue<double> q, double value) {
    q.addLast(value);
    while (q.length > windowSize) {
      q.removeFirst();
    }
  }

  double _mean(Queue<double> q) {
    if (q.isEmpty) return 0;
    return q.reduce((a, b) => a + b) / q.length;
  }

  double _rms(Queue<double> q) {
    if (q.isEmpty) return 0;
    final sum = q.fold<double>(0, (acc, v) => acc + v * v);
    return math.sqrt(sum / q.length);
  }
}
