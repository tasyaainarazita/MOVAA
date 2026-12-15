import 'package:flutter/material.dart';

import '../../core/journal/session_record.dart';

/// Badge kebiasaan sehat. Status unlocked dihitung dari data sesi NYATA
/// (Journal), bukan dummy permanen.
class Achievement {
  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.unlocked,
    required this.progress,
  });

  final String id;
  final String title;
  final String description;
  final IconData icon;
  final bool unlocked;

  /// 0..1 progres menuju terbuka (untuk badge yang belum tercapai).
  final double progress;
}

/// Mesin evaluasi achievement dari riwayat sesi.
class AchievementEngine {
  const AchievementEngine._();

  static List<Achievement> evaluate(List<SessionRecord> sessions) {
    final sessionCount = sessions.length;
    final totalActiveMin = sessions.fold<int>(
            0, (sum, s) => sum + s.activeMs) /
        60000.0;
    final bestScore = sessions.isEmpty
        ? 0.0
        : sessions.map((s) => s.positionScore).reduce((a, b) => a > b ? a : b);
    final goodSessions =
        sessions.where((s) => s.positionScore >= 80).length;
    final distinctDays = sessions
        .map((s) =>
            DateTime(s.startedAt.year, s.startedAt.month, s.startedAt.day))
        .toSet()
        .length;

    double ratio(num value, num target) =>
        target == 0 ? 0 : (value / target).clamp(0.0, 1.0).toDouble();

    return [
      Achievement(
        id: 'first_session',
        title: 'Langkah Pertama',
        description: 'Selesaikan sesi monitoring pertamamu.',
        icon: Icons.flag_outlined,
        unlocked: sessionCount >= 1,
        progress: ratio(sessionCount, 1),
      ),
      Achievement(
        id: 'getting_steady',
        title: 'Mulai Stabil',
        description: 'Jalankan 3 sesi monitoring.',
        icon: Icons.timeline,
        unlocked: sessionCount >= 3,
        progress: ratio(sessionCount, 3),
      ),
      Achievement(
        id: 'good_posture',
        title: 'Masuk Zona',
        description: 'Capai skor posisi 80+ dalam satu sesi.',
        icon: Icons.verified_outlined,
        unlocked: bestScore >= 80,
        progress: ratio(bestScore, 80),
      ),
      Achievement(
        id: 'consistency',
        title: 'Pembangun Kebiasaan',
        description: 'Punya 3 sesi dengan skor 80+.',
        icon: Icons.local_fire_department_outlined,
        unlocked: goodSessions >= 3,
        progress: ratio(goodSessions, 3),
      ),
      Achievement(
        id: 'active_week',
        title: 'Minggu Konsisten',
        description: 'Aktif monitoring di 5 hari berbeda.',
        icon: Icons.calendar_month_outlined,
        unlocked: distinctDays >= 5,
        progress: ratio(distinctDays, 5),
      ),
      Achievement(
        id: 'focused_hour',
        title: 'Satu Jam Penuh',
        description: 'Kumpulkan total 60 menit waktu monitoring aktif.',
        icon: Icons.self_improvement_outlined,
        unlocked: totalActiveMin >= 60,
        progress: ratio(totalActiveMin, 60),
      ),
    ];
  }
}
