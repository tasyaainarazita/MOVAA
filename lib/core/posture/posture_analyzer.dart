import 'dart:math' as math;

import '../sensors/sensor_sample.dart';
import 'posture_baseline.dart';
import 'posture_config.dart';
import 'posture_state.dart';

/// Otak dari modul Position Logic.
///
/// Kelas ini murni logika — tidak menyentuh sensor, Stream, maupun Flutter —
/// sehingga bisa diuji sepenuhnya lewat unit test dengan data buatan.
///
/// Peringatan memakai **Progressive Posture Alert** (revisi V4): berbasis durasi
/// Warning yang berlangsung TERUS-MENERUS ketika monitoring aktif —
///   * Level 1 setelah [PostureConfig.alertLevel1] (default 1 menit),
///   * Level 2 setelah [PostureConfig.alertLevel2] (default 3 menit),
///   * Level 3 setelah [PostureConfig.alertLevel3] (default 5 menit),
///   * setelah Level 3, diulang maksimal sekali tiap
///     [PostureConfig.alertRepeatCooldown] (default 5 menit).
/// Timer di-reset saat kembali Normal & stabil, dijeda, transisi orientasi, atau
/// pembacaan tidak valid. Snooze menunda peringatan tanpa menghentikan pencatatan.
class PostureAnalyzer {
  PostureAnalyzer({this.config = const PostureConfig()});

  final PostureConfig config;

  Duration _outOfComfortFor = Duration.zero;
  DateTime? _lastTimestamp;
  bool _wasOutOfComfort = false;
  bool _breakReminderSent = false;
  PostureSessionStats _stats = const PostureSessionStats();

  // --- progressive posture alert ---
  int _alertLevel = 0; // level tertinggi yang sudah dibunyikan pada sesi Warning
  DateTime? _lastAlertAt;
  DateTime? _snoozeUntil;

  PostureSessionStats get stats => _stats;
  Duration get outOfComfortFor => _outOfComfortFor;
  int get alertLevel => _alertLevel;

  /// Kosongkan seluruh timer dan statistik — panggil saat sesi baru dimulai
  /// atau setelah pengguna melakukan kalibrasi ulang.
  void reset() {
    _outOfComfortFor = Duration.zero;
    _lastTimestamp = null;
    _wasOutOfComfort = false;
    _breakReminderSent = false;
    _alertLevel = 0;
    _lastAlertAt = null;
    _snoozeUntil = null;
    _stats = const PostureSessionStats();
  }

  /// Tunda peringatan selama [PostureConfig.alertSnooze]. Pencatatan postur
  /// TETAP berjalan; setelah snooze habis, kondisi terbaru dievaluasi lagi.
  void snooze(DateTime now) {
    _snoozeUntil = now.add(config.alertSnooze);
  }

  /// Evaluasi satu sampel sensor terhadap baseline personal.
  PostureEvaluation evaluate({
    required SensorSample sample,
    required PostureBaseline baseline,
    ActivityContext activity = ActivityContext.still,
    bool orientationSettling = false,
  }) {
    final now = sample.timestamp;
    final step = _stepSince(now);
    _lastTimestamp = now;

    // -- Kondisi yang membuat evaluasi posisi ditangguhkan ------------------
    final isPaused =
        config.pauseInVehicle && activity == ActivityContext.inVehicle;
    if (isPaused) {
      _stats = _stats.copyWith(pausedDuration: _stats.pausedDuration + step);
      _resetWarningSession();
      return _build(
        sample: sample,
        status: PostureStatus.paused,
        deviation: PostureDeviation.none,
        activity: activity,
        alertLevel: 0,
        isMotionTransient: false,
      );
    }

    // -- Transisi orientasi (mis. portrait <-> landscape) --------------------
    // Selama orientasi belum stabil, JANGAN evaluasi posisi: reset timer Warning
    // + level, dan jangan hitung sebagai Normal/Warning.
    if (orientationSettling) {
      _resetWarningSession();
      return _build(
        sample: sample,
        status: PostureStatus.unreliable,
        deviation: PostureDeviation.none,
        activity: activity,
        alertLevel: 0,
        isMotionTransient: true,
      );
    }

    if (!sample.isGravityReliable) {
      // Sudut tidak bisa dipercaya: bekukan timer, jangan hitung durasi,
      // jangan naikkan level.
      return _build(
        sample: sample,
        status: PostureStatus.unreliable,
        deviation: PostureDeviation.none,
        activity: activity,
        alertLevel: 0,
        isMotionTransient: true,
      );
    }

    // -- Hitung penyimpangan terhadap baseline -----------------------------
    final deviation = computeDeviation(
      sample: sample,
      baseline: baseline,
      activity: activity,
      currentlyOutOfComfort: _wasOutOfComfort,
    );

    final isTransient = sample.angularSpeed > config.transientAngularSpeed;
    _stats = _stats.copyWith(activeDuration: _stats.activeDuration + step);

    if (deviation.isOutOfComfort) {
      _wasOutOfComfort = true;
      _stats = _stats.copyWith(badDuration: _stats.badDuration + step);
      // Saat HP sedang digerakkan, timer dibekukan (tidak nambah, tidak reset).
      if (!isTransient) _outOfComfortFor += step;
    } else {
      _wasOutOfComfort = false;
      _stats = _stats.copyWith(goodDuration: _stats.goodDuration + step);
      // Timer meluruh perlahan, bukan langsung nol, agar posisi yang
      // bolak-balik keluar-masuk zona nyaman tetap tercatat.
      final decay = step * config.recoveryDecayFactor;
      _outOfComfortFor =
          _outOfComfortFor > decay ? _outOfComfortFor - decay : Duration.zero;
      // Benar-benar pulih & stabil → reset level + cooldown (snooze tetap).
      if (_outOfComfortFor == Duration.zero) {
        _alertLevel = 0;
        _lastAlertAt = null;
      }
    }

    // -- Progressive Posture Alert -----------------------------------------
    var status =
        deviation.isOutOfComfort ? PostureStatus.drifting : PostureStatus.good;
    int firedLevel = 0;

    if (deviation.isOutOfComfort) {
      final target = _levelFor(_outOfComfortFor);
      if (target >= 1) status = PostureStatus.needsCorrection;

      final snoozed = _snoozeUntil != null && now.isBefore(_snoozeUntil!);
      if (!snoozed && !isTransient) {
        if (target > _alertLevel) {
          // Naik ke level baru → bunyikan sekali.
          firedLevel = target;
          _alertLevel = target;
          _lastAlertAt = now;
          _stats =
              _stats.copyWith(correctionCount: _stats.correctionCount + 1);
        } else if (_alertLevel == 3 &&
            _lastAlertAt != null &&
            now.difference(_lastAlertAt!) >= config.alertRepeatCooldown) {
          // Setelah Level 3, ulang maksimal sekali tiap cooldown.
          firedLevel = 3;
          _lastAlertAt = now;
          _stats =
              _stats.copyWith(correctionCount: _stats.correctionCount + 1);
        }
      }
    }

    return _build(
      sample: sample,
      status: status,
      deviation: deviation,
      activity: activity,
      alertLevel: firedLevel,
      isMotionTransient: isTransient,
    );
  }

