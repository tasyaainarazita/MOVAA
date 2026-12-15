import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../state/auth_controller.dart';
import '../../../state/journal_controller.dart';
import '../../overlays/overlays.dart';
import '../../routes.dart';
import '../../theme/mova_colors.dart';
import '../../widgets/info_banner.dart';
import '../../widgets/mova_text_field.dart';

class AccountSecurityScreen extends StatefulWidget {
  const AccountSecurityScreen({super.key});

  @override
  State<AccountSecurityScreen> createState() => _AccountSecurityScreenState();
}

class _AccountSecurityScreenState extends State<AccountSecurityScreen> {
  final _newPassword = TextEditingController();

  @override
  void dispose() {
    _newPassword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final user = auth.user;

    return Scaffold(
      appBar: AppBar(title: const Text('Akun & Keamanan')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: MovaColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: MovaColors.divider),
              ),
              child: Row(
                children: [
                  const Icon(Icons.account_circle_outlined,
                      size: 34, color: MovaColors.oliveDark),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user?.nickname ?? 'Pengguna MOVA',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 15)),
                        Text(user?.email ?? '',
                            style: const TextStyle(
                                color: MovaColors.textMuted, fontSize: 13)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const InfoBanner(
              kind: BannerKind.info,
              message:
                  'Akun ini disimpan lokal di perangkat ini (kata sandi '
                  'di-salt & di-hash, bukan teks biasa). Akun lintas perangkat '
                  'butuh autentikasi cloud (direncanakan).',
            ),
            const SizedBox(height: 20),
            Text('Ganti kata sandi',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            MovaTextField(
              label: 'Kata sandi baru',
              controller: _newPassword,
              hint: 'Minimal 6 karakter',
              icon: Icons.lock_reset_outlined,
              obscure: true,
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () async {
                if (_newPassword.text.length < 6) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Min. 6 karakter.')),
                  );
                  return;
                }
                await context
                    .read<AuthController>()
                    .changePassword(_newPassword.text);
                if (!context.mounted) return;
                _newPassword.clear();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Kata sandi diubah.')),
                );
              },
              child: const Text('Perbarui kata sandi'),
            ),
            const SizedBox(height: 28),
            const Divider(),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                final ok = await MovaOverlays.confirmDestructive(
                  context,
                  title: 'Keluar akun?',
                  message: 'Kamu bisa masuk lagi kapan saja di perangkat ini.',
                  confirmLabel: 'Keluar',
                );
                if (!ok || !context.mounted) return;
                await context.read<AuthController>().logOut();
                if (!context.mounted) return;
                Navigator.of(context)
                    .pushNamedAndRemoveUntil(Routes.login, (_) => false);
              },
              icon: const Icon(Icons.logout, size: 20),
              label: const Text('Keluar akun'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: MovaColors.alert,
                side: const BorderSide(color: MovaColors.alert, width: 1.4),
              ),
              onPressed: () async {
                final ok = await MovaOverlays.confirmDestructive(
                  context,
                  title: 'Hapus akun & data?',
                  message:
                      'Ini menghapus permanen akun, profil, dan riwayatmu dari '
                      'perangkat ini. Tindakan ini tidak bisa dibatalkan.',
                  confirmLabel: 'Hapus semua',
                  danger: true,
                );
                if (!ok || !context.mounted) return;
                await context.read<JournalController>().clearAll();
                if (!context.mounted) return;
                await context.read<AuthController>().deleteAccount();
                if (!context.mounted) return;
                Navigator.of(context)
                    .pushNamedAndRemoveUntil(Routes.login, (_) => false);
              },
              icon: const Icon(Icons.delete_forever_outlined, size: 20),
              label: const Text('Hapus akun & data'),
            ),
          ],
        ),
      ),
    );
  }
}
