/// Logika murni Screen Time Monitoring (tanpa ketergantungan platform/UI).
///
/// Dipisahkan agar validasi batas, perhitungan persentase, aturan reminder
/// "sekali per hari", dan penggabungan riwayat harian bisa diuji penuh tanpa
/// perangkat Android. Semua fungsi di sini deterministik.
library;

/// Satu hari dalam milidetik.
const int kDayMs = 24 * 60 * 60 * 1000;

String _two(int n) => n.toString().padLeft(2, '0');

/// Kunci hari lokal `yyyy-MM-dd` (dipakai sebagai id riwayat & reset tengah malam).
String dayKey(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
    '${_two(d.month)}-${_two(d.day)}';

/// Ubah kunci hari `yyyy-MM-dd` kembali menjadi DateTime (tengah malam lokal).
/// Mengembalikan null bila format tidak valid.
DateTime? parseDayKey(String key) {
  final parts = key.split('-');
  if (parts.length != 3) return null;
  final y = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  final d = int.tryParse(parts[2]);
  if (y == null || m == null || d == null) return null;
  if (m < 1 || m > 12 || d < 1 || d > 31) return null;
  return DateTime(y, m, d);
}

/// Satu entri riwayat waktu layar harian.
class DailyScreenTime {
  const DailyScreenTime({required this.date, required this.total});

  /// Tengah malam lokal untuk hari tersebut.
  final DateTime date;

  /// Total waktu layar (aplikasi di depan) pada hari itu.
  final Duration total;

  String get key => dayKey(date);

  @override
  String toString() => 'DailyScreenTime($key, ${total.inMinutes}m)';
}

/// Hasil validasi input batas harian (jam + menit).
class LimitValidation {
  const LimitValidation._(this.limit, this.error);

  /// Durasi batas bila valid, atau null bila tidak valid.
  final Duration? limit;

  /// Pesan kesalahan Bahasa Indonesia bila tidak valid, atau null bila valid.
  final String? error;

  bool get isValid => limit != null;

  factory LimitValidation.valid(Duration limit) =>
      LimitValidation._(limit, null);
  factory LimitValidation.invalid(String error) =>
      LimitValidation._(null, error);
}

/// Validasi input batas waktu layar: jam 0-23, menit 0-59, total > 0.
///
/// Mengikuti ketentuan revisi V4: pengguna mengisi jam & menit terpisah; nilai
/// harus bilangan bulat tak negatif, menit 0-59, total positif dan tidak
/// melebihi satu hari (dijaga oleh jam maksimum 23).
LimitValidation validateLimit(int hours, int minutes) {
  if (hours < 0 || minutes < 0) {
    return LimitValidation.invalid('Nilai tidak boleh negatif.');
  }
  if (hours > 23) {
    return LimitValidation.invalid('Jam maksimal 23.');
  }
  if (minutes > 59) {
    return LimitValidation.invalid('Menit harus antara 0 dan 59.');
  }
  final totalMinutes = hours * 60 + minutes;
  if (totalMinutes <= 0) {
    return LimitValidation.invalid('Batas harus lebih dari 0 menit.');
  }
  return LimitValidation.valid(Duration(minutes: totalMinutes));
}

/// Rasio penggunaan terhadap batas (0..n). Mengembalikan null bila batas tidak
/// valid/0 agar UI tahu batas belum tersedia.
double? usageRatio(Duration used, Duration? limit) {
  if (limit == null || limit.inSeconds <= 0) return null;
  return used.inSeconds / limit.inSeconds;
}

/// Persentase bulat terhadap batas (bisa > 100). Null bila batas belum ada.
int? usagePercent(Duration used, Duration? limit) {
  final r = usageRatio(used, limit);
  if (r == null) return null;
  return (r * 100).round();
}

/// Ambang reminder waktu layar.
enum ScreenTimeThreshold { none, warn80, reached100 }

/// Status reminder per hari (untuk aturan "sekali per hari" + reset tengah malam).
class ReminderDayState {
  const ReminderDayState({
    required this.dayKey,
    this.fired80 = false,
    this.fired100 = false,
  });

  final String dayKey;
  final bool fired80;
  final bool fired100;

  ReminderDayState copyWith({bool? fired80, bool? fired100}) => ReminderDayState(
        dayKey: dayKey,
        fired80: fired80 ?? this.fired80,
        fired100: fired100 ?? this.fired100,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'day': dayKey,
        'f80': fired80,
        'f100': fired100,
      };

  factory ReminderDayState.fromJson(Map<String, dynamic> json) =>
      ReminderDayState(
        dayKey: (json['day'] as String?) ?? '',
        fired80: json['f80'] as bool? ?? false,
        fired100: json['f100'] as bool? ?? false,
      );

  /// Kosong untuk hari tertentu (belum ada reminder yang dikirim).
  factory ReminderDayState.empty(String dayKey) =>
      ReminderDayState(dayKey: dayKey);
}

/// Tentukan ambang mana yang perlu dikirim SAAT INI berdasarkan penggunaan,
/// batas, dan status yang sudah dikirim hari ini.
///
/// Aturan:
///   * < 80% batas          → none.
///   * >= 100% batas        → reached100 (kecuali sudah dikirim) — diutamakan
///     meski 80% belum sempat dikirim, agar tidak mengirim dua notifikasi.
///   * 80%..<100% batas     → warn80 (kecuali sudah dikirim).
ScreenTimeThreshold evaluateThreshold({
  required Duration used,
  required Duration? limit,
  required bool fired80,
  required bool fired100,
}) {
  final ratio = usageRatio(used, limit);
  if (ratio == null) return ScreenTimeThreshold.none;
  if (ratio >= 1.0) {
    return fired100 ? ScreenTimeThreshold.none : ScreenTimeThreshold.reached100;
  }
  if (ratio >= 0.8) {
    return fired80 ? ScreenTimeThreshold.none : ScreenTimeThreshold.warn80;
  }
  return ScreenTimeThreshold.none;
}

/// Gabungkan riwayat tersimpan dengan data baru dari perangkat.
///
/// Aturan agar data historis tidak menyusut saat event lama dibersihkan Android:
///   * Hari ini (`todayKey`): data perangkat dianggap otoritatif → ditimpa.
///   * Hari lampau: ambil nilai TERBESAR antara tersimpan dan data perangkat
///     (event hari lampau bisa terpotong sehingga lebih kecil).
///   * Hari yang hanya ada di riwayat lama tetap dipertahankan.
Map<String, Duration> mergeHistory(
  Map<String, Duration> stored,
  Map<String, Duration> fresh,
  String todayKey,
) {
  final merged = Map<String, Duration>.from(stored);
  fresh.forEach((key, value) {
    if (key == todayKey) {
      merged[key] = value;
    } else {
      final prev = merged[key];
      if (prev == null || value > prev) {
        merged[key] = value;
      }
    }
  });
  return merged;
}

/// Encode riwayat menjadi JSON map `{ 'yyyy-MM-dd': millis }`.
Map<String, dynamic> encodeHistory(Map<String, Duration> history) {
  return history.map((key, value) => MapEntry(key, value.inMilliseconds));
}

/// Decode riwayat dari JSON map `{ 'yyyy-MM-dd': millis }`.
Map<String, Duration> decodeHistory(Map<String, dynamic> json) {
  final out = <String, Duration>{};
  json.forEach((key, value) {
    if (parseDayKey(key) == null) return;
    final ms = value is int
        ? value
        : (value is num ? value.toInt() : int.tryParse('$value'));
    if (ms != null && ms >= 0) {
      out[key] = Duration(milliseconds: ms);
    }
  });
  return out;
}

/// Ubah map riwayat menjadi daftar [DailyScreenTime] terurut terbaru dulu.
/// [limitDays] membatasi jumlah hari yang dikembalikan (null = semua).
List<DailyScreenTime> historyToList(
  Map<String, Duration> history, {
  int? limitDays,
}) {
  final entries = <DailyScreenTime>[];
  history.forEach((key, value) {
    final date = parseDayKey(key);
    if (date != null) {
      entries.add(DailyScreenTime(date: date, total: value));
    }
  });
  entries.sort((a, b) => b.date.compareTo(a.date));
  if (limitDays != null && entries.length > limitDays) {
    return entries.sublist(0, limitDays);
  }
  return entries;
}
