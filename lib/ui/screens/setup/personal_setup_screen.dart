import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../state/auth_controller.dart';
import '../../../state/settings_controller.dart';
import '../../routes.dart';
import '../../theme/mova_colors.dart';
import '../../widgets/mova_avatar.dart';
import '../../widgets/mova_text_field.dart';

/// Personal Setup — nickname, avatar, preferensi dasar. Tidak mengumpulkan data
/// pribadi yang tidak dibutuhkan.
class PersonalSetupScreen extends StatefulWidget {
  const PersonalSetupScreen({super.key});

  @override
  State<PersonalSetupScreen> createState() => _PersonalSetupScreenState();
}

class _PersonalSetupScreenState extends State<PersonalSetupScreen> {
  late final TextEditingController _nickname;
  int _avatar = 0;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthController>().user;
    _nickname = TextEditingController(text: user?.nickname ?? '');
    _avatar = user?.avatarId ?? 0;
  }

  @override
  void dispose() {
    _nickname.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    await context.read<AuthController>().updateProfile(
          nickname: _nickname.text.trim().isEmpty ? null : _nickname.text.trim(),
          avatarId: _avatar,
        );
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil(
      Routes.calibration,
      (_) => false,
      arguments: {'initial': true},
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    return Scaffold(
      appBar: AppBar(title: const Text('Penyiapan profil')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Pilih avatar',
                  style: TextStyle(
                      fontWeight: FontWeight.w700, color: MovaColors.charcoal)),
              const SizedBox(height: 14),
              Wrap(
                spacing: 14,
                runSpacing: 14,
                children: List.generate(5, (i) {
                  final selected = _avatar == i;
                  return GestureDetector(
                    onTap: () => setState(() => _avatar = i),
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected
                              ? MovaColors.charcoal
                              : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                      child: MovaAvatar(avatarId: i, size: 56),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 26),
              MovaTextField(
                label: 'Nickname',
                controller: _nickname,
                hint: 'Kami panggil kamu apa?',
                icon: Icons.badge_outlined,
              ),
              const SizedBox(height: 24),
              _PrefTile(
                title: 'Getar pengingat yang halus',
                subtitle: 'Getaran lembut saat posisimu bergeser cukup lama.',
                value: settings.hapticEnabled,
                onChanged: settings.setHaptic,
              ),
              _PrefTile(
                title: 'Pengingat istirahat',
                subtitle:
                    'Ingatkan istirahat setelah ${settings.breakReminderMinutes} '
                    'menit pemakaian.',
                value: true,
                onChanged: null,
                trailingNote: 'Bisa diubah nanti di Pengaturan',
              ),
              const SizedBox(height: 30),
              FilledButton(
                onPressed: _continue,
                child: const Text('Lanjut ke kalibrasi'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PrefTile extends StatelessWidget {
  const _PrefTile({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.trailingNote,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? trailingNote;

  @override
  Widget build(BuildContext context) {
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
                        color: MovaColors.textMuted, fontSize: 13)),
                if (trailingNote != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(trailingNote!,
                        style: const TextStyle(
                            color: MovaColors.textFaint, fontSize: 11.5)),
                  ),
              ],
            ),
          ),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}
