/// Model ringan khusus tampilan untuk komponen UI Naomi yang diporting.
/// Tidak memuat logika sensor — hanya agar widget tahu harus menggambar apa.
library;

/// Status yang memengaruhi warna & ekspresi [HeroStatusCircle].
enum HeroStatus { good, needsAdjustment, paused }

/// Satu batang pada grafik tren mingguan (Riwayat).
class DailyScoreUi {
  const DailyScoreUi({
    required this.label,
    required this.score,
    this.isToday = false,
  });

  final String label;
  final int score;
  final bool isToday;
}
