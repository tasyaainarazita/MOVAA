import 'package:flutter/material.dart';

import '../theme/mova_colors.dart';

/// Banner "Pemantauan Aktif" di dalam aplikasi (UI Naomi), meniru notifikasi
/// status bar untuk sesi yang sedang berjalan.
class ActiveMonitoringBanner extends StatelessWidget {
  const ActiveMonitoringBanner({
    required this.statusLine,
    required this.onStop,
    super.key,
  });

  /// Contoh: "Posisi Baik · Diam · 18 mnt".
  final String statusLine;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      decoration: BoxDecoration(
        color: MovaColors.surfaceAlt,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MovaColors.border),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Icon(Icons.spa_rounded,
                size: 18, color: MovaColors.ringStrong),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'MOVA · Pemantauan Aktif',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: MovaColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  statusLine,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: MovaColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onStop,
            style: TextButton.styleFrom(
              foregroundColor: MovaColors.cta,
              padding: const EdgeInsets.symmetric(horizontal: 10),
            ),
            child: const Text('Hentikan'),
          ),
        ],
      ),
    );
  }
}
