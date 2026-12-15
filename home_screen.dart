import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/mova_core.dart';
import '../../../state/auth_controller.dart';
import '../../../state/journal_controller.dart';
import '../../../state/monitor_controller.dart';
import '../../../state/screen_time_controller.dart';
import '../../format.dart';
import '../../naomi_models.dart';
import '../../routes.dart';
import '../../theme/mova_colors.dart';
import '../../widgets/widgets.dart';

/// Beranda (Home) — UI Naomi, terhubung ke data NYATA dari engine. Live
/// Correction dibuka sebagai detail dari sini.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onOpenCorrection});

  final VoidCallback onOpenCorrection;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<MonitorController>().startSensors();
    });
  }

  Future<void> _toggle(MonitorController m) async {
    if (m.isMonitoring) {
      await m.stopMonitoring();
    } else {
      final ok = m.startMonitoring();
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Kalibrasi dulu sebelum memulai pemantauan.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = context.watch<MonitorController>();
    final user = context.watch<AuthController>().user;
    final journal = context.watch<JournalController>();
    final screenTime = context.watch<ScreenTimeController>();
    final calibrated = m.isCalibrated;
    final name =
        (user?.nickname.isNotEmpty ?? false) ? user!.nickname : 'Sahabat MOVA';

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async =>
              context.read<MonitorController>().startSensors(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
                MovaSizes.screenPadding, 8, MovaSizes.screenPadding, 24),
            children: <Widget>[
              _header(context),
              const SizedBox(height: 18),
              Text('Hai, $name!',
                  style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 4),
              Text('Kebiasaan kecil, perubahan besar.',
                  style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 22),
              // Waktu Layar (independen dari pemantauan postur): selalu tampil.
              _screenTimeCard(context, screenTime),
              const SizedBox(height: 22),
              if (!calibrated)
                _calibratePrompt(context)
              else
                ..._monitoringBody(context, m, journal),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Row(
      children: <Widget>[
        const MovaLogo(),
        const Spacer(),
        MovaIconButton(
          icon: Icons.tune_rounded,
          tooltip: 'Koreksi langsung',
          onPressed: widget.onOpenCorrection,
        ),
        const SizedBox(width: 8),
        MovaIconButton(
          icon: Icons.settings_outlined,
          tooltip: 'Pengaturan',
          onPressed: () => Navigator.of(context).pushNamed(Routes.settings),
        ),
      ],
    );
  }

  List<Widget> _monitoringBody(
      BuildContext context, MonitorController m, JournalController journal) {
    final g = m.guidance;
    final monitoring = m.isMonitoring;
    final phase = m.monitoringPhase;
    final inComfort = g?.isWithinComfort ?? true;
    final hasSession = monitoring && m.stats.activeDuration > Duration.zero;

    final status = switch (phase) {
      MonitoringPhase.off => HeroStatus.good,
      MonitoringPhase.autoPaused => HeroStatus.paused,
      MonitoringPhase.active =>
        inComfort ? HeroStatus.good : HeroStatus.needsAdjustment,
    };

    final score = hasSession
        ? m.stats.positionScore.round()
        : (journal.totalSessions > 0 ? journal.avgScore.round() : 0);

    final title = switch (phase) {
      MonitoringPhase.off => 'Siap memantau',
      MonitoringPhase.autoPaused => 'Dijeda otomatis',
      MonitoringPhase.active => inComfort ? 'Posisi Baik' : 'Perlu Penyesuaian',
    };

    final message = switch (phase) {
      MonitoringPhase.off => 'Tekan Mulai Pemantauan kapan pun kamu siap.',
      MonitoringPhase.autoPaused =>
        'Dilanjutkan saat HP kembali aktif & tidak terkunci.',
      MonitoringPhase.active =>
        g?.instruction ?? 'Pegang HP seperti biasa untuk panduan.',
    };

    final activityLabel = _activityShort(m.activity);

    return <Widget>[
      Center(child: HeroStatusCircle(status: status, progress: score / 100)),
      const SizedBox(height: 16),
      Text(title,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 6),
      Text(message,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium),
      const SizedBox(height: 14),
      Center(child: _phasePill(phase)),
      if (phase != MonitoringPhase.off) ...<Widget>[
        const SizedBox(height: 8),
        const Text(
          'Otomatis dijeda saat layar mati atau HP terkunci.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: MovaColors.textSecondary),
        ),
      ],
      const SizedBox(height: 18),
      if (monitoring) ...<Widget>[
        ActiveMonitoringBanner(
          statusLine:
              '${inComfort ? 'Posisi Baik' : 'Perlu Penyesuaian'} · $activityLabel · ${fmtDurasiRingkasId(m.sessionElapsed)}',
          onStop: () => _toggle(m),
        ),
        const SizedBox(height: 12),
      ],
      FilledButton(
        onPressed: () => _toggle(m),
        style: monitoring
            ? FilledButton.styleFrom(
                backgroundColor: MovaColors.surface,
                foregroundColor: MovaColors.cta,
                side: const BorderSide(color: MovaColors.cta),
                minimumSize: const Size.fromHeight(54),
              )
            : null,
        child: Text(monitoring ? 'Hentikan Pemantauan' : 'Mulai Pemantauan'),
      ),
      const SizedBox(height: 20),
      Row(
        children: <Widget>[
          Expanded(
            child: MetricGridCard(
              icon: Icons.schedule_rounded,
              label: 'Durasi sesi',
              value: monitoring ? fmtDurasiRingkasId(m.sessionElapsed) : '0s',
              caption: monitoring ? 'Berjalan' : 'Belum mulai',
            ),
          ),
          const SizedBox(width: MovaSizes.gap),
          Expanded(
            child: MetricGridCard(
              icon: Icons.insights_rounded,
              label: 'Skor posisi',
              value: hasSession ? '$score / 100' : '—',
              caption: hasSession ? _scoreCaption(score) : 'Belum ada sesi',
              accent: MovaColors.lavenderDeep,
            ),
          ),
        ],
      ),
      const SizedBox(height: MovaSizes.gap),
      MetricGridCard(
        icon: _activityIcon(m.activity),
        label: 'Aktivitas',
        value: monitoring ? activityLabel : '—',
        caption: monitoring ? 'Diperbarui langsung' : 'Mulai untuk mendeteksi',
        accent: MovaColors.good,
        wide: true,
      ),
      const SizedBox(height: MovaSizes.gap),
      MovaCard(
        color: MovaColors.surfaceAlt,
        onTap: widget.onOpenCorrection,
        child: Row(
          children: <Widget>[
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                  color: Colors.white, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: const Icon(Icons.tune_rounded,
                  size: 18, color: MovaColors.ringStrong),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Koreksi langsung',
                      style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: MovaColors.textPrimary)),
                  Text('Lihat orientasi HP terhadap posisi acuanmu',
                      style: TextStyle(
                          fontSize: 12.5, color: MovaColors.textSecondary)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: MovaColors.textSecondary),
          ],
        ),
      ),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: () => Navigator.of(context).pushNamed(Routes.calibration),
        icon: const Icon(Icons.center_focus_strong, size: 20),
        label: const Text('Kalibrasi ulang'),
      ),
    ];
  }

  Widget _screenTimeCard(BuildContext context, ScreenTimeController st) {
    return ScreenTimeCard(
      permissionChecked: st.permissionChecked,
      granted: st.permissionGranted,
      used: st.todayUsed,
      limit: st.dailyLimit,
      percent: st.limitPercent,
      onGrant: () => context.read<ScreenTimeController>().openPermissionSettings(),
      onManageLimit: () =>
          Navigator.of(context).pushNamed(Routes.screenTime),
    );
  }

  Widget _calibratePrompt(BuildContext context) {
    return MovaCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: <Widget>[
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
                color: MovaColors.surfaceAlt, shape: BoxShape.circle),
            child: const Icon(Icons.center_focus_strong,
                size: 34, color: MovaColors.ringStrong),
          ),
          const SizedBox(height: 16),
          Text('Atur posisi acuanmu dulu',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text(
            'Kalibrasi posisi memegang HP yang nyaman supaya MOVA tahu apa '
            'yang jadi pembanding saat memantau.',
            textAlign: TextAlign.center,
            style: TextStyle(color: MovaColors.textSecondary, height: 1.45),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: () =>
                Navigator.of(context).pushNamed(Routes.calibration),
            icon: const Icon(Icons.center_focus_strong, size: 20),
            label: const Text('Mulai kalibrasi'),
          ),
        ],
      ),
    );
  }

  String _scoreCaption(int score) {
    if (score >= 85) return 'Bagus sekali';
    if (score >= 70) return 'Cukup baik';
    return 'Perlu dijaga';
  }

  Widget _phasePill(MonitoringPhase phase) {
    final (String label, Color color, Color bg) = switch (phase) {
      MonitoringPhase.off =>
        ('Belum Memantau', MovaColors.textSecondary, MovaColors.surfaceAlt),
      MonitoringPhase.autoPaused =>
        ('Dijeda otomatis', MovaColors.lavenderDeep, MovaColors.surfaceAlt),
      MonitoringPhase.active =>
        ('Pemantauan Aktif', MovaColors.good, MovaColors.goodSurface),
    };
    return MovaStatusPill(label: label, color: color, background: bg);
  }

  static String _activityShort(ActivityContext a) => switch (a) {
        ActivityContext.still => 'Diam',
        ActivityContext.walking => 'Berjalan',
        ActivityContext.inVehicle => 'Diam',
        ActivityContext.unknown => 'Mendeteksi…',
      };

  static IconData _activityIcon(ActivityContext a) => switch (a) {
        ActivityContext.walking => Icons.directions_walk_rounded,
        _ => Icons.self_improvement_rounded,
      };
}