  /// Level target (0-3) dari durasi Warning kontinu.
  int _levelFor(Duration warn) {
    if (warn >= config.alertLevel3) return 3;
    if (warn >= config.alertLevel2) return 2;
    if (warn >= config.alertLevel1) return 1;
    return 0;
  }

  void _resetWarningSession() {
    _outOfComfortFor = Duration.zero;
    _wasOutOfComfort = false;
    _alertLevel = 0;
    _lastAlertAt = null;
  }

  /// Perbandingan posisi sekarang dengan baseline. Dipisah agar bisa dipakai
  /// langsung (mis. untuk preview live di layar kalibrasi) tanpa mengubah
  /// state timer.
  PostureDeviation computeDeviation({
    required SensorSample sample,
    required PostureBaseline baseline,
    ActivityContext activity = ActivityContext.still,
    bool currentlyOutOfComfort = false,
  }) {
    final factor = _toleranceFactor(activity);

    final hysteresis = currentlyOutOfComfort ? config.comfortHysteresisDeg : 0.0;

    final downTol =
        math.max(1.0, config.downwardToleranceDeg * factor - hysteresis);
    final upTol = math.max(1.0, config.upwardToleranceDeg * factor - hysteresis);
    final rotTol =
        math.max(1.0, config.rotationToleranceDeg * factor - hysteresis);

    final tiltDelta = baseline.tiltDeg - sample.screenTiltDeg;
    final rotationDelta =
        AngleUtils.diffDeg(sample.rotationDeg, baseline.rotationDeg);

    final tiltExcess = tiltDelta >= 0
        ? math.max(0.0, tiltDelta - downTol)
        : math.max(0.0, -tiltDelta - upTol);

    final rotationExcess = sample.orientation.isResolved
        ? math.max(0.0, rotationDelta.abs() - rotTol)
        : 0.0;

    final severity = math.max(
      tiltExcess / (tiltDelta >= 0 ? downTol : upTol),
      rotationExcess / rotTol,
    );

    return PostureDeviation(
      tiltDeltaDeg: tiltDelta,
      rotationDeltaDeg: rotationDelta,
      tiltExcessDeg: tiltExcess,
      rotationExcessDeg: rotationExcess,
      severity: severity,
    );
  }

  double _toleranceFactor(ActivityContext activity) => switch (activity) {
        ActivityContext.walking => config.walkingToleranceFactor,
        ActivityContext.inVehicle => config.walkingToleranceFactor,
        _ => 1.0,
      };

  /// Selisih waktu antar sampel, dengan penjagaan terhadap lompatan besar
  /// (app sempat di background) dan jam yang mundur.
  Duration _stepSince(DateTime now) {
    final last = _lastTimestamp;
    if (last == null) return Duration.zero;
    final d = now.difference(last);
    if (d.isNegative || d > config.maxSampleGap) return Duration.zero;
    return d;
  }

  PostureEvaluation _build({
    required SensorSample sample,
    required PostureStatus status,
    required PostureDeviation deviation,
    required ActivityContext activity,
    required int alertLevel,
    required bool isMotionTransient,
  }) {
    final breakDue = _stats.usageDuration >= config.breakReminderAfter;
    final breakTriggered = breakDue && !_breakReminderSent;
    if (breakTriggered) _breakReminderSent = true;

    return PostureEvaluation(
      timestamp: sample.timestamp,
      status: status,
      deviation: deviation,
      sample: sample,
      orientation: sample.stableOrientation,
      activity: activity,
      outOfComfortFor: _outOfComfortFor,
      requiredDwell: config.alertLevel1,
      stats: _stats,
      alertLevel: alertLevel,
      breakReminderDue: breakTriggered,
      isMotionTransient: isMotionTransient,
    );
  }
}
