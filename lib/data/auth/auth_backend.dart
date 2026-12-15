import 'auth_result.dart';
import 'user_profile.dart';

/// Kontrak autentikasi yang dipakai `AuthController`. Ada dua implementasi:
///   * `AuthService`         — LOKAL (default, teruji, on-device).
///   * `FirebaseAuthService` — CLOUD (aktif hanya bila Firebase dikonfigurasi).
///
/// UI & controller cukup bergantung pada kontrak ini; pergantian lokal↔cloud
/// hanya terjadi di `main()` berdasarkan apakah Firebase berhasil diinisialisasi.
abstract class AuthBackend {
  /// True bila backend ini benar-benar cloud (Firebase), bukan on-device.
  bool get isCloud;

  UserProfile? get currentUser;
  bool get isLoggedIn;

  /// Callback yang dipanggil saat state auth berubah secara ASINKRON
  /// (mis. stream `authStateChanges` pada backend cloud). No-op untuk lokal.
  set onAuthChanged(void Function()? cb);

  void restoreSession();

  Future<AuthResult> signUp({
    required String email,
    required String password,
    required String nickname,
  });

  Future<AuthResult> logIn({
    required String email,
    required String password,
  });

  Future<void> logOut();

  bool emailExists(String email);

  Future<bool> resetPasswordLocal({
    required String email,
    required String newPassword,
  });

  Future<AuthResult> updateProfile({String? nickname, int? avatarId});

  Future<void> changePassword(String newPassword);

  Future<void> deleteAccount();
}
