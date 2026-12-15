import 'dart:async';

import 'package:flutter/material.dart';

import '../core/mova_core.dart';

/// Halaman demo engine MOVA.
///
/// Ini BUKAN UI produk akhir (lihat `lib/ui/screens/*`), melainkan halaman
/// teknis untuk memperlihatkan bahwa integrasi sensor + posture logic + guidance
/// + haptic + background bridge benar-benar berjalan. Dipakai juga oleh widget
/// test `test/feature_extension_test.dart`.
class PostureDemoPage extends StatefulWidget {
  const PostureDemoPage({super.key});

  @override
  State<PostureDemoPage> createState() => _PostureDemoPageState();
}

class _PostureDemoPageState extends State<PostureDemoPage> {
  final PostureMonitor _monitor = PostureMonitor();
  final HapticFeedbackService _haptic = HapticFeedbackService();

  StreamSubscription<SensorSample>? _sampleSub;
  StreamSubscription<PostureEvaluation>? _evalSub;
  StreamSubscription<CalibrationState>? _calibSub;

  SensorSample? _lastSample;
  PostureEvaluation? _lastEval;
  CalibrationState? _calibState;
  bool _sensorsOn = false;
  bool _breakDialogOpen = false;

  @override
  void initState() {
    super.initState();
    _startSensors();
  }

  void _startSensors() {
    try {
      _monitor.startSensors();
      _sensorsOn = true;
      _sampleSub = _monitor.samples.listen((s) {
        if (mounted) setState(() => _lastSample = s);
      });
      _evalSub = _monitor.evaluations.listen(_onEvaluation);
    } catch (_) {
      _sensorsOn = false;
    }
  }

  void _onEvaluation(PostureEvaluation e) {
    if (!mounted) return;
    if (e.correctionTriggered) {
      _haptic.triggerCorrectionHaptic();
    }
    if (e.breakReminderDue && !_breakDialogOpen) {
      _showBreakReminder();
    }
    setState(() => _lastEval = e);
  }

  Future<void> _calibrate() async {
    _calibSub?.cancel();
    final stream = _monitor.calibrationStream();
    _calibSub = stream.listen((state) {
      if (mounted) setState(() => _calibState = state);
    });
    final done = await stream.firstWhere((s) => s.isFinished);
    if (done.phase == CalibrationPhase.success && mounted) {
      setState(() {});
    }
  }

  void _toggleMonitoring() {
    setState(() {
      if (_monitor.isMonitoring) {
        _monitor.stopMonitoring();
      } else if (_monitor.isCalibrated) {
        _monitor.startMonitoring();
      }
    });
  }

  Future<void> _showBreakReminder() async {
    _breakDialogOpen = true;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Waktunya Istirahat'),
        content: const Text(
          'Kamu sudah cukup lama menatap layar. Istirahatkan mata '
          'dan leher sejenak (aturan 20-20-20).',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Nanti'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Oke'),
          ),
        ],
      ),
    );
    _breakDialogOpen = false;
  }

  @override
  void dispose() {
    _sampleSub?.cancel();
    _evalSub?.cancel();
    _calibSub?.cancel();
    unawaited(_monitor.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sample = _lastSample;
    final eval = _lastEval;
    final calibrated = _monitor.isCalibrated;

    return Scaffold(
      appBar: AppBar(title: const Text('MOVA — Engine Demo')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ---- Status kalibrasi -------------------------------------------
          _SectionCard(
            title: 'Status',
            child: Row(
              children: [
                Icon(
                  calibrated ? Icons.check_circle : Icons.info_outline,
                  color: calibrated ? Colors.green : Colors.orange,
                ),
                const SizedBox(width: 8),
                Text(calibrated ? 'Sudah dikalibrasi' : 'Belum dikalibrasi'),
                const Spacer(),
                Text(_monitor.isMonitoring ? 'Monitoring ON' : 'Monitoring OFF'),
              ],
            ),
          ),

          // ---- Pembacaan sensor -------------------------------------------
          _SectionCard(
            title: 'Pembacaan Sensor',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _kv('Sensor aktif', _sensorsOn ? 'Ya' : 'Tidak'),
                _kv('Tilt layar',
                    sample == null ? '—' : '${sample.screenTiltDeg.toStringAsFixed(1)}°'),
                _kv('Rotasi layar',
                    sample == null ? '—' : '${sample.rotationDeg.toStringAsFixed(1)}°'),
                _kv('Orientasi', sample?.stableOrientation.label ?? '—'),
                _kv('Kecepatan sudut',
                    sample == null ? '—' : '${sample.angularSpeed.toStringAsFixed(2)} rad/s'),
              ],
            ),
          ),

          // ---- Kalibrasi personal -----------------------------------------
          _SectionCard(
            title: 'Kalibrasi Personal',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_calibState != null) ...[
                  Text(_calibState!.message),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(value: _calibState!.progress),
                  const SizedBox(height: 8),
                ],
                FilledButton.icon(
                  onPressed: _calibrate,
                  icon: const Icon(Icons.center_focus_strong),
                  label: const Text('Mulai Kalibrasi'),
                ),
              ],
            ),
          ),

          // ---- Evaluasi posisi --------------------------------------------
          _SectionCard(
            title: 'Evaluasi Posisi',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _kv('Status', eval?.status.label ?? '—'),
                _kv('Pesan', eval?.message ?? '—'),
                _kv('Position score',
                    '${_monitor.stats.positionScore.toStringAsFixed(0)} / 100'),
                _kv('Jumlah koreksi', '${_monitor.stats.correctionCount}'),
              ],
            ),
          ),

          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: calibrated ? _toggleMonitoring : null,
            icon: Icon(_monitor.isMonitoring ? Icons.stop : Icons.play_arrow),
            label: Text(_monitor.isMonitoring ? 'Stop Monitoring' : 'Start Monitoring'),
          ),
        ],
      ),
    );
  }

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(k, style: const TextStyle(color: Colors.black54)),
            Text(v, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
      );
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }
}
