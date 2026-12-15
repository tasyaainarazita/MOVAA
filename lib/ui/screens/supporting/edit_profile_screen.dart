import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../state/auth_controller.dart';
import '../../theme/mova_colors.dart';
import '../../widgets/mova_avatar.dart';
import '../../widgets/mova_text_field.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _nickname;
  late int _avatar;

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

  Future<void> _save() async {
    await context.read<AuthController>().updateProfile(
          nickname: _nickname.text.trim(),
          avatarId: _avatar,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Profil diperbarui.')));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit profil')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
          children: [
            const Text('Avatar',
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
                        color:
                            selected ? MovaColors.charcoal : Colors.transparent,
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
              hint: 'Nama tampilanmu',
              icon: Icons.badge_outlined,
            ),
            const SizedBox(height: 30),
            FilledButton(onPressed: _save, child: const Text('Simpan perubahan')),
          ],
        ),
      ),
    );
  }
}
