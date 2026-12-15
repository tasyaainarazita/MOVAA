import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/mova_core.dart';
import '../../../data/local/local_store.dart';
import '../../../state/monitor_controller.dart';
import '../../../state/settings_controller.dart';
import '../../overlays/overlays.dart';
import '../../routes.dart';
import '../../theme/mova_colors.dart';
import '../../widgets/widgets.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _channel =
      MethodChannel('com.kelompok6.mova/background_service');

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>();
    final monitor = context.watch<MonitorController>();

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            const SectionHeader('Pemantauan'),
            _switchTile(
              'Getar pengingat yang halus',
              'Getaran lembut saat posisi perlu dikoreksi.',
              s.hapticEnabled,
              s.setHaptic,
            ),
            _switchTile(
              'Suara peringatan',
              'Bunyikan suara singkat pada peringatan Level 3. Default mati.',
              s.soundEnabled,
              s.setSound,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: const <Widget>[
                  Icon(Icons.screen_rotation_outlined,
                      color: MovaColors.good, size: 22),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('Deteksi orientasi otomatis',
                            style: TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 15)),
                        SizedBox(height: 2),
                        Text(
                          'MOVA mengenali portrait & lanskap otomatis saat '
                          'memantau, dan menyesuaikan evaluasi tanpa menimpa '
                          'posisi acuanmu.',
                          style: TextStyle(
                              color: MovaColors.textSecondary,
                              fontSize: 12.5,
                              height: 1.35),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 8),
                  MovaStatusPill(
                      label: 'Aktif',
                      color: MovaColors.good,
                      background: MovaColors.goodSurface),
                ],
              ),
            ),
            _switchTile(
              'Pemantauan latar belakang (Android)',
              'Tetap memantau lewat foreground service saat aplikasi di latar '
                  'belakang. Butuh izin notifikasi dan pengujian di HP.',
              s.backgroundEnabled,
              s.setBackground,
            ),
            const SizedBox(height: 10),
            const SectionHeader('Waktu layar'),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.schedule_outlined),
              title: const Text('Batas & pengingat waktu layar',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text(
                  'Atur batas harian (jam & menit) dan pengingat 80%/100%. '
                  'Independen dari pemantauan postur.'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).pushNamed(Routes.screenTime),
            ),
            const SizedBox(height: 10),
            const SectionHeader('Pengingat istirahat'),
            _breakSelector(context, s),
            const SizedBox(height: 16),
            const SectionHeader('Notifikasi'),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.notifications_active_outlined),
              title: const Text('Izin notifikasi',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text(
                  'Diperlukan untuk pengingat di latar belakang.'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _requestNotif(context),
            ),
            const SizedBox(height: 16),
            const SectionHeader('Posisi acuan (per perangkat)'),
            _baselineTile(context, monitor, 'Potret',
                monitor.portraitBaseline, ScreenOrientation.portrait),
            _baselineTile(context, monitor, 'Lanskap',
                monitor.landscapeBaseline, ScreenOrientation.landscapeLeft),
            const SizedBox(height: 8),
            const InfoBanner(
              kind: BannerKind.info,
              message:
                  'Baseline kalibrasi disimpan di perangkat ini. HP baru punya '
                  'sensor berbeda, jadi kalibrasi ulang di sana — jangan menyalin '
                  'sudut.',
            ),
          ],
        ),
      ),
    );
  }

  Widget _switchTile(
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 15)),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: const TextStyle(
                        color: MovaColors.textMuted,
                        fontSize: 12.5,
                        height: 1.35)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }

  Widget _breakSelector(BuildContext context, SettingsController s) {
    return Wrap(
      spacing: 10,
      children: SettingsController.breakOptions.map((m) {
        final selected = s.breakReminderMinutes == m;
        return ChoiceChip(
          label: Text('$m mnt'),
          selected: selected,
          onSelected: (_) => s.setBreakReminderMinutes(m),
          showCheckmark: false,
          backgroundColor: MovaColors.surface,
          selectedColor: MovaColors.olive.withValues(alpha: 0.35),
          side: const BorderSide(color: MovaColors.divider),
          labelStyle: TextStyle(
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: MovaColors.charcoal,
          ),
        );
      }).toList(),
    );
  }

  Widget _baselineTile(
    BuildContext context,
    MonitorController monitor,
    String label,
    PostureBaseline? baseline,
    ScreenOrientation orientation,
  ) {
    final has = baseline != null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            orientation.isLandscape
                ? Icons.stay_current_landscape
                : Icons.stay_current_portrait,
            color: MovaColors.oliveDark,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 15)),
                Text(
                  has
                      ? 'Tersetel · ${baseline.tiltDeg.toStringAsFixed(0)}° (${baseline.description})'
                      : 'Belum dikalibrasi',
                  style: const TextStyle(
                      color: MovaColors.textMuted, fontSize: 12.5),
                ),
              ],
            ),
          ),
          if (has)
            TextButton(
              onPressed: () async {
                final ok = await MovaOverlays.confirmDestructive(
                  context,
                  title: 'Atur ulang baseline $label?',
                  message:
                      'Kamu perlu mengalibrasi ulang orientasi $label.',
                  confirmLabel: 'Atur ulang',
                );
                if (ok && context.mounted) {
                  await context
                      .read<MonitorController>()
                      .clearBaseline(orientation: orientation);
                }
              },
              child: const Text('Atur ulang'),
            ),
        ],
      ),
    );
  }

  Future<void> _requestNotif(BuildContext context) async {
    final proceed = await MovaOverlays.notificationExplainer(context);
    if (!proceed || !context.mounted) return;
    final store = context.read<LocalStore>();
    await store.setNotifPermissionAsked(true);
    try {
      await _channel.invokeMethod<bool>('requestNotificationPermission');
    } catch (_) {
      // Non-Android / belum didukung: diabaikan dengan aman.
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Jika diminta, izinkan notifikasi pada dialog sistem.')),
      );
    }
  }
}
