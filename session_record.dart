import '../sensors/device_orientation.dart';
import '../posture/posture_state.dart';

/// Rekaman satu sesi monitoring untuk Journal/History.
///
/// Dibentuk dari [PostureSessionStats] yang dihasilkan engine saat
/// `stopMonitoring()` dipanggil. TIDAK ada data dummy — hanya sesi nyata yang
/// benar-benar dijalankan pengguna yang masuk ke sini.
class SessionRecord {
  const SessionRecord({
    required this.id,
    required this.startedAt,
    required this.endedAt,
    required this.positionScore,
    required this.correctionCount,
    required this.activeMs,
    required this.goodMs,
    required this.badMs,
    required this.pausedMs,
    required this.orientation,
  });

  final String id;
  final DateTime startedAt;
  final DateTime endedAt;
  final double positionScore;
  final int correctionCount;
  final int activeMs;
  final int goodMs;
  final int badMs;
  final int pausedMs;

  /// Orientasi dominan sesi (slot baseline yang dipakai).
  final ScreenOrientation orientation;

  Duration get duration => endedAt.difference(startedAt);
  Duration get activeDuration => Duration(milliseconds: activeMs);
  double get goodRatio => activeMs == 0 ? 0 : goodMs / activeMs;

  factory SessionRecord.fromStats({
    required DateTime startedAt,
    required DateTime endedAt,
    required PostureSessionStats stats,
    required ScreenOrientation orientation,
    String? id,
  }) {
    return SessionRecord(
      id: id ?? 's_${startedAt.microsecondsSinceEpoch}',
      startedAt: startedAt,
      endedAt: endedAt,
      positionScore: stats.positionScore,
      correctionCount: stats.correctionCount,
      activeMs: stats.activeDuration.inMilliseconds,
      goodMs: stats.goodDuration.inMilliseconds,
      badMs: stats.badDuration.inMilliseconds,
      pausedMs: stats.pausedDuration.inMilliseconds,
      orientation: orientation,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'startedAt': startedAt.toIso8601String(),
        'endedAt': endedAt.toIso8601String(),
        'positionScore': positionScore,
        'correctionCount': correctionCount,
        'activeMs': activeMs,
        'goodMs': goodMs,
        'badMs': badMs,
        'pausedMs': pausedMs,
        'orientation': orientation.name,
      };

  factory SessionRecord.fromJson(Map<String, dynamic> json) {
    return SessionRecord(
      id: json['id'] as String,
      startedAt: DateTime.parse(json['startedAt'] as String),
      endedAt: DateTime.parse(json['endedAt'] as String),
      positionScore: (json['positionScore'] as num).toDouble(),
      correctionCount: (json['correctionCount'] as num).toInt(),
      activeMs: (json['activeMs'] as num).toInt(),
      goodMs: (json['goodMs'] as num).toInt(),
      badMs: (json['badMs'] as num).toInt(),
      pausedMs: (json['pausedMs'] as num).toInt(),
      orientation: ScreenOrientation.values.firstWhere(
        (o) => o.name == json['orientation'],
        orElse: () => ScreenOrientation.portrait,
      ),
    );
  }
}
