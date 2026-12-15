import 'package:flutter/material.dart';

import '../format.dart';
import '../theme/mova_colors.dart';
import 'mova_card.dart';

/// Kartu "Waktu Layar Hari Ini" (UI Naomi).
///
/// Menampilkan status jujur:
///   * Izin belum dicek → placeholder singkat.
///   * Izin belum diberikan → ajakan beri izin (tanpa angka nol palsu).
///   * Izin diberikan, batas belum diatur → durasi + ajakan atur batas.
///   * Izin diberikan, batas diatur → durasi, batas, progress bar, persentase.
class ScreenTimeCard extends StatelessWidget {
  const ScreenTimeCard({
    super.key,
    required this.permissionChecked,
    required this.granted,
    required this.used,
    required this.limit,
    required this.percent,
    required this.onGrant,
    required this.onManageLimit,
  });

  final bool permissionChecked;
  final bool granted;
  final Duration used;
  final Duration? limit;
  final int? percent;
  final VoidCallback onGrant;
  final VoidCallback onManageLimit;

  @override
  Widget build(BuildContext context) {
    if (!permissionChecked) {
      return _shell(
        child: Row(
          children: const <Widget>[
            _IconBadge(icon: Icons.schedule_rounded),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Waktu Layar Hari Ini',
                      style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: MovaColors.textPrimary)),
                  SizedBox(height: 4),
                  Text('Memeriksa izin akses…',
                      style: TextStyle(
                          fontSize: 12.5, color: MovaColors.textSecondary)),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (!granted) {
      return _shell(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: const <Widget>[
                _IconBadge(icon: Icons.schedule_rounded),
                SizedBox(width: 12),
                Expanded(
                  child: Text('Waktu Layar Hari Ini',
                      style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: MovaColors.textPrimary)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Beri izin Akses Penggunaan agar MOVA bisa menampilkan total waktu '
              'layar harianmu. MOVA hanya membaca durasi penggunaan, bukan isi '
              'layar.',
              style: TextStyle(
                  fontSize: 12.5, color: MovaColors.textSecondary, height: 1.4),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onGrant,
                icon: const Icon(Icons.lock_open_rounded, size: 18),
                label: const Text('Beri izin akses'),
              ),
            ),
          ],
        ),
      );
    }

    final hasLimit = limit != null;
    final pct = percent ?? 0;
    final ratio = (pct / 100).clamp(0.0, 1.0);
    final Color barColor = pct >= 100
        ? MovaColors.warning
        : (pct >= 80 ? MovaColors.warning : MovaColors.good);

    return _shell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const _IconBadge(icon: Icons.schedule_rounded),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const <Widget>[
                    Text('Waktu Layar Hari Ini',
                        style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: MovaColors.textPrimary)),
                    SizedBox(height: 2),
                    Text('Total penggunaan perangkat',
                        style: TextStyle(
                            fontSize: 12, color: MovaColors.textSecondary)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            fmtJamMenitId(used),
            style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: MovaColors.textPrimary),
          ),
          const SizedBox(height: 10),
          if (hasLimit) ...<Widget>[
            _ProgressBar(ratio: ratio, color: barColor),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text('$pct% dari batas',
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: barColor)),
                Text('Batas: ${fmtJamMenitId(limit!)}',
                    style: const TextStyle(
                        fontSize: 12.5, color: MovaColors.textSecondary)),
              ],
            ),
          ] else
            const Text('Batas harian belum diatur.',
                style: TextStyle(
                    fontSize: 12.5, color: MovaColors.textSecondary)),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onManageLimit,
              icon: const Icon(Icons.tune_rounded, size: 18),
              label: Text(hasLimit ? 'Ubah batas waktu layar' : 'Atur batas waktu layar'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _shell({required Widget child}) =>
      MovaCard(padding: const EdgeInsets.all(16), child: child);
}

class _IconBadge extends StatelessWidget {
  const _IconBadge({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: MovaColors.ringStrong.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 20, color: MovaColors.ringStrong),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.ratio, required this.color});

  final double ratio;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: Stack(
        children: <Widget>[
          Container(height: 10, color: MovaColors.surfaceAlt),
          FractionallySizedBox(
            widthFactor: ratio,
            child: Container(height: 10, color: color),
          ),
        ],
      ),
    );
  }
}
