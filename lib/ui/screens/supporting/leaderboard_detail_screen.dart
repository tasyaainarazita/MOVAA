import 'package:flutter/material.dart';

import '../../theme/mova_colors.dart';
import '../../widgets/widgets.dart';

/// Rincian peringkat — kriteria penilaian transparan + privasi/opt-out.
class LeaderboardDetailScreen extends StatelessWidget {
  const LeaderboardDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cara peringkat dihitung')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            const InfoBanner(
              kind: BannerKind.planned,
              message:
                  'Papan peringkat publik belum aktif (butuh backend cloud). '
                  'Aturan di bawah menjelaskan cara kerjanya nanti.',
            ),
            const SizedBox(height: 20),
            const SectionHeader('Dinilai dari konsistensi, bukan lama layar'),
            _rule(
                Icons.calendar_month_outlined,
                'Konsistensi kebiasaan sehat',
                'Peringkat dihitung dari seberapa konsisten kamu menjaga posisi '
                    'nyaman dan beristirahat — bukan dari siapa yang paling lama '
                    'menatap HP.'),
            _rule(
                Icons.functions,
                'Rumus transparan',
                'Konsistensi = 60% rata-rata skor posisi + 40% faktor hari '
                    'aktif dalam periode. Rumus yang sama memberi pratinjau '
                    'lokalmu di halaman Komunitas.'),
            _rule(
                Icons.event_note_outlined,
                'Periode mingguan & bulanan',
                'Papan terpisah untuk rentang mingguan dan bulanan agar semua '
                    'mulai dari awal.'),
            const SizedBox(height: 10),
            const SectionHeader('Privasi'),
            _rule(
                Icons.visibility_off_outlined,
                'Hanya jika ikut serta',
                'Kamu hanya muncul bila ikut serta (opt-in). Kamu bisa keluar '
                    'kapan saja dari halaman Komunitas.'),
            _rule(
                Icons.badge_outlined,
                'Hanya nickname',
                'Hanya nickname publik dan skor konsistensimu yang ditampilkan. '
                    'Email, data sensor mentah, dan detail profil pribadi tidak '
                    'pernah dibagikan.'),
          ],
        ),
      ),
    );
  }

  Widget _rule(IconData icon, String title, String body) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: MovaColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MovaColors.divider),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: MovaColors.oliveDark, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 3),
                Text(body,
                    style: const TextStyle(
                        color: MovaColors.textMuted,
                        fontSize: 13.5,
                        height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
