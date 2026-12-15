import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/mova_core.dart';
import '../core/journal/session_record.dart';
import '../data/local/local_store.dart';
import 'journal_controller.dart';
import 'settings_controller.dart';

enum MonitorEventType { correction, breakReminder }

/// Kondisi pemantauan yang ditampilkan ke pengguna (Beranda):
///   * off        — dihentikan manual oleh pengguna.
///   * active     — sedang memantau posisi.
///   * autoPaused — dijeda otomatis (layar mati / terkunci); lanjut saat HP
///                  kembali aktif & tidak terkunci.
enum MonitoringPhase { off, active, autoPaused }

class MonitorEvent {
  const MonitorEvent(this.type, this.evaluation);
  final MonitorEventType type;
  final PostureEvaluation evaluation;
}

/// Jembatan antara engine MOVA (PostureMonitor + guidance + haptic + background)
/// dan UI. Satu-satunya pemilik instance engine.
///
/// Prinsip kejujuran data:
///   * Angka (tilt, score, durasi) hanya berasal dari sensor/engine nyata.
///   * Session hanya direkam bila benar-benar ada durasi aktif.
///   * Background service memakai bridge native; bila native tidak tersedia,
///     bridge gagal dengan aman (tidak memalsukan status berjalan).
class MonitorController extends ChangeNotifier with WidgetsBindingObserver {
  MonitorController({
    required LocalStore store,
    required SettingsController settings,
    required JournalController journal,
  })  : _store = store,
        _settings = settings,
        _journal = journal {
    _buildMonitor();
    _restoreBaseline();
    _haptic.enabled = _settings.hapticEnabled;
    _settings.addListener(_onSettingsChanged);
    WidgetsBinding.instance.addObserver(this);
    // Setelah frame pertama, samakan status dengan service native (mis. app
    // baru dibuka lagi setelah di-swipe dari Recent Apps).
    WidgetsBinding.instance.addPostFrameCallback((_) => _reconcileBackground());
  }

  final LocalStore _store;
  final SettingsController _settings;
  final JournalController _journal;

  final HapticFeedbackService _haptic = HapticFeedbackService();
  final BackgroundPostureService _background = BackgroundPostureService();

  late PostureMonitor _monitor;
  late PostureConfig _cfg;
  int _builtBreakMinutes = 30;

  StreamSubscription<SensorSample>? _sampleSub;
  StreamSubscription<PostureEvaluation>? _evalSub;
  StreamSubscription<AutoRecalibrationState>? _autoRecalSub;

  final StreamController<MonitorEvent> _events =
      StreamController<MonitorEvent>.broadcast();
  Stream<MonitorEvent> get events => _events.stream;

  // --- observable state ------------------------------------------------------
  SensorSample? _sample;
  PostureEvaluation? _eval;
  PostureGuidance? _guidance;
  CalibrationState? _calibState;
  AutoRecalibrationState? _autoRecalState;
  bool _sensorsOn = false;
  bool _monitoring = false;
  bool _autoPaused = false;
  bool _backgroundActive = false;
  DateTime? _sessionStartedAt;

  SensorSample? get sample => _sample;
  PostureEvaluation? get eval => _eval;
  PostureGuidance? get guidance => _guidance;
  CalibrationState? get calibState => _calibState;
  AutoRecalibrationState? get autoRecalState => _autoRecalState;
  bool get sensorsOn => _sensorsOn;
  bool get isMonitoring => _monitoring;
  bool get isAutoPaused => _autoPaused;

  /// Kondisi pemantauan untuk UI: Nonaktif / Aktif / Dijeda otomatis.
  MonitoringPhase get monitoringPhase {
    if (!_monitoring) return MonitoringPhase.off;
    if (_autoPaused) return MonitoringPhase.autoPaused;
    return MonitoringPhase.active;
  }

  bool get backgroundActive => _backgroundActive;
  bool get isCalibrated => _monitor.isCalibrated;
  PostureConfig get config => _cfg;
  PostureSessionStats get stats => _monitor.stats;
  DateTime? get sessionStartedAt => _sessionStartedAt;
  ActivityContext get activity => _monitor.activity;
  PostureBaseline? get currentBaseline => _monitor.baseline;
  PostureBaseline? get portraitBaseline => _monitor.portraitBaseline;
  PostureBaseline? get landscapeBaseline => _monitor.landscapeBaseline;

  Duration get sessionElapsed => _sessionStartedAt == null
      ? Duration.zero
      : DateTime.now().difference(_sessionStartedAt!);

