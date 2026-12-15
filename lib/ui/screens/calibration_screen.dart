import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/mova_core.dart';
import '../../state/monitor_controller.dart';
import '../routes.dart';
import '../theme/mova_colors.dart';
import '../widgets/widgets.dart';

/// Kalibrasi personal — UI Naomi (ring kalibrasi), alur sensor NYATA.
class CalibrationScreen extends StatefulWidget {
  const CalibrationScreen({super.key});

  @override
  State<CalibrationScreen> createState() => _CalibrationScreenState();
}

class _CalibrationScreenState extends State<CalibrationScreen> {
  bool _started = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<MonitorController>().startSensors();
    });
  }

  bool get _isInitial {
    final args = ModalRoute.of(context)?.settings.arguments;
    return args is Map && args['initial'] == true;
  }

  void _startCalibration() {
    setState(() => _started = true);
    context.read<MonitorController>().calibrationStream();
  }

  void _onSuccess() {
    if (_isInitial) {
      Navigator.of(context).pushNamedAndRemoveUntil(Routes.main, (_) => false);
    } else {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final monitor = context.watch<MonitorController>();
    final state = monitor.calibState;
    final phase = state?.phase ?? CalibrationPhase.idle;
    final sample = monitor.sample;

    final double progress = phase == CalibrationPhase.collecting
        ? (state?.progress ?? 0)
        : (phase == CalibrationPhase.success ? 1.0 : 0.0);
    final String caption = switch (phase) {
      CalibrationPhase.success => 'Selesai!',
      CalibrationPhase.collecting => 'Tahan terus…',
      CalibrationPhase.waitingForStillness => 'Tahan diam…',
      CalibrationPhase.failed => 'Ulangi',
      CalibrationPhase.idle => 'Siap',
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kalibrasi personal'),
        automaticallyImplyLeading: !_isInitial,
      ),
      body: SafeArea(
        child: Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: MovaSizes.screenPadding),
          child: Column(
            children: <Widget>[
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const SizedBox(height: 8),
                      Text('Temukan Posisi Nyamanmu',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineMedium),
                      const SizedBox(height: 10),
                      Text(
                        'Pegang HP-mu dengan posisi yang paling nyaman selama '
                        'beberapa detik supaya MOVA mengenali posisi biasamu.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 26),
                      Center(
                        child: CalibrationRing(
                            progress: progress, caption: caption),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        state?.message ??
                            'Temukan posisi nyaman, lalu ketuk Mulai saat siap.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 14,
                            color: MovaColors.textPrimary,
                            height: 1.4),
                      ),
                      if (sample != null) ...<Widget>[
                        const SizedBox(height: 8),
                        Text(
                          'Sekarang: ${sample.screenTiltDeg.toStringAsFixed(0)}°  ·  '
                          '${sample.stableOrientation.label}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: MovaColors.textSecondary, fontSize: 12.5),
                        ),
                      ],
                      const SizedBox(height: 18),
                      MovaCard(
                        color: MovaColors.surfaceAlt,
                        child: Row(
                          children: <Widget>[
                            Container(
                              width: 36,
                              height: 36,
                              decoration: const BoxDecoration(
                                  color: Colors.white, shape: BoxShape.circle),
                              alignment: Alignment.center,
                              child: const Icon(
                                  Icons.lightbulb_outline_rounded,
                                  size: 19,
                                  color: MovaColors.warning),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Text(
                                'Jadilah dirimu sendiri! Tidak ada posisi '
                                'benar atau salah.',
                                style: TextStyle(
                                    fontSize: 13,
                                    color: MovaColors.textPrimary),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
              _actions(context, phase),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _actions(BuildContext context, CalibrationPhase phase) {
    if (phase == CalibrationPhase.success) {
      return Column(
        children: <Widget>[
          FilledButton(
            onPressed: _onSuccess,
            child: Text(_isInitial ? 'Lanjut ke Beranda' : 'Selesai'),
          ),
          TextButton(
              onPressed: _startCalibration,
              child: const Text('Kalibrasi ulang')),
        ],
      );
    }
    if (phase == CalibrationPhase.failed) {
      return Column(
        children: <Widget>[
          FilledButton(
              onPressed: _startCalibration, child: const Text('Coba lagi')),
          if (!_isInitial)
            TextButton(
                onPressed: () => Navigator.of(context).maybePop(),
                child: const Text('Batal')),
        ],
      );
    }
    final busy = phase == CalibrationPhase.waitingForStillness ||
        phase == CalibrationPhase.collecting;
    return FilledButton(
      onPressed: (_started && busy) ? null : _startCalibration,
      child: Text(busy ? 'Tahan diam…' : 'Mulai kalibrasi'),
    );
  }
}
