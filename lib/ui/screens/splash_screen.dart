import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/local/local_store.dart';
import '../../state/auth_controller.dart';
import '../../state/monitor_controller.dart';
import '../routes.dart';
import '../theme/mova_colors.dart';
import '../widgets/mova_logo.dart';

/// Splash + penentuan rute awal (cek onboarding, sesi login, baseline).
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _decide());
  }

  Future<void> _decide() async {
    await Future<void>.delayed(const Duration(milliseconds: 1300));
    if (!mounted) return;

    final store = context.read<LocalStore>();
    final auth = context.read<AuthController>();
    final monitor = context.read<MonitorController>();

    String target;
    if (!store.onboardingSeen) {
      target = Routes.onboarding;
    } else if (!auth.isLoggedIn) {
      target = Routes.login;
    } else if (!monitor.isCalibrated) {
      target = Routes.calibration;
    } else {
      target = Routes.main;
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(
      target,
      arguments: target == Routes.calibration ? {'initial': true} : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MovaColors.cream,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const MovaLogo(fontSize: 34),
            const SizedBox(height: 16),
            Text('Kebiasaan perangkat yang lebih sadar',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: MovaColors.textMuted)),
            const SizedBox(height: 40),
            const SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: MovaColors.olive,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
