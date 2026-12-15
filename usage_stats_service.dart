import 'package:flutter/services.dart';

/// Jembatan ke Android `UsageStatsManager` melalui MethodChannel khusus
/// (terpisah dari channel background posture agar fitur Screen Time benar-benar
/// independen dari pemantauan postur).
///
/// Semua pemanggilan native dibungkus try/catch: pada platform non-Android atau
/// bila izin belum diberikan, bridge gagal dengan aman tanpa memalsukan data.
class UsageStatsService {
  UsageStatsService({MethodChannel? channel})
      : _channel = channel ??
            const MethodChannel('com.kelompok6.mova/usage_stats');

  final MethodChannel _channel;

  /// Apakah izin Usage Access (PACKAGE_USAGE_STATS) sudah diberikan.
  Future<bool> hasPermission() async {
    try {
      return await _channel.invokeMethod<bool>('hasUsageAccess') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Buka layar sistem "Usage Access" agar pengguna memberi izin.
  Future<void> openPermissionSettings() async {
    try {
      await _channel.invokeMethod<void>('openUsageAccessSettings');
    } catch (_) {
      // Non-Android / tidak tersedia: diabaikan dengan aman.
    }
  }

  /// Ambil total waktu layar (aplikasi di depan) per hari untuk [days] hari
  /// terakhir termasuk hari ini. Hasil: map `yyyy-MM-dd` → milidetik.
  ///
  /// Mengembalikan map kosong bila izin belum ada atau terjadi error.
  Future<Map<String, int>> screenTimeByDay({int days = 7}) async {
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>(
        'queryScreenTimeByDay',
        <String, dynamic>{'days': days},
      );
      if (result == null) return <String, int>{};
      final out = <String, int>{};
      result.forEach((key, value) {
        final ms = value is int
            ? value
            : (value is num ? value.toInt() : int.tryParse('$value'));
        if (ms != null && ms >= 0) out[key] = ms;
      });
      return out;
    } catch (_) {
      return <String, int>{};
    }
  }

  /// Kirim heads-up reminder waktu layar lewat channel notifikasi khusus
  /// (`mova_screentime`, ID terpisah) sehingga tidak membatalkan atau
  /// memicu notifikasi peringatan postur.
  Future<void> postReminder({
    required String title,
    required String message,
  }) async {
    try {
      await _channel.invokeMethod<void>('postReminder', <String, dynamic>{
        'title': title,
        'message': message,
      });
    } catch (_) {
      // Non-Android / tidak tersedia: diabaikan dengan aman.
    }
  }
}
