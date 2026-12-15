import 'dart:async';

import '../sensors/device_orientation.dart';
import '../sensors/sensor_sample.dart';
import '../sensors/sensor_service.dart';
import 'activity_estimator.dart';
import 'auto_recalibration_controller.dart';
import 'calibration_controller.dart';
import 'orientation_baseline_store.dart';
import 'posture_analyzer.dart';
import 'posture_baseline.dart';
import 'posture_config.dart';
import 'posture_state.dart';

/// Titik masuk tunggal modul Sensor & Position Logic.
///
/// Menyatukan tiga bagian:
///   * [SensorService]          — membaca accelerometer + gyroscope
///   * [CalibrationController]  — membentuk baseline personal
///   * [PostureAnalyzer]        — menilai posisi terhadap baseline
///
/// Bagian UI cukup memakai kelas ini:
///
/// ```dart
/// final monitor = PostureMonitor();
/// monitor.startSensors();
/// await monitor.calibrate();          // pengguna menahan posisi nyaman
/// monitor.startMonitoring();
/// monitor.evaluations.listen((e) { ... });
/// ```
class PostureMonitor {
  PostureMonitor({PostureConfig? config, SensorService? sensorService})
      : config = config ?? const PostureConfig(),
        _sensors = sensorService ??
            SensorService(config: config ?? const PostureConfig()) {
    _analyzer = PostureAnalyzer(config: this.config);
    _autoRecalibrator = AutoRecalibrationController(
      config: this.config,
      onBaselineCalibrated: (landscapeBaseline) {
        _baselineStore.landscape = landscapeBaseline;
        _analyzer.reset();
      },
    );
  }

  final PostureConfig config;
  final SensorService _sensors;
  late final PostureAnalyzer _analyzer;
  final ActivityEstimator _activityEstimator = ActivityEstimator();

  final StreamController<PostureEvaluation> _evaluations =
      StreamController<PostureEvaluation>.broadcast();

  StreamSubscription<SensorSample>? _sub;
  CalibrationController? _calibration;

  final OrientationBaselineStore _baselineStore = OrientationBaselineStore();
  late final AutoRecalibrationController _autoRecalibrator;

  ActivityContext? _manualActivity;
  bool _monitoring = false;
  DateTime? _sessionStartedAt;

  // Stabilisasi transisi orientasi.
  ScreenOrientation _lastMonitorOrientation = ScreenOrientation.unknown;
  DateTime? _orientationChangedAt;

  // ------------------------------------------------------------- getters --

  /// Aliran hasil evaluasi posisi, satu per sampel sensor.
  Stream<PostureEvaluation> get evaluations => _evaluations.stream;

  /// Aliran sampel sensor mentah yang sudah diolah (untuk debug / visualisasi).
  Stream<SensorSample> get samples => _sensors.samples;

  Stream<Object> get sensorErrors => _sensors.errors;

  /// Baseline aktif sesuai orientasi sampel terakhir (diturunkan bila perlu).
  PostureBaseline? get baseline => _effectiveBaselineFor(
      _sensors.lastSample?.stableOrientation ?? ScreenOrientation.portrait);

  /// Baseline khusus orientasi portrait.
  PostureBaseline? get portraitBaseline => _baselineStore.portrait;

  /// Baseline khusus orientasi landscape.
  PostureBaseline? get landscapeBaseline => _baselineStore.landscape;

  /// Mengambil baseline untuk orientasi tertentu dengan fallback otomatis.
  PostureBaseline? baselineFor(ScreenOrientation orientation) =>
      _baselineStore.get(orientation);

  /// True bila sudah ada setidaknya satu baseline (portrait atau landscape).
  bool get isCalibrated => _baselineStore.hasAny;

  /// True bila orientasi spesifik sudah memiliki baseline sendiri.
  bool isCalibratedFor(ScreenOrientation orientation) =>
      _baselineStore.hasFor(orientation);

  /// Aliran status rekalibrasi otomatis saat orientasi berpindah ke landscape.
  Stream<AutoRecalibrationState> get autoRecalibrationStates =>
      _autoRecalibrator.states;

  AutoRecalibrationState get autoRecalibrationState => _autoRecalibrator.state;

  bool get isMonitoring => _monitoring;
  PostureSessionStats get stats => _analyzer.stats;
  DateTime? get sessionStartedAt => _sessionStartedAt;

  /// Aktivitas yang sedang dipakai analyzer.
  ActivityContext get activity => _manualActivity ?? _activityEstimator.current;

  // ------------------------------------------------------------- sensor ---

  /// Nyalakan sensor. Perlu dipanggil sebelum kalibrasi maupun monitoring.
  void startSensors() => _sensors.start();

  /// Matikan sensor agar tidak boros baterai.
  Future<void> stopSensors() => _sensors.stop();

  // ---------------------------------------------------------- kalibrasi ---

  /// Mulai kalibrasi dan kembalikan aliran progresnya untuk ditampilkan di UI.
  Stream<CalibrationState> calibrationStream({
    Duration timeout = const Duration(seconds: 30),
  }) {
    _calibration?.dispose();
    final controller = CalibrationController(
      sampleStream: _sensors.samples,
      config: config,
    );
    _calibration = controller;

    controller.states.listen((state) {
      if (state.phase == CalibrationPhase.success && state.baseline != null) {
        _baselineStore.set(state.baseline!);
        _analyzer.reset();
      }
    });

    controller.start(timeout: timeout);
    return controller.states;
  }

  /// Versi ringkas: tunggu sampai kalibrasi selesai, kembalikan baseline-nya.
  /// Mengembalikan null bila gagal.
  Future<PostureBaseline?> calibrate({
    Duration timeout = const Duration(seconds: 30),
  }) async {
    final stream = calibrationStream(timeout: timeout);
    final done = await stream.firstWhere((s) => s.isFinished);
    return done.baseline;
  }

