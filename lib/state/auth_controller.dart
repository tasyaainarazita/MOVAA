import 'package:flutter/foundation.dart';

import '../data/auth/auth_backend.dart';
import '../data/auth/auth_result.dart';
import '../data/auth/user_profile.dart';

/// State autentikasi untuk UI. Bekerja dengan backend LOKAL maupun CLOUD lewat
/// kontrak [AuthBackend] — dipilih di `main()`.
class AuthController extends ChangeNotifier {
  AuthController(this._auth) {
    // Backend cloud memicu callback ini saat authStateChanges; lokal = no-op.
    _auth.onAuthChanged = notifyListeners;
    _auth.restoreSession();
  }

  final AuthBackend _auth;

  bool _busy = false;
  bool get busy => _busy;

  UserProfile? get user => _auth.currentUser;
  bool get isLoggedIn => _auth.isLoggedIn;

  Future<AuthResult> signUp({
    required String email,
    required String password,
    required String nickname,
  }) =>
      _run(() => _auth.signUp(
            email: email,
            password: password,
            nickname: nickname,
          ));

  Future<AuthResult> logIn({
    required String email,
    required String password,
  }) =>
      _run(() => _auth.logIn(email: email, password: password));

  Future<void> logOut() async {
    await _auth.logOut();
    notifyListeners();
  }

  bool emailExists(String email) => _auth.emailExists(email);

  Future<bool> resetPasswordLocal({
    required String email,
    required String newPassword,
  }) =>
      _auth.resetPasswordLocal(email: email, newPassword: newPassword);

  Future<AuthResult> updateProfile({String? nickname, int? avatarId}) =>
      _run(() => _auth.updateProfile(nickname: nickname, avatarId: avatarId));

  Future<void> changePassword(String newPassword) async {
    await _auth.changePassword(newPassword);
    notifyListeners();
  }

  Future<void> deleteAccount() async {
    await _auth.deleteAccount();
    notifyListeners();
  }

  Future<AuthResult> _run(Future<AuthResult> Function() op) async {
    _busy = true;
    notifyListeners();
    try {
      final result = await op();
      return result;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }
}
