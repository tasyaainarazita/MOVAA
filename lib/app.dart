import 'package:flutter/material.dart';

import 'ui/routes.dart';
import 'ui/screens/auth/forgot_password_screen.dart';
import 'ui/screens/auth/login_screen.dart';
import 'ui/screens/auth/signup_screen.dart';
import 'ui/screens/calibration_screen.dart';
import 'ui/screens/main_shell.dart';
import 'ui/screens/onboarding_screen.dart';
import 'ui/screens/setup/personal_setup_screen.dart';
import 'ui/screens/splash_screen.dart';
import 'ui/screens/supporting/account_security_screen.dart';
import 'ui/screens/supporting/achievements_screen.dart';
import 'ui/screens/supporting/cloud_sync_screen.dart';
import 'ui/screens/supporting/edit_profile_screen.dart';
import 'ui/screens/supporting/leaderboard_detail_screen.dart';
import 'ui/screens/supporting/screen_time_settings_screen.dart';
import 'ui/screens/supporting/settings_screen.dart';
import 'ui/screens/tabs/community_screen.dart';
import 'ui/screens/tabs/correction_screen.dart';
import 'ui/theme/mova_theme.dart';

class MovaApp extends StatelessWidget {
  const MovaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MOVA',
      debugShowCheckedModeBanner: false,
      theme: MovaTheme.light,
      initialRoute: Routes.splash,
      routes: {
        Routes.splash: (_) => const SplashScreen(),
        Routes.onboarding: (_) => const OnboardingScreen(),
        Routes.login: (_) => const LoginScreen(),
        Routes.signup: (_) => const SignUpScreen(),
        Routes.forgot: (_) => const ForgotPasswordScreen(),
        Routes.setup: (_) => const PersonalSetupScreen(),
        Routes.calibration: (_) => const CalibrationScreen(),
        Routes.main: (_) => const MainShell(),
        Routes.correction: (_) => const CorrectionScreen(),
        Routes.community: (_) => const CommunityScreen(),
        Routes.leaderboardDetail: (_) => const LeaderboardDetailScreen(),
        Routes.achievements: (_) => const AchievementsScreen(),
        Routes.editProfile: (_) => const EditProfileScreen(),
        Routes.settings: (_) => const SettingsScreen(),
        Routes.screenTime: (_) => const ScreenTimeSettingsScreen(),
        Routes.cloudSync: (_) => const CloudSyncScreen(),
        Routes.accountSecurity: (_) => const AccountSecurityScreen(),
      },
    );
  }
}
