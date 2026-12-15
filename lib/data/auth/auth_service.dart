import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

import '../local/local_store.dart';
import 'auth_backend.dart';
import 'auth_result.dart';
import 'user_profile.dart';

export 'auth_result.dart';

/// Autentikasi LOKAL (on-device) — implementasi default [AuthBackend].
///
/// PENTING — kejujuran implementasi:
///   * Ini BUKAN cloud auth. Tidak ada server. Akun disimpan di perangkat ini
///     saja (SharedPreferences). Login di HP lain TIDAK akan menemukan akun ini
///     sampai Cloud Authentication (Firebase Auth) dikonfigurasi.
///   * Password tidak disimpan plaintext: disimpan sebagai salted SHA-256.
///     (Catatan: hashing di klien bukan pengganti backend aman; ini lapisan
///     minimum untuk prototipe lokal.)
///   * "Forgot password" lokal hanya mengizinkan set ulang di perangkat yang
///     sama; tidak ada email reset yang benar-benar dikirim.
class AuthService implements AuthBackend {
  AuthService(this._store);

  final LocalStore _store;
  final Random _rng = Random.secure();

  UserProfile? _current;

  @override
  bool get isCloud => false;

  @override
  UserProfile? get currentUser => _current;

  @override
  bool get isLoggedIn => _current != null;

  /// Pada backend lokal perubahan state selalu dipicu lewat method yang
  /// dipanggil controller, jadi callback asinkron tidak diperlukan (no-op).
  @override
  set onAuthChanged(void Function()? cb) {}

  /// Muat sesi tersimpan (dipanggil saat start).
  @override
  void restoreSession() {
    final email = _store.currentUserEmail;
    if (email == null) return;
    final user = _readUsers()[email.toLowerCase()];
    if (user != null) {
      _current = UserProfile.fromJson(user);
    }
  }

  @override
  Future<AuthResult> signUp({
    required String email,
    required String password,
    required String nickname,
  }) async {
    final e = email.trim().toLowerCase();
    if (!_isValidEmail(e)) {
      return const AuthResult.failure('Format email tidak valid.');
    }
    if (password.length < 6) {
      return const AuthResult.failure('Password minimal 6 karakter.');
    }
    final users = _readUsers();
    if (users.containsKey(e)) {
      return const AuthResult.failure('Email sudah terdaftar di perangkat ini.');
    }

    final salt = _newSalt();
    final profile = UserProfile(
      email: e,
      nickname: nickname.trim().isEmpty ? e.split('@').first : nickname.trim(),
      createdAt: DateTime.now(),
    );
    users[e] = {
      ...profile.toJson(),
      'salt': salt,
      'hash': _hash(password, salt),
    };
    await _writeUsers(users);
    await _store.setCurrentUserEmail(e);
    _current = profile;
    return AuthResult.success(profile);
  }

  @override
  Future<AuthResult> logIn({
    required String email,
    required String password,
  }) async {
    final e = email.trim().toLowerCase();
    final users = _readUsers();
    final record = users[e];
    if (record == null) {
      return const AuthResult.failure('Akun tidak ditemukan di perangkat ini.');
    }
    final salt = record['salt'] as String? ?? '';
    if (_hash(password, salt) != record['hash']) {
      return const AuthResult.failure('Password salah.');
    }
    final profile = UserProfile.fromJson(record);
    await _store.setCurrentUserEmail(e);
    _current = profile;
    return AuthResult.success(profile);
  }

  @override
  Future<void> logOut() async {
    await _store.setCurrentUserEmail(null);
    _current = null;
  }

  /// Reset password LOKAL (perangkat yang sama). Mengembalikan true bila email
  /// terdaftar. Tidak ada email yang benar-benar dikirim.
  @override
  Future<bool> resetPasswordLocal({
    required String email,
    required String newPassword,
  }) async {
    final e = email.trim().toLowerCase();
    final users = _readUsers();
    final record = users[e];
    if (record == null || newPassword.length < 6) return false;
    final salt = _newSalt();
    record['salt'] = salt;
    record['hash'] = _hash(newPassword, salt);
    users[e] = record;
    await _writeUsers(users);
    return true;
  }

  @override
  bool emailExists(String email) =>
      _readUsers().containsKey(email.trim().toLowerCase());

  @override
  Future<AuthResult> updateProfile({
    String? nickname,
    int? avatarId,
  }) async {
    final cur = _current;
    if (cur == null) return const AuthResult.failure('Belum login.');
    final updated = cur.copyWith(nickname: nickname, avatarId: avatarId);
    final users = _readUsers();
    final record = users[cur.email] ?? {};
    record.addAll(updated.toJson());
    users[cur.email] = record;
    await _writeUsers(users);
    _current = updated;
    return AuthResult.success(updated);
  }

  @override
  Future<void> changePassword(String newPassword) async {
    final cur = _current;
    if (cur == null) return;
    await resetPasswordLocal(email: cur.email, newPassword: newPassword);
  }

  /// Hapus akun + data terkait di perangkat ini.
  @override
  Future<void> deleteAccount() async {
    final cur = _current;
    if (cur == null) return;
    final users = _readUsers()..remove(cur.email);
    await _writeUsers(users);
    await _store.setCurrentUserEmail(null);
    _current = null;
  }

  // --- helpers ---------------------------------------------------------------
  Map<String, Map<String, dynamic>> _readUsers() {
    final raw = _store.usersJson;
    if (raw == null || raw.isEmpty) return {};
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return map.map((k, v) => MapEntry(k, Map<String, dynamic>.from(v as Map)));
    } catch (_) {
      return {};
    }
  }

  Future<void> _writeUsers(Map<String, Map<String, dynamic>> users) =>
      _store.setUsersJson(jsonEncode(users));

  String _newSalt() {
    final bytes = List<int>.generate(16, (_) => _rng.nextInt(256));
    return base64Url.encode(bytes);
  }

  String _hash(String password, String salt) =>
      sha256.convert(utf8.encode('$salt::$password')).toString();

  bool _isValidEmail(String email) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
}
