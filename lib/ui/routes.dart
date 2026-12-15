/// Nama rute terpusat MOVA.
class Routes {
  const Routes._();

  static const splash = '/';
  static const onboarding = '/onboarding';
  static const login = '/login';
  static const signup = '/signup';
  static const forgot = '/forgot-password';
  static const setup = '/personal-setup';
  static const calibration = '/calibration';
  static const main = '/main';

  // Halaman pendukung (bukan tab navigasi).
  static const correction = '/correction'; // Koreksi langsung (detail Beranda)
  static const community = '/community'; // Komunitas & Peringkat (dari Profil)
  static const leaderboardDetail = '/leaderboard-detail';
  static const achievements = '/achievements';
  static const editProfile = '/edit-profile';
  static const settings = '/settings';
  static const screenTime = '/screen-time'; // Batas & pengingat waktu layar
  static const cloudSync = '/cloud-sync';
  static const accountSecurity = '/account-security';
}
