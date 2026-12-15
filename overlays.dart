import 'package:flutter/material.dart';

import '../theme/mova_colors.dart';

/// Overlay & system states MOVA (Bahasa Indonesia):
///   A. Peringatan koreksi posisi (dialog menonjol — gaya layar ke-4 referensi)
///   B. Pengingat istirahat
///   D. Penjelasan izin notifikasi
///   F. Konfirmasi aksi destruktif (logout, hapus akun)
/// (Kalibrasi ada di CalibrationScreen; status cloud ada di CloudSyncScreen.)
class MovaOverlays {
  const MovaOverlays._();

  /// A — Peringatan koreksi: dialog jelas dengan ilustrasi HP, instruksi
  /// spesifik, dan tombol "Mengerti" / "Ingatkan nanti". Dipicu HANYA oleh
  /// logika monitoring (bukan pop-up asal).
  static Future<void> postureAlert(
    BuildContext context, {
    required int level,
    required VoidCallback onSnooze,
  }) {
    final String message = switch (level) {
      3 => 'Posisi HP berada dalam kondisi Warning selama 5 menit. Saatnya '
          'menyesuaikan posisi atau mengambil jeda.',
      2 => 'Posisi HP berada dalam kondisi Warning selama 3 menit. Coba '
          'sesuaikan posisi atau beristirahat sejenak.',
      _ => 'Posisi HP terdeteksi kurang sesuai. Coba sesuaikan posisi '
          'penggunaan HP.',
    };
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              SizedBox(
                width: 92,
                height: 92,
                child: Stack(
                  alignment: Alignment.center,
                  children: <Widget>[
                    Container(
                      decoration: const BoxDecoration(
                          color: MovaColors.warningSurface,
                          shape: BoxShape.circle),
                    ),
                    const Icon(Icons.smartphone,
                        size: 40, color: MovaColors.textPrimary),
                    Positioned(
                      top: 8,
                      right: 10,
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: const BoxDecoration(
                            color: MovaColors.warning, shape: BoxShape.circle),
                        child: const Icon(Icons.priority_high,
                            size: 16, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text('Posisi perlu disesuaikan',
                  textAlign: TextAlign.center,
                  style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text('Peringatan Level $level dari 3',
                  style: const TextStyle(
                      color: MovaColors.warning,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5)),
              const SizedBox(height: 10),
              Text(message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: MovaColors.textSecondary, height: 1.5)),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Mengerti'),
              ),
              const SizedBox(height: 2),
              TextButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  onSnooze();
                },
                child: const Text('Tunda 5 menit'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// B — Pengingat istirahat (bottom sheet).
  static Future<void> breakReminder(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                  color: MovaColors.warnBg, shape: BoxShape.circle),
              child: const Icon(Icons.local_cafe_outlined,
                  color: MovaColors.yellowDark, size: 30),
            ),
            const SizedBox(height: 16),
            Text('Waktunya istirahat sejenak',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            const Text(
              'Kamu sudah cukup lama menatap layar. Istirahatkan mata dan '
              'lehermu — coba aturan 20-20-20: tiap 20 menit, lihat objek '
              'berjarak ±6 meter selama 20 detik.',
              textAlign: TextAlign.center,
              style: TextStyle(color: MovaColors.textMuted, height: 1.5),
            ),
            const SizedBox(height: 22),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Oke, saya istirahat'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Nanti saja'),
            ),
          ],
        ),
      ),
    );
  }

  /// D — Penjelasan izin notifikasi sebelum meminta ke sistem.
  static Future<bool> notificationExplainer(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Izinkan notifikasi?'),
        content: const Text(
          'MOVA memakai notifikasi untuk mengingatkan posisi dan waktu '
          'istirahat secara halus — termasuk saat pemantauan berjalan di '
          'latar belakang. Kamu bisa mengubahnya kapan saja di Pengaturan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Nanti saja'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Lanjut'),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  /// F — Konfirmasi aksi destruktif (logout, hapus akun, dll).
  static Future<bool> confirmDestructive(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Konfirmasi',
    bool danger = false,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: danger
                ? FilledButton.styleFrom(
                    backgroundColor: MovaColors.alert,
                    foregroundColor: Colors.white,
                  )
                : null,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return ok ?? false;
  }
}
