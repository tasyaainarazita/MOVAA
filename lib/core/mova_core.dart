/// MOVA core — barrel library.
///
/// Mengekspor seluruh modul inti (sensor, posture logic, guidance, feedback,
/// background bridge) sehingga UI dan test cukup mengimpor satu file:
///
/// ```dart
/// import 'package:mova/core/mova_core.dart';
/// ```
///
/// Modul-modul di bawah ini berasal dari dua sumber yang diintegrasikan:
///   * Sensor & Position Monitoring  — folder Naomi (sensors/ + posture/)
///   * Context, Feedback & Background — folder Checi (activity, guidance,
///     haptic, background)
library;

// --- Sensors -----------------------------------------------------------------
export 'sensors/vector3.dart';
export 'sensors/device_orientation.dart';
export 'sensors/sensor_sample.dart';
export 'sensors/sensor_service.dart';

// --- Posture logic -----------------------------------------------------------
export 'posture/posture_config.dart';
export 'posture/posture_state.dart';
export 'posture/posture_baseline.dart';
export 'posture/posture_analyzer.dart';
export 'posture/posture_monitor.dart';
export 'posture/calibration_controller.dart';
export 'posture/orientation_baseline_store.dart';
export 'posture/auto_recalibration_controller.dart';
export 'posture/activity_estimator.dart';

// --- Real-time correction guidance ------------------------------------------
export 'guidance/posture_guidance.dart';

// --- Gentle haptic feedback --------------------------------------------------
export 'feedback/haptic_feedback_service.dart';

// --- Android background monitoring bridge ------------------------------------
export 'background/background_posture_service.dart';
