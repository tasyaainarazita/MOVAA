import '../../core/journal/session_record.dart';

enum LeaderboardPeriod { weekly, monthly }

/// Satu baris leaderboard (terisi saat backend community aktif).
class LeaderboardEntry {
  const LeaderboardEntry({
    required this.rank,
    required this.nickname,
    required this.consistencyScore,
    this.isCurrentUser = false,
  });

  final int rank;
  final String nickname;
  final int consistencyScore;
  final bool isCurrentUser;
}

/// Ringkasan konsistensi kebiasaan sehat milik pengguna sendiri (LOKAL).
///
/// Ini dihitung dari Journal perangkat ini saja, sebagai pratinjau pribadi —
/// BUKAN ranking publik. Ranking antar-pengguna baru tersedia saat backend
/// community dikonfigurasi.
class LocalHabitStats {
  const LocalHabitStats({
    required this.consistencyScore,
    required this.activeDays,
    required this.totalSessions,
    required this.avgPositionScore,
  });

  final int consistencyScore; // 0..100
  final int activeDays; // jumlah hari berbeda ada sesi (30 hari terakhir)
  final int totalSessions;
  final double avgPositionScore;

  static const empty = LocalHabitStats(
    consistencyScore: 0,
    activeDays: 0,
    totalSessions: 0,
    avgPositionScore: 0,
  );
}

/// Kontrak Community/Leaderboard yang dipakai `CommunityController`.
/// Implementasi:
///   * [CommunityRepository]         — STUB JUJUR lokal (default).
///   * `FirebaseCommunityRepository` — leaderboard Firestore (bila aktif).
abstract class CommunityBackend {
  bool get isBackendAvailable;
  Future<List<LeaderboardEntry>> fetchLeaderboard(LeaderboardPeriod period);
  LocalHabitStats computeLocalStats(List<SessionRecord> sessions);
}

/// Community/Leaderboard — penilaian berdasarkan KONSISTENSI kebiasaan sehat,
/// bukan durasi screen-time terpanjang.
///
/// STUB JUJUR (default): tidak ada backend, jadi [isBackendAvailable] = false
/// dan daftar ranking publik kosong (coming soon). Tidak ada ranking palsu.
/// Yang bisa ditampilkan adalah statistik konsistensi lokal pengguna sendiri.
class CommunityRepository implements CommunityBackend {
  const CommunityRepository();

  @override
  bool get isBackendAvailable => false;

  /// Ranking publik — kosong sampai backend ada.
  @override
  Future<List<LeaderboardEntry>> fetchLeaderboard(
    LeaderboardPeriod period,
  ) async =>
      const <LeaderboardEntry>[];

  /// Pratinjau konsistensi lokal pengguna (dari Journal perangkat).
  ///
  /// Rumus transparan:
  ///   consistency = 0.6 * rata-rata position score (30 hari terakhir)
  ///              + 0.4 * (hari aktif / 14, dibatasi 100%)
  @override
  LocalHabitStats computeLocalStats(List<SessionRecord> sessions) {
    if (sessions.isEmpty) return LocalHabitStats.empty;

    final now = DateTime.now();
    final recent = sessions
        .where((s) => now.difference(s.startedAt).inDays < 30)
        .toList();
    if (recent.isEmpty) return LocalHabitStats.empty;

    final avgScore =
        recent.map((s) => s.positionScore).reduce((a, b) => a + b) /
            recent.length;

    final days = recent
        .map((s) => DateTime(s.startedAt.year, s.startedAt.month, s.startedAt.day))
        .toSet()
        .length;

    final dayFactor = (days / 14).clamp(0.0, 1.0) * 100;
    final consistency = (0.6 * avgScore + 0.4 * dayFactor).round().clamp(0, 100);

    return LocalHabitStats(
      consistencyScore: consistency,
      activeDays: days,
      totalSessions: recent.length,
      avgPositionScore: avgScore,
    );
  }
}