  // --- lifecycle -------------------------------------------------------------
  void _buildMonitor() {
    _cfg = PostureConfig(
      // Auto-recalibration DINONAKTIFKAN (revisi V4): jangan mengubah posisi
      // Warning menjadi referensi Normal. Landscape dievaluasi via baseline
      // turunan (tilt sama, rotasi kanonik) + stabilisasi transisi orientasi.
      autoRecalibrateOnLandscape: false,
      orientationSettlingDuration: const Duration(milliseconds: 2500),
      breakReminderAfter: Duration(minutes: _settings.breakReminderMinutes),
    );
    _builtBreakMinutes = _settings.breakReminderMinutes;

    _monitor = PostureMonitor(config: _cfg);
    _evalSub = _monitor.evaluations.listen(_onEvaluation);
    _autoRecalSub = _monitor.autoRecalibrationStates.listen((st) {
      _autoRecalState = st;
      if (st.phase == AutoRecalibrationPhase.success) {
        unawaited(_persistBaseline());
      }
      _push(force: true);
    });
  }

  Future<void> _teardownMonitor() async {
    await _sampleSub?.cancel();
    await _evalSub?.cancel();
    await _autoRecalSub?.cancel();
    _sampleSub = null;
    await _monitor.dispose();
    _sensorsOn = false;
  }

  /// Nyalakan sensor (untuk live reading / kalibrasi / monitoring).
  void startSensors() {
    if (_sensorsOn) return;
    try {
      _monitor.startSensors();
      _sensorsOn = true;
      _sampleSub = _monitor.samples.listen(_onSample);
    } catch (_) {
      _sensorsOn = false;
    }
    _push(force: true);
  }

  Future<void> stopSensors() async {
    await _sampleSub?.cancel();
    _sampleSub = null;
    await _monitor.stopSensors();
    _sensorsOn = false;
    _push(force: true);
  }

  // --- calibration -----------------------------------------------------------
  Stream<CalibrationState> calibrationStream() {
    if (!_sensorsOn) startSensors();
    final stream = _monitor.calibrationStream();
    stream.listen((st) {
      _calibState = st;
      if (st.phase == CalibrationPhase.success) {
        unawaited(_persistBaseline());
      }
      _push(force: true);
    });
    return stream;
  }

  Future<void> clearBaseline({ScreenOrientation? orientation}) async {
    _monitor.clearBaseline(orientation: orientation);
    await _persistBaseline();
    _push(force: true);
  }

  // --- monitoring ------------------------------------------------------------
  bool startMonitoring() {
    if (!_monitor.isCalibrated) return false;
    if (!_sensorsOn) startSensors();
    _monitor.startMonitoring();
    _sessionStartedAt = _monitor.sessionStartedAt ?? DateTime.now();
    _monitoring = true;
    _autoPaused = false;
    unawaited(_persistSession(active: true, startedAt: _sessionStartedAt));
    _maybeStartBackground();
    _push(force: true);
    return true;
  }

  Future<void> stopMonitoring() async {
    if (!_monitoring) return;
    final stats = _monitor.stopMonitoring();
    final started = _sessionStartedAt;
    _monitoring = false;
    _sessionStartedAt = null;
    unawaited(_persistSession(active: false, startedAt: null));

    if (_backgroundActive) {
      await _background.stopService();
      _backgroundActive = false;
    }

    // Rekam sesi HANYA jika ada durasi aktif nyata.
    if (started != null && stats.activeDuration > Duration.zero) {
      final record = SessionRecord.fromStats(
        startedAt: started,
        endedAt: DateTime.now(),
        stats: stats,
        orientation:
            _sample?.stableOrientation ?? ScreenOrientation.portrait,
      );
      await _journal.add(record);
    }
    _push(force: true);
  }

  Future<void> _maybeStartBackground() async {
    if (!_settings.backgroundEnabled) return;
    final base = _monitor.portraitBaseline ?? _monitor.landscapeBaseline;
    if (base == null) return;
    final ok = await _background.startService(
      baselineTiltDeg: base.tiltDeg,
      downwardToleranceDeg: _cfg.downwardToleranceDeg,
      level1Seconds: _cfg.alertLevel1.inSeconds,
      level2Seconds: _cfg.alertLevel2.inSeconds,
      level3Seconds: _cfg.alertLevel3.inSeconds,
      repeatCooldownSeconds: _cfg.alertRepeatCooldown.inSeconds,
      snoozeSeconds: _cfg.alertSnooze.inSeconds,
      vibrate: _settings.hapticEnabled,
      sound: _settings.soundEnabled,
    );
    _backgroundActive = ok;
    _push(force: true);
  }

