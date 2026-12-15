import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../state/screen_time_controller.dart';
import '../../format.dart';
import '../../theme/mova_colors.dart';
import '../../widgets/widgets.dart';

/// Pengaturan batas waktu layar + pengingat.
///
/// Dibuka BAIK dari Beranda (kartu Waktu Layar) MAUPUN dari Pengaturan, sehingga
/// keduanya menunjuk ke satu tempat yang sama (bukan dua pengaturan berbeda).
class ScreenTimeSettingsScreen extends StatefulWidget {
  const ScreenTimeSettingsScreen({super.key});

  @override
  State<ScreenTimeSettingsScreen> createState() =>
      _ScreenTimeSettingsScreenState();
}

class _ScreenTimeSettingsScreenState extends State<ScreenTimeSettingsScreen> {
  late final TextEditingController _hoursCtrl;
  late final TextEditingController _minutesCtrl;
  String? _error;

  @override
  void initState() {
    super.initState();
    final limit = context.read<ScreenTimeController>().dailyLimit;
    final h = limit == null ? '' : (limit.inMinutes ~/ 60).toString();
    final m = limit == null ? '' : (limit.inMinutes % 60).toString();
    _hoursCtrl = TextEditingController(text: h);
    _minutesCtrl = TextEditingController(text: m);
  }

  @override
  void dispose() {
    _hoursCtrl.dispose();
    _minutesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final hours = int.tryParse(_hoursCtrl.text.trim());
    final minutes = int.tryParse(_minutesCtrl.text.trim());
    if (hours == null && minutes == null) {
      setState(() => _error = 'Isi jam dan/atau menit terlebih dahulu.');
      return;
    }
    final controller = context.read<ScreenTimeController>();
    final err = await controller.setLimit(hours ?? 0, minutes ?? 0);
    if (!mounted) return;
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    setState(() => _error = null);
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(
              'Batas waktu layar disimpan: ${fmtJamMenitId(controller.dailyLimit!)}.')),
    );
  }

  Future<void> _clear() async {
    final controller = context.read<ScreenTimeController>();
    await controller.clearLimit();
    if (!mounted) return;
    _hoursCtrl.clear();
    _minutesCtrl.clear();
    setState(() => _error = null);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Batas waktu layar dihapus.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final st = context.watch<ScreenTimeController>();

    return Scaffold(
      appBar: AppBar(title: const Text('Batas Waktu Layar')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: <Widget>[
            if (st.permissionChecked && !st.permissionGranted) ...<Widget>[
              const InfoBanner(
                kind: BannerKind.warn,
                title: 'Izin akses penggunaan belum aktif',
                message:
                    'Batas tetap bisa diatur, tetapi total waktu layar baru '
                    'tampil setelah kamu memberi izin Akses Penggunaan.',
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => st.openPermissionSettings(),
                  icon: const Icon(Icons.lock_open_rounded, size: 18),
                  label: const Text('Buka pengaturan izin'),
                ),
              ),
              const SizedBox(height: 16),
            ],
            const SectionHeader('Batas harian'),
            const Text(
              'Tentukan sendiri batas waktu layar harianmu. Isi jam (0-23) dan '
              'menit (0-59) secara terpisah — contoh: 3 jam 45 menit.',
              style: TextStyle(
                  color: MovaColors.textSecondary, fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: _numberField(
                    controller: _hoursCtrl,
                    label: 'Jam',
                    hint: '0',
                    maxLen: 2,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _numberField(
                    controller: _minutesCtrl,
                    label: 'Menit',
                    hint: '0',
                    maxLen: 2,
                  ),
                ),
              ],
            ),
            if (_error != null) ...<Widget>[
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Icon(Icons.error_outline_rounded,
                      size: 18, color: MovaColors.warning),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(_error!,
                        style: const TextStyle(
                            color: MovaColors.warning,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _save,
              child: const Text('Simpan batas'),
            ),
            if (st.hasLimit) ...<Widget>[
              const SizedBox(height: 4),
              TextButton.icon(
                onPressed: _clear,
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: const Text('Hapus batas'),
              ),
              const SizedBox(height: 4),
              Text(
                'Batas saat ini: ${fmtJamMenitId(st.dailyLimit!)}.',
                style: const TextStyle(
                    color: MovaColors.textSecondary, fontSize: 12.5),
              ),
            ],
            const SizedBox(height: 20),
            const SectionHeader('Pengingat waktu layar'),
            _reminderTile(st),
            const SizedBox(height: 14),
            const InfoBanner(
              kind: BannerKind.info,
              message:
                  'Pengingat muncul saat kamu mencapai 80% dan 100% dari batas '
                  '(masing-masing sekali per hari). Pencatatan waktu layar tetap '
                  'berjalan meskipun pengingat dimatikan. Pengingat dievaluasi '
                  'ketika MOVA dibuka atau kembali aktif — pengiriman di latar '
                  'belakang mengikuti batasan Android.',
            ),
          ],
        ),
      ),
    );
  }

  Widget _numberField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required int maxLen,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label,
            style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: MovaColors.textPrimary)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          maxLength: maxLen,
          inputFormatters: <TextInputFormatter>[
            FilteringTextInputFormatter.digitsOnly,
          ],
          decoration: InputDecoration(
            hintText: hint,
            counterText: '',
            filled: true,
            fillColor: MovaColors.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: MovaColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: MovaColors.border),
            ),
          ),
        ),
      ],
    );
  }

  Widget _reminderTile(ScreenTimeController st) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: <Widget>[
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Pengingat waktu layar',
                    style:
                        TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                SizedBox(height: 2),
                Text(
                  'Kirim notifikasi saat mendekati (80%) dan mencapai (100%) '
                  'batas harian.',
                  style: TextStyle(
                      color: MovaColors.textSecondary,
                      fontSize: 12.5,
                      height: 1.35),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch(
            value: st.reminderEnabled,
            onChanged: (v) => st.setReminderEnabled(v),
          ),
        ],
      ),
    );
  }
}
