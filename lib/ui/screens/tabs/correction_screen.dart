import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../state/monitor_controller.dart';
import '../../../state/settings_controller.dart';
import '../../routes.dart';
import '../../theme/mova_colors.dart';
import '../../widgets/widgets.dart';

/// Koreksi Langsung — UI Naomi. Visualisasi orientasi PERANGKAT vs baseline.
/// Dibuka sebagai detail dari Beranda.
class CorrectionScreen extends StatefulWidget {
  const CorrectionScreen({super.key});

  @override
  State<CorrectionScreen> createState() => _CorrectionScreenState();
}

class _CorrectionScreenState extends State<CorrectionScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<MonitorController>().startSensors();
    });
  }

  @override
  Widget build(BuildContext context) {
    final monitor = context.watch<MonitorController>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Koreksi Langsung'),
        actions: <Widget>[
          Consumer<SettingsController>(
            builder: (_, s, _) => IconButton(
              tooltip: s.hapticEnabled ? 'Getar: aktif' : 'Getar: nonaktif',
              onPressed: () => s.setHaptic(!s.hapticEnabled),
              icon: Icon(s.hapticEnabled
                  ? Icons.vibration
                  : Icons.do_not_disturb_on_outlined),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: !monitor.isCalibrated
            ? EmptyState(
                icon: Icons.center_focus_strong,
                title: 'Kalibrasi dulu',
                message:
                    'MOVA butuh posisi acuan personalmu sebelum bisa memandu.',
                actionLabel: 'Mulai kalibrasi',
                onAction: () =>
                    Navigator.of(context).pushNamed(Routes.calibration),
              )
            : _body(context, monitor),
      ),
    );
  }

  Widget _body(BuildContext context, MonitorController m) {
    final g = m.guidance;
    final inComfort = g?.isWithinComfort ?? true;
    final color = g == null
        ? MovaColors.textSecondary
        : (inComfort ? MovaColors.good : MovaColors.warning);

    return ListView(
      padding: const EdgeInsets.fromLTRB(
          MovaSizes.screenPadding, 12, MovaSizes.screenPadding, 28),
      children: <Widget>[
        MovaCard(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 18),
          child: Column(
            children: <Widget>[
              Center(child: OrientationVisualizer(guidance: g, size: 230)),
              const SizedBox(height: 16),
              MovaStatusPill(
                label: g == null
                    ? 'Menunggu sensor…'
                    : (inComfort ? 'Posisi Baik' : 'Perlu Penyesuaian'),
                color: color,
                background: g == null
                    ? MovaColors.surfaceAlt
                    : (inComfort
                        ? MovaColors.goodSurface
                        : MovaColors.warningSurface),
              ),
              const SizedBox(height: 14),
              Text(
                g?.instruction ?? 'Pegang HP-mu untuk melihat panduan langsung.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                    color: MovaColors.textPrimary),
              ),
              if (g != null) ...<Widget>[
                const SizedBox(height: 16),
                _recoveryBar(g.recoveryProgress),
              ],
            ],
          ),
        ),
        const SizedBox(height: MovaSizes.gap),
        if (g != null)
          Row(
            children: <Widget>[
              Expanded(
                child: MetricGridCard(
                  icon: Icons.height_rounded,
                  label: 'Kemiringan',
                  value: '${g.actualTiltDeg.toStringAsFixed(0)}°',
                  caption: 'acuan ${g.targetTiltDeg.toStringAsFixed(0)}°',
                ),
              ),
              const SizedBox(width: MovaSizes.gap),
              Expanded(
                child: MetricGridCard(
                  icon: Icons.screen_rotation_alt_outlined,
                  label: 'Putaran',
                  value: '${g.actualRotationDeg.toStringAsFixed(0)}°',
                  caption: 'acuan ${g.targetRotationDeg.toStringAsFixed(0)}°',
                  accent: MovaColors.lavenderDeep,
                ),
              ),
            ],
          ),
        const SizedBox(height: MovaSizes.gap),
        FilledButton(
          onPressed: () async {
            if (m.isMonitoring) {
              await m.stopMonitoring();
            } else {
              m.startMonitoring();
            }
          },
          style: m.isMonitoring
              ? FilledButton.styleFrom(
                  backgroundColor: MovaColors.surface,
                  foregroundColor: MovaColors.cta,
                  side: const BorderSide(color: MovaColors.cta),
                  minimumSize: const Size.fromHeight(54),
                )
              : null,
          child: Text(
              m.isMonitoring ? 'Hentikan Pemantauan' : 'Mulai Pemantauan'),
        ),
        const SizedBox(height: MovaSizes.gap),
        const InfoBanner(
          kind: BannerKind.info,
          message:
              'Visual ini menunjukkan orientasi PERANGKAT terhadap posisi '
              'acuanmu — bukan sudut leher, kepala, atau tulang belakang.',
        ),
      ],
    );
  }

  Widget _recoveryBar(double progress) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            const Text('Pemulihan ke posisi acuan',
                style: TextStyle(fontSize: 13, color: MovaColors.textSecondary)),
            Text('${(progress * 100).toStringAsFixed(0)}%',
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 10,
            backgroundColor: MovaColors.ringSoft,
            valueColor: AlwaysStoppedAnimation<Color>(
                progress >= 1 ? MovaColors.good : MovaColors.ringStrong),
          ),
        ),
      ],
    );
  }
}