  // --- background session persistence & resync -------------------------------
  Future<void> _persistSession(
      {required bool active, DateTime? startedAt}) async {
    await _store.setMonitoringActive(active);
    await _store.setSessionStartedAt(startedAt);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _reconcileBackground();
    }
  }

  /// Samakan status sesi UI dengan kondisi service native saat app dibuka/
  /// kembali. Sesi yang masih berjalan (service native hidup) dilanjutkan tanpa
  /// memulai sesi baru; bila service sudah mati (dihentikan lewat notifikasi/
  /// sistem), status dibersihkan agar tidak dobel.
  Future<void> _reconcileBackground() async {
    if (_monitoring) return;
    if (!_store.monitoringActive) return;

    final startedAt = _store.sessionStartedAt;
    bool nativeRunning = false;
    try {
      nativeRunning = await _background.isServiceActive();
    } catch (_) {
      nativeRunning = false;
    }

    if (nativeRunning && _monitor.isCalibrated && startedAt != null) {
      _resumeSession(startedAt);
      try {
        _autoPaused = await _background.isMonitoringPaused();
      } catch (_) {
        _autoPaused = false;
      }
      _push(force: true);
    } else {
      if (nativeRunning) {
        await _background.stopService();
      }
      _backgroundActive = false;
      await _persistSession(active: false, startedAt: null);
      _push(force: true);
    }
  }

  void _resumeSession(DateTime startedAt) {
    if (!_monitor.isCalibrated) return;
    if (!_sensorsOn) startSensors();
    _monitor.startMonitoring();
    _sessionStartedAt = startedAt; // jaga kontinuitas durasi sesi di UI
    _monitoring = true;
    _backgroundActive = true; // service native sudah berjalan
    _push(force: true);
  }

  // --- event handlers --------------------------------------------------------
  void _onSample(SensorSample s) {
    _sample = s;
    final base = _monitor.baseline;
    if (base != null) {
      _guidance = PostureGuidance.calculate(
        sample: s,
        baseline: base,
        config: _cfg,
        activity: _monitor.activity,
      );
    }
    _push();
  }

  void _onEvaluation(PostureEvaluation e) {
    _eval = e;
    if (e.alertLevel > 0) {
      // Getaran bertingkat: Level 2 = dua getaran pendek, lainnya satu.
      if (_settings.hapticEnabled) {
        unawaited(_fireHaptic(e.alertLevel));
      }
      // Suara hanya di Level 3 dan bila pengguna mengaktifkan suara.
      if (e.alertLevel >= 3 && _settings.soundEnabled) {
        SystemSound.play(SystemSoundType.alert);
      }
      if (!_events.isClosed) {
        _events.add(MonitorEvent(MonitorEventType.correction, e));
      }
    }
    if (e.breakReminderDue && !_events.isClosed) {
      _events.add(MonitorEvent(MonitorEventType.breakReminder, e));
    }
    _push(force: true);
  }

  Future<void> _fireHaptic(int level) async {
    final pulses = level == 2 ? 2 : 1;
    for (var i = 0; i < pulses; i++) {
      await _haptic.triggerCorrectionHaptic();
      if (i < pulses - 1) {
        await Future<void>.delayed(const Duration(milliseconds: 180));
      }
    }
  }

  /// Tunda Progressive Posture Alert (snooze 5 menit). Pencatatan tetap jalan.
  void snoozeAlerts() {
    _monitor.snoozeAlert();
    _push(force: true);
  }

  void _onSettingsChanged() {
    _haptic.enabled = _settings.hapticEnabled;
    // Perubahan config engine (auto-recal / break reminder) hanya aman diterapkan
    // saat tidak sedang monitoring; kalau sedang monitoring, berlaku sesi berikut.
    if (!_monitoring &&
        _builtBreakMinutes != _settings.breakReminderMinutes) {
      _rebuildMonitorPreservingState();
    }
  }

  Future<void> _rebuildMonitorPreservingState() async {
    final wasSensorsOn = _sensorsOn;
    await _teardownMonitor();
    _buildMonitor();
    _restoreBaseline();
    if (wasSensorsOn) startSensors();
    _push(force: true);
  }

  // --- persistence -----------------------------------------------------------
  Future<void> _persistBaseline() async {
    final store = OrientationBaselineStore(
      portrait: _monitor.portraitBaseline,
      landscape: _monitor.landscapeBaseline,
    );
    await _store.setBaselineStoreJson(jsonEncode(store.toJson()));
  }

  void _restoreBaseline() {
    final raw = _store.baselineStoreJson;
    if (raw == null || raw.isEmpty) return;
    try {
      final store = OrientationBaselineStore.fromJson(
          jsonDecode(raw) as Map<String, dynamic>);
      _monitor.restoreBaselines(
        portrait: store.portrait,
        landscape: store.landscape,
      );
    } catch (_) {
      // Baseline rusak diabaikan; pengguna bisa kalibrasi ulang.
    }
  }

  // --- UI push throttle (sensor ~25 Hz -> UI ~12 fps) ------------------------
  DateTime _lastPush = DateTime.fromMillisecondsSinceEpoch(0);
  void _push({bool force = false}) {
    final now = DateTime.now();
    if (force || now.difference(_lastPush).inMilliseconds >= 80) {
      _lastPush = now;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _settings.removeListener(_onSettingsChanged);
    _sampleSub?.cancel();
    _evalSub?.cancel();
    _autoRecalSub?.cancel();
    _events.close();
    _monitor.dispose();
    super.dispose();
  }
}
