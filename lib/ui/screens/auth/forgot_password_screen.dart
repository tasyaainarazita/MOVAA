import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../state/auth_controller.dart';
import '../../theme/mova_colors.dart';
import '../../widgets/widgets.dart';

/// Lupa Kata Sandi — UI Naomi.
///
/// Jujur: belum ada backend email, jadi reset via email BELUM tersedia
/// (direncanakan, butuh Cloud Auth). Yang tersedia: reset LOKAL di perangkat
/// yang sama untuk akun terdaftar di sini.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _newPassword = TextEditingController();
  bool _emailChecked = false;
  bool _emailFound = false;
  String? _message;

  @override
  void dispose() {
    _email.dispose();
    _newPassword.dispose();
    super.dispose();
  }

  void _checkEmail() {
    final exists = context.read<AuthController>().emailExists(_email.text);
    setState(() {
      _emailChecked = true;
      _emailFound = exists;
      _message = exists
          ? null
          : 'Tidak ada akun dengan email ini di perangkat ini. Pemulihan '
              'lintas perangkat butuh pengaturan cloud (direncanakan).';
    });
  }

  Future<void> _reset() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await context.read<AuthController>().resetPasswordLocal(
          email: _email.text,
          newPassword: _newPassword.text,
        );
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kata sandi diperbarui. Silakan masuk.')),
      );
      Navigator.of(context).pop();
    } else {
      setState(() => _message = 'Tidak bisa mengatur ulang kata sandi.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lupa kata sandi')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
              MovaSizes.screenPadding, 4, MovaSizes.screenPadding, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const SizedBox(height: 4),
                Center(
                  child: Container(
                    width: 84,
                    height: 84,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: <Color>[
                          MovaColors.ringSoft,
                          MovaColors.lavender
                        ],
                      ),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(Icons.lock_reset_rounded,
                        size: 38, color: Colors.white),
                  ),
                ),
                const SizedBox(height: 18),
                const InfoBanner(
                  kind: BannerKind.planned,
                  title: 'Reset via email direncanakan',
                  message:
                      'Mengirim tautan reset lewat email butuh backend cloud '
                      '(belum dikonfigurasi). Untuk sekarang kamu bisa '
                      'mengatur ulang kata sandi secara lokal di perangkat ini.',
                ),
                const SizedBox(height: 18),
                MovaCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      MovaTextField(
                        label: 'Email akun',
                        controller: _email,
                        hint: 'kamu@email.com',
                        icon: Icons.mail_outline,
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) => (v == null || !v.contains('@'))
                            ? 'Masukkan email yang valid'
                            : null,
                      ),
                      if (_emailChecked && _emailFound) ...<Widget>[
                        const SizedBox(height: 14),
                        MovaTextField(
                          label: 'Kata sandi baru',
                          controller: _newPassword,
                          hint: 'Minimal 6 karakter',
                          icon: Icons.lock_reset_outlined,
                          obscure: true,
                          validator: (v) => (v == null || v.length < 6)
                              ? 'Min. 6 karakter'
                              : null,
                        ),
                      ],
                      if (_message != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(_message!,
                              style: const TextStyle(
                                  color: MovaColors.warning, fontSize: 12.5)),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                if (!_emailChecked || !_emailFound)
                  FilledButton(
                    onPressed: () {
                      if (_email.text.contains('@')) _checkEmail();
                    },
                    child: const Text('Lanjut'),
                  )
                else
                  FilledButton(
                    onPressed: _reset,
                    child: const Text('Atur ulang kata sandi'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
