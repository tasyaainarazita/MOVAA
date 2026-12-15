import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../state/auth_controller.dart';
import '../../routes.dart';
import '../../theme/mova_colors.dart';
import '../../widgets/widgets.dart';

/// Daftar — UI Naomi, pendaftaran akun LOKAL nyata.
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nickname = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _agree = false;
  String? _error;

  @override
  void dispose() {
    _nickname.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    if (!_agree) {
      setState(() => _error = 'Setujui syarat & privasi dulu untuk lanjut.');
      return;
    }
    final result = await context.read<AuthController>().signUp(
          email: _email.text,
          password: _password.text,
          nickname: _nickname.text,
        );
    if (!mounted) return;
    if (!result.ok) {
      setState(() => _error = result.error);
      return;
    }
    Navigator.of(context).pushNamedAndRemoveUntil(Routes.setup, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthController>().busy;
    return Scaffold(
      appBar: AppBar(title: const Text('Buat akun')),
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
                const Center(child: _AuthHero(icon: Icons.person_add_alt_1_rounded)),
                const SizedBox(height: 18),
                Text('Mulai kebiasaan HP yang lebih sehat.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 20),
                MovaCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      MovaTextField(
                        label: 'Nickname (opsional)',
                        controller: _nickname,
                        hint: 'Mau kami sapa apa?',
                        icon: Icons.person_outline,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: 14),
                      MovaTextField(
                        label: 'Email',
                        controller: _email,
                        hint: 'kamu@email.com',
                        icon: Icons.mail_outline,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        validator: (v) => (v == null || !v.contains('@'))
                            ? 'Masukkan email yang valid'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      MovaTextField(
                        label: 'Kata sandi',
                        controller: _password,
                        hint: 'Minimal 6 karakter',
                        icon: Icons.lock_outline,
                        obscure: true,
                        textInputAction: TextInputAction.next,
                        validator: (v) => (v == null || v.length < 6)
                            ? 'Min. 6 karakter'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      MovaTextField(
                        label: 'Ulangi kata sandi',
                        controller: _confirm,
                        hint: 'Ketik ulang kata sandimu',
                        icon: Icons.lock_outline,
                        obscure: true,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _submit(),
                        validator: (v) =>
                            v != _password.text ? 'Kata sandi tidak cocok' : null,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: <Widget>[
                          Checkbox(
                            value: _agree,
                            activeColor: MovaColors.cta,
                            onChanged: (v) =>
                                setState(() => _agree = v ?? false),
                          ),
                          const Expanded(
                            child: Text(
                              'Saya setuju dengan Syarat Penggunaan dan '
                              'Kebijakan Privasi.',
                              style: TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                      if (_error != null) _AuthError(message: _error!),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: busy ? null : _submit,
                  child: busy
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.2, color: Colors.white))
                      : const Text('Buat akun'),
                ),
                const SizedBox(height: 8),
                Center(
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Sudah punya akun? Masuk'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Lingkaran hero gradien untuk layar auth (motif Naomi).
class _AuthHero extends StatelessWidget {
  const _AuthHero({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 88,
      height: 88,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: <Color>[MovaColors.ringSoft, MovaColors.lavender],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 40, color: Colors.white),
    );
  }
}

class _AuthError extends StatelessWidget {
  const _AuthError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: <Widget>[
          const Icon(Icons.error_outline_rounded,
              size: 16, color: MovaColors.warning),
          const SizedBox(width: 6),
          Expanded(
            child: Text(message,
                style: const TextStyle(
                    fontSize: 12.5,
                    color: MovaColors.warning,
                    fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
