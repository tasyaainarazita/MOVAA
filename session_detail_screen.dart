import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/journal/session_record.dart';
import '../../../state/journal_controller.dart';
import '../../format.dart';
import '../../overlays/overlays.dart';
import '../../theme/mova_colors.dart';
import '../../widgets/widgets.dart';

class SessionDetailScreen extends StatelessWidget {
  const SessionDetailScreen({super.key, required this.record});

  final SessionRecord record;

  @override
  Widget build(BuildContext context) {
    final totalMs = record.goodMs + record.badMs + record.pausedMs;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail sesi'),
        actions: [
          IconButton(
            tooltip: 'Hapus sesi',
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              final ok = await MovaOverlays.confirmDestructive(
                context,
                title: 'Hapus sesi ini?',
                message: 'Catatan ini akan dihapus dari Riwayat di perangkat '
                    'ini. Tindakan ini tidak bisa dibatalkan.',
                confirmLabel: 'Hapus',
                danger: true,
              );
              if (!ok || !context.mounted) return;
              await context.read<JournalController>().delete(record.id);
              if (context.mounted) Navigator.of(context).pop();
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Row(
              children: [
                ScoreRing(score: record.positionScore, size: 92, label: 'skor'),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fmtTanggalLengkapId(record.startedAt),
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 16),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${fmtJam(record.startedAt)} – ${fmtJam(record.endedAt)}',
                        style: const TextStyle(color: MovaColors.textMuted),
                      ),
                      const SizedBox(height: 8),
                      StatusPill(
                        label: record.orientation.isLandscape
                            ? 'Lanskap'
                            : 'Potret',
                        icon: record.orientation.isLandscape
                            ? Icons.stay_current_landscape
                            : Icons.stay_current_portrait,
                        dense: true,
                        color: MovaColors.oliveDark,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: MetricTile(
                    label: 'Durasi aktif',
                    value: fmtDurasiId(record.activeDuration),
                    icon: Icons.timer_outlined,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: MetricTile(
                    label: 'Koreksi',
                    value: '${record.correctionCount}',
                    icon: Icons.notifications_none,
                    accent: MovaColors.yellowDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const SectionHeader('Rincian waktu'),
            _breakdown(totalMs),
            const SizedBox(height: 18),
            const InfoBanner(
              kind: BannerKind.info,
              message:
                  'MOVA menyimpan ringkasan sesi, bukan jejak per detik, jadi '
                  'tidak ada grafik lini-masa rinci untuk sesi ini.',
            ),
          ],
        ),
      ),
    );
  }

  Widget _breakdown(int totalMs) {
    if (totalMs == 0) {
      return const Text('Tidak ada data aktif terekam.',
          style: TextStyle(color: MovaColors.textMuted));
    }
    Widget bar(String label, int ms, Color color) {
      final pct = ms / totalMs;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(label, style: const TextStyle(fontSize: 13.5)),
                Text('${(pct * 100).toStringAsFixed(0)}%',
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 5),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: pct,
                minHeight: 9,
                backgroundColor: MovaColors.surfaceAlt,
                valueColor: AlwaysStoppedAnimation(color),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        bar('Posisi nyaman', record.goodMs, MovaColors.good),
        bar('Di luar zona nyaman', record.badMs, MovaColors.alert),
        if (record.pausedMs > 0) bar('Dijeda', record.pausedMs, MovaColors.info),
      ],
    );
  }
}
