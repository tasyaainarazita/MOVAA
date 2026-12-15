import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../data/community/community_repository.dart';
import '../../../state/community_controller.dart';
import '../../../state/journal_controller.dart';
import '../../routes.dart';
import '../../theme/mova_colors.dart';
import '../../widgets/widgets.dart';

/// Komunitas & Peringkat — penilaian berdasarkan KONSISTENSI kebiasaan sehat
/// (bukan durasi screen-time terlama). Opt-in, privasi terjaga, tanpa ranking
/// palsu. Dibuka dari Profil.
class CommunityScreen extends StatelessWidget {
  const CommunityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final community = context.watch<CommunityController>();
    final journal = context.watch<JournalController>();
    final stats = community.localStats(journal.sessions);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Komunitas & Peringkat'),
        actions: [
          IconButton(
            tooltip: 'Pencapaian',
            onPressed: () =>
                Navigator.of(context).pushNamed(Routes.achievements),
            icon: const Icon(Icons.emoji_events_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            _localCard(context, stats),
            const SizedBox(height: 20),
            const SectionHeader('Papan peringkat'),
            if (community.isBackendAvailable)
              _Leaderboard(community: community)
            else
              const InfoBanner(
                kind: BannerKind.planned,
                title: 'Papan peringkat publik segera hadir',
                message:
                    'Peringkat berdasarkan konsistensi kebiasaan sehat butuh '
                    'backend cloud (belum dikonfigurasi). Tidak ada peringkat '
                    'contoh yang ditampilkan.',
              ),
            const SizedBox(height: 14),
            _optInCard(context, community),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () =>
                  Navigator.of(context).pushNamed(Routes.leaderboardDetail),
              icon: const Icon(Icons.leaderboard_outlined, size: 20),
              label: const Text('Cara peringkat dihitung'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _localCard(BuildContext context, LocalHabitStats stats) {
    final hasData = stats.totalSessions > 0;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: MovaColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: MovaColors.divider),
      ),
      child: Row(
        children: [
          ScoreRing(
            score: stats.consistencyScore.toDouble(),
            size: 96,
            label: 'lokal',
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Konsistensimu',
                    style:
                        TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 4),
                Text(
                  hasData
                      ? '${stats.activeDays} hari aktif · '
                          '${stats.totalSessions} sesi dalam 30 hari'
                      : 'Jalankan beberapa sesi untuk membangun konsistensi '
                          'lokalmu.',
                  style: const TextStyle(
                      color: MovaColors.textMuted, fontSize: 13, height: 1.4),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Pratinjau pribadi dari perangkat ini saja — bukan peringkat '
                  'publik.',
                  style:
                      TextStyle(color: MovaColors.textFaint, fontSize: 11.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _optInCard(BuildContext context, CommunityController c) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: MovaColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MovaColors.divider),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Ikut papan peringkat',
                    style:
                        TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                const SizedBox(height: 3),
                Text(
                  c.optedIn
                      ? 'Kamu ikut serta. Hanya nickname & skor konsistensi '
                          'yang akan dibagikan saat fitur ini aktif.'
                      : 'Ikut serta untuk membagikan hanya nickname & skor '
                          'konsistensi. Email dan data sensor mentah tidak '
                          'pernah dibagikan.',
                  style: const TextStyle(
                      color: MovaColors.textMuted, fontSize: 13, height: 1.4),
                ),
              ],
            ),
          ),
          Switch(value: c.optedIn, onChanged: c.setOptIn),
        ],
      ),
    );
  }
}

/// Daftar peringkat nyata — hanya saat backend cloud tersedia.
class _Leaderboard extends StatelessWidget {
  const _Leaderboard({required this.community});

  final CommunityController community;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<LeaderboardEntry>>(
      future: community.leaderboard(LeaderboardPeriod.weekly),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final entries = snap.data ?? const <LeaderboardEntry>[];
        if (entries.isEmpty) {
          return const InfoBanner(
            kind: BannerKind.info,
            message:
                'Belum ada peserta. Ikut serta dan sinkronkan untuk muncul di '
                'papan peringkat.',
          );
        }
        return Column(
          children: entries.map((e) {
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: e.isCurrentUser
                    ? MovaColors.goodBg
                    : MovaColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: MovaColors.divider),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 28,
                    child: Text('${e.rank}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15)),
                  ),
                  Expanded(
                    child: Text(e.nickname,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 14.5)),
                  ),
                  Text('${e.consistencyScore}',
                      style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: MovaColors.good,
                          fontSize: 15)),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }
}