  /// Pasang baseline yang sudah tersimpan sebelumnya (mis. dari SharedPreferences).
  /// Otomatis dimasukkan ke slot portrait atau landscape sesuai nilai orientasinya.
  void restoreBaseline(PostureBaseline baseline) {
    _baselineStore.set(baseline);
    _analyzer.reset();
  }

  /// Memulihkan baseline portrait dan landscape secara bersamaan.
  void restoreBaselines({
    PostureBaseline? portrait,
    PostureBaseline? landscape,
  }) {
    if (portrait != null) _baselineStore.portrait = portrait;
    if (landscape != null) _baselineStore.landscape = landscape;
    _analyzer.reset();
  }

  /// Hapus baseline. Bila [orientation] tidak ditentukan, hapus keduanya.
  void clearBaseline({ScreenOrientation? orientation}) {
    _baselineStore.clear(orientation: orientation);
    _analyzer.reset();
  }

  // --------------------------------------------------------- monitoring ---

  /// Mulai sesi monitoring. Wajib sudah terkalibrasi.
  ///
  /// Throws [StateError] bila belum ada baseline.
  void startMonitoring() {
    if (!isCalibrated) {
      throw StateError('Belum ada baseline. Jalankan calibrate() dulu.');
    }
    if (_monitoring) return;

    if (!_sensors.isRunning) _sensors.start();

    _analyzer.reset();
    _activityEstimator.reset();
    _autoRecalibrator.reset();
    _lastMonitorOrientation = ScreenOrientation.unknown;
    _orientationChangedAt = null;
    _sessionStartedAt = DateTime.now();
    _monitoring = true;

    _sub = _sensors.samples.listen((sample) {
      // Rekalibrasi otomatis (hanya bila diaktifkan lewat config).
      _autoRecalibrator.onSample(sample);

      // Stabilisasi transisi orientasi: tandai perubahan & cek durasi stabil.
      final orientation = sample.stableOrientation;
      if (orientation != _lastMonitorOrientation) {
        _lastMonitorOrientation = orientation;
        _orientationChangedAt = sample.timestamp;
      }
      final settling = orientation.isResolved &&
          _orientationChangedAt != null &&
          sample.timestamp.difference(_orientationChangedAt!) <
              config.orientationSettlingDuration;

      // Baseline efektif sesuai orientasi (turunan dari portrait bila perlu).
      final current = _effectiveBaselineFor(orientation);
      if (!_monitoring || current == null) return;

      final estimated = _activityEstimator.update(sample);
      final activity = _manualActivity ?? estimated;

      final evaluation = _analyzer.evaluate(
        sample: sample,
        baseline: current,
        activity: activity,
        orientationSettling: settling,
      );

      if (!_evaluations.isClosed) _evaluations.add(evaluation);
    });
  }

  /// Hentikan sesi monitoring dan kembalikan ringkasan sesinya.
  PostureSessionStats stopMonitoring() {
    _monitoring = false;
    _sub?.cancel();
    _sub = null;
    _autoRecalibrator.reset();
    return _analyzer.stats;
  }

  /// Suntikkan aktivitas dari modul Activity Recognition.
  /// Berikan null untuk kembali memakai taksiran internal.
  void setActivity(ActivityContext? activity) => _manualActivity = activity;

  /// Tunda Progressive Posture Alert (pengguna menekan "Tunda 5 menit").
  /// Pencatatan postur tetap berjalan.
  void snoozeAlert() => _analyzer.snooze(DateTime.now());

  /// Evaluasi sekali terhadap sampel terakhir — berguna untuk menampilkan
  /// pratinjau posisi di layar kalibrasi tanpa memulai sesi.
  PostureDeviation? previewDeviation() {
    final sample = _sensors.lastSample;
    if (sample == null) return null;
    final current = _effectiveBaselineFor(sample.stableOrientation);
    if (current == null) return null;
    return _analyzer.computeDeviation(
      sample: sample,
      baseline: current,
      activity: activity,
    );
  }

  /// Baseline efektif untuk [orientation].
  ///
  /// Bila baseline yang tersedia direkam pada orientasi berbeda (mis. hanya
  /// portrait, lalu HP dipakai landscape), referensi DITURUNKAN: kemiringan
  /// (tilt) sama — bersifat orientation-independent — sedangkan sudut putar
  /// mengikuti nilai kanonik orientasi saat ini. Dengan begitu landscape tetap
  /// dievaluasi dengan benar TANPA menormalkan posisi buruk (bukan
  /// auto-recalibration).
  PostureBaseline? _effectiveBaselineFor(ScreenOrientation orientation) {
    final stored = _baselineStore.get(orientation);
    if (stored == null) return null;
    if (orientation.isResolved && stored.orientation != orientation) {
      return PostureBaseline(
        tiltDeg: stored.tiltDeg,
        rotationDeg: _canonicalRotation(orientation),
        orientation: orientation,
        capturedAt: stored.capturedAt,
        sampleCount: stored.sampleCount,
        tiltSpreadDeg: stored.tiltSpreadDeg,
      );
    }
    return stored;
  }

  static double _canonicalRotation(ScreenOrientation o) => switch (o) {
        ScreenOrientation.portrait => 0.0,
        ScreenOrientation.portraitUpsideDown => 180.0,
        ScreenOrientation.landscapeLeft => -90.0,
        ScreenOrientation.landscapeRight => 90.0,
        _ => 0.0,
      };

  Future<void> dispose() async {
    stopMonitoring();
    _autoRecalibrator.dispose();
    _calibration?.dispose();
    await _sensors.dispose();
    await _evaluations.close();
  }
}
