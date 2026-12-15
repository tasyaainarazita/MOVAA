import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../data/achievements/achievement.dart';
import '../../../state/auth_controller.dart';
import '../../../state/journal_controller.dart';
import '../../../state/sync_controller.dart';
import '../../overlays/overlays.dart';
import '../../routes.dart';
import '../../theme/mova_colors.dart';
import '../../widgets/widgets.dart';

/// Profil — UI Naomi, data NYATA (akun lokal, Journal, status cloud).
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final journal = context.watch<JournalController>();
    final cloudConfigured = context.watch<SyncController>().isConfigured;
    final user = auth.user;
    final achievements = AchievementEngine.evaluate(journal.sessions);
    final unlocked = achievements.where((a) => a.unlocked).length;

    final nickname =
        (user?.nickname.isNotEmpty ?? false) ? user!.nickname : 'Pengguna MOVA';
    final initials = user?.initials ?? 'M';

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              MovaSizes.screenPadding, 8, MovaSizes.screenPadding, 28),
          children: <Widget>[
            const Row(children: <Widget>[MovaLogo()]),
            const SizedBox(height: 18),
            Text('Profil', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text('Datamu tetap di perangkat ini.',
                style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 18),

            // Identitas
            MovaCard(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 56,
                    height: 56,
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
                    child: Text(
                      initials,
                      style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(nickname,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: MovaColors.textPrimary)),
                        if (user?.email.isNotEmpty ?? false) ...<Widget>[
                          const SizedBox(height: 2),
                          Text(user!.email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 12.5,
                                  color: MovaColors.textSecondary)),
                        ],
                        const SizedBox(height: 8),
                        MovaStatusPill(
                          label: cloudConfigured
                              ? 'Tersambung cloud'
                              : 'Akun lokal',
                          color: cloudConfigured
                              ? MovaColors.good
                              : MovaColors.textSecondary,
                          background: cloudConfigured
                              ? MovaColors.goodSurface
                              : MovaColors.surfaceAlt,
                        ),
                      ],
                    ),
                  ),
                  MovaIconButton(
                    icon: Icons.edit_outlined,
                    tooltip: 'Edit profil',
                    onPressed: () =>
                        Navigator.of(context).pushNamed(Routes.editProfile),
                  ),
                ],
              ),
            ),
            const SizedBox(height: MovaSizes.gap),

            // Statistik
            Row(
              children: <Widget>[
                Expanded(
                  child: MetricGridCard(
                    icon: Icons.event_available_rounded,
                    label: 'Sesi',
                    value: '${journal.totalSessions}',
                  ),
                ),
                const SizedBox(width: MovaSizes.gap),
                Expanded(
                  child: MetricGridCard(
                    icon: Icons.insights_rounded,
                    label: 'Rata-rata',
                    value: '${journal.avgScore.round()}',
                    caption: 'dari 100',
                    accent: MovaColors.good,
                  ),
                ),
                const SizedBox(width: MovaSizes.gap),
                Expanded(
                  child: MetricGridCard(
                    icon: Icons.emoji_events_rounded,
                    label: 'Lencana',
                    value: '$unlocked',
                    caption: 'dari ${achievements.length}',
                    accent: MovaColors.warning,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),

            // Menu
            _menuTile(context, Icons.emoji_events_outlined, 'Pencapaian',
                Routes.achievements),
            _menuTile(context, Icons.groups_outlined, 'Komunitas & Peringkat',
                Routes.community),
            _menuTile(context, Icons.settings_outlined, 'Pengaturan',
                Routes.settings),
            _menuTile(context, Icons.cloud_sync_outlined, 'Cloud & Pencadangan',
                Routes.cloudSync),
            _menuTile(context, Icons.shield_outlined, 'Akun & Keamanan',
                Routes.accountSecurity),
            const SizedBox(height: 18),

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
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: const Text('Keluar akun'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuTile(
      BuildContext context, IconData icon, String label, String route) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: MovaCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        onTap: () => Navigator.of(context).pushNamed(route),
        child: Row(
          children: <Widget>[
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: MovaColors.ringStrong.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 20, color: MovaColors.ringStrong),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(label,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                      color: MovaColors.textPrimary)),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: MovaColors.textSecondary),
          ],
        ),
      ),
    );
  }
}
