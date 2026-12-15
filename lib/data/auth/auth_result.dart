import 'user_profile.dart';

/// Hasil operasi autentikasi. Dipakai oleh backend LOKAL maupun CLOUD agar UI
/// tidak perlu tahu implementasi mana yang aktif.
class AuthResult {
  const AuthResult.success(this.profile)
      : ok = true,
        error = null;
  const AuthResult.failure(this.error)
      : ok = false,
        profile = null;

  final bool ok;
  final String? error;
  final UserProfile? profile;
}
