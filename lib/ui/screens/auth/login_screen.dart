import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../state/auth_controller.dart';
import '../../../state/monitor_controller.dart';
import '../../routes.dart';
import '../../theme/mova_colors.dart';
import '../../widgets/widgets.dart';

/// Login — UI Naomi, autentikasi LOKAL nyata (lihat AuthService).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthController>();
    final result = await auth.logIn(email: _email.text, password: _password.text);
    if (!mounted) return;
    if (!result.ok) {
      setState(() => _error = result.error);
      return;
    }
    final calibrated = context.read<MonitorController>().isCalibrated;
    Navigator.of(context).pushNamedAndRemoveUntil(
      calibrated ? Routes.main : Routes.calibration,
      (_) => false,
      arguments: calibrated ? null : {'initial': true},
    );
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthController>().busy;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
              MovaSizes.screenPadding, 8, MovaSizes.screenPadding, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const Row(children: <Widget>[MovaLogo()]),
                const SizedBox(height: 28),
                const Center(child: _AuthHero(icon: Icons.spa_rounded)),
                const SizedBox(height: 20),
                Text('Selamat datang kembali',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 6),
                Text('Masuk untuk melanjutkan perjalanan MOVA-mu.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 24),
                MovaCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      MovaTextField(
                        label: 'Email',
                        controller: _email,
                        hint: 'kamu@email.com',
                        icon: Icons.mail_outline,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const <String>[AutofillHints.email],
                        validator: (v) => (v == null || !v.contains('@'))
                            ? 'Masukkan email yang valid'
                            : null,
                      ),
                      const SizedBox(height: 16),
                      MovaTextField(
                        label: 'Kata sandi',
                        controller: _password,
                        hint: 'Kata sandimu',
                        icon: Icons.lock_outline,
                        obscure: true,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _submit(),
                        validator: (v) => (v == null || v.isEmpty)
                            ? 'Masukkan kata sandimu'
                            : null,
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () =>
                              Navigator.of(context).pushNamed(Routes.forgot),
                          child: const Text('Lupa kata sandi?'),
                        ),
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
                      : const Text('Masuk'),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    const Text('Belum punya akun?',
                        style: TextStyle(color: MovaColors.textSecondary)),
                    TextButton(
                      onPressed: () =>
                          Navigator.of(context).pushNamed(Routes.signup),
                      style: TextButton.styleFrom(
                        foregroundColor: MovaColors.cta,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                      ),
                      child: const Text('Daftar'),
                    ),
                  ],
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
      width: 96,
      height: 96,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: <Color>[MovaColors.ringSoft, MovaColors.lavender],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 42, color: Colors.white),
    );
  }
}

/// Baris pesan error gaya Naomi (ikon + teks oranye).
class _AuthError extends StatelessWidget {
  const _AuthError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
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
