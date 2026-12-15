import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../data/cloud/cloud_sync_service.dart';
import '../../../state/sync_controller.dart';
import '../../format.dart';
import '../../theme/mova_colors.dart';
import '../../widgets/widgets.dart';

/// Cloud & Pencadangan — status jujur, tanpa sukses palsu.
class CloudSyncScreen extends StatelessWidget {
  const CloudSyncScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final sync = context.watch<SyncController>();
    final status = sync.status;

    return Scaffold(
      appBar: AppBar(title: const Text('Cloud & Pencadangan')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            _statusCard(status),
            const SizedBox(height: 20),
            const SectionHeader('Yang akan dicadangkan'),
            ...sync.backedUpItems.map((e) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      const Icon(Icons.check,
                          size: 18, color: MovaColors.oliveDark),
                      const SizedBox(width: 10),
                      Expanded(
                          child: Text(e, style: const TextStyle(fontSize: 14))),
                    ],
                  ),
                )),
            const SizedBox(height: 16),
            const InfoBanner(
              kind: BannerKind.info,
              title: 'Kalibrasi bersifat per-perangkat',
              message:
                  'Profil, riwayat, dan progres bisa dipulihkan di HP baru '
                  'setelah cloud aktif — tetapi baseline kalibrasi tetap per '
                  'perangkat. Kalibrasi ulang di HP baru, jangan menyalin sudut.',
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: sync.busy ? null : () => sync.retrySync(),
              icon: const Icon(Icons.sync),
              label: Text(sync.isConfigured ? 'Sinkronkan' : 'Coba sinkron'),
            ),
            if (!sync.isConfigured) ...[
              const SizedBox(height: 10),
              const Text(
                'Tombol ini belum berfungsi sampai backend (mis. Firebase) '
                'dikonfigurasi. Lihat FIREBASE_SETUP.md untuk langkahnya.',
                textAlign: TextAlign.center,
                style: TextStyle(color: MovaColors.textFaint, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _statusCard(SyncStatus status) {
    final (color, icon, label) = switch (status.state) {
      SyncState.notConfigured => (
          MovaColors.yellowDark,
          Icons.cloud_queue,
          'Belum dikonfigurasi'
        ),
      SyncState.offline => (MovaColors.alert, Icons.cloud_off, 'Luring'),
      SyncState.error => (MovaColors.alert, Icons.error_outline, 'Gagal'),
      SyncState.syncing => (MovaColors.info, Icons.sync, 'Menyinkronkan…'),
      SyncState.success => (MovaColors.good, Icons.cloud_done, 'Tersinkron'),
      SyncState.idle => (MovaColors.olive, Icons.cloud_queue, 'Siap'),
    };

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: MovaColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MovaColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.16),
                    shape: BoxShape.circle),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 16)),
                    Text(
                      status.lastSyncAt == null
                          ? 'Sinkron terakhir: belum pernah'
                          : 'Sinkron terakhir: ${fmtTanggalJamId(status.lastSyncAt!)}',
                      style: const TextStyle(
                          color: MovaColors.textMuted, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (status.message != null) ...[
            const SizedBox(height: 12),
            Text(status.message!,
                style: const TextStyle(
                    color: MovaColors.textMuted, fontSize: 13, height: 1.4)),
          ],
        ],
      ),
    );
  }
}
