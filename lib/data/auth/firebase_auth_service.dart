import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;

import 'auth_backend.dart';
import 'auth_result.dart';
import 'user_profile.dart';

/// Autentikasi CLOUD berbasis Firebase Auth, dengan profil di Firestore.
///
/// Aktif HANYA bila Firebase berhasil diinisialisasi (lihat `MovaFirebase`).
/// Semua operasi memanggil Firebase sungguhan — tidak ada data palsu.
///
/// Belum diuji terhadap proyek Firebase nyata pada sesi pembuatan (butuh
/// `google-services.json`); verifikasi dilakukan saat developer menghubungkan
/// proyek Firebase miliknya.
class FirebaseAuthService implements AuthBackend {
  FirebaseAuthService({fb.FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth ?? fb.FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final fb.FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  UserProfile? _current;
  void Function()? _onAuthChanged;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  @override
  bool get isCloud => true;

  @override
  UserProfile? get currentUser => _current;

  @override
  bool get isLoggedIn => _auth.currentUser != null;

  @override
  set onAuthChanged(void Function()? cb) => _onAuthChanged = cb;

  @override
  void restoreSession() {
    // Sinkron: pakai info yang sudah tersedia di FirebaseAuth saat start.
    final u = _auth.currentUser;
    if (u != null) _current = _profileFromFirebase(u);

    // Asinkron: dengarkan perubahan state + muat profil lengkap dari Firestore.
    _auth.authStateChanges().listen((user) async {
      _current = user == null ? null : await _loadProfile(user);
      _onAuthChanged?.call();
    });
  }

  @override
  Future<AuthResult> signUp({
    required String email,
    required String password,
    required String nickname,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user!;
      final nick = nickname.trim().isEmpty
          ? (user.email ?? email).split('@').first
          : nickname.trim();
      await user.updateDisplayName(nick);
      final profile = UserProfile(
        email: user.email ?? email.trim(),
        nickname: nick,
        createdAt: DateTime.now(),
      );
      await _users.doc(user.uid).set(
        {...profile.toJson(), 'uid': user.uid},
        SetOptions(merge: true),
      );
      _current = profile;
      return AuthResult.success(profile);
    } on fb.FirebaseAuthException catch (e) {
      return AuthResult.failure(_message(e));
    } catch (e) {
      return AuthResult.failure('Gagal mendaftar: $e');
    }
  }

  @override
  Future<AuthResult> logIn({
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final profile = await _loadProfile(cred.user!);
      _current = profile;
      return AuthResult.success(profile);
    } on fb.FirebaseAuthException catch (e) {
      return AuthResult.failure(_message(e));
    } catch (e) {
      return AuthResult.failure('Gagal masuk: $e');
    }
  }

  @override
  Future<void> logOut() async {
    await _auth.signOut();
    _current = null;
  }

  @override
  bool emailExists(String email) {
    // Firebase tidak mengekspos pengecekan sinkron, dan enumerasi email sengaja
    // dibatasi demi privasi. Pendaftaran ganda ditolak server dengan
    // 'email-already-in-use'.
    return false;
  }

  @override
  Future<bool> resetPasswordLocal({
    required String email,
    required String newPassword,
  }) async {
    // Mode cloud: reset dilakukan via EMAIL (parameter newPassword diabaikan —
    // perubahan sebenarnya terjadi lewat tautan di email pengguna).
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<AuthResult> updateProfile({String? nickname, int? avatarId}) async {
    final u = _auth.currentUser;
    if (u == null) return const AuthResult.failure('Belum login.');
    try {
      final nick = nickname?.trim();
      if (nick != null && nick.isNotEmpty) {
        await u.updateDisplayName(nick);
      }
      final data = <String, dynamic>{};
      if (nick != null) data['nickname'] = nick;
      if (avatarId != null) data['avatarId'] = avatarId;
      if (data.isNotEmpty) {
        await _users.doc(u.uid).set(data, SetOptions(merge: true));
      }
      final updated = (_current ?? _profileFromFirebase(u))
          .copyWith(nickname: nick, avatarId: avatarId);
      _current = updated;
      return AuthResult.success(updated);
    } catch (e) {
      return AuthResult.failure('Gagal memperbarui profil: $e');
    }
  }

  @override
  Future<void> changePassword(String newPassword) async {
    await _auth.currentUser?.updatePassword(newPassword);
  }

  @override
  Future<void> deleteAccount() async {
    final u = _auth.currentUser;
    if (u == null) return;
    try {
      await _users.doc(u.uid).delete();
    } catch (_) {
      // Abaikan kegagalan hapus dokumen; tetap lanjut hapus akun auth.
    }
    await u.delete();
    _current = null;
  }

  // --- helpers ---------------------------------------------------------------
  Future<UserProfile> _loadProfile(fb.User user) async {
    try {
      final data = (await _users.doc(user.uid).get()).data();
      if (data != null) {
        return UserProfile.fromJson({
          'email': user.email ?? data['email'] ?? '',
          'nickname': data['nickname'] ?? user.displayName ?? '',
          'avatarId': data['avatarId'] ?? 0,
          'createdAt': data['createdAt'],
        });
      }
    } catch (_) {
      // Fallback ke info dari FirebaseAuth bila Firestore tak terjangkau.
    }
    return _profileFromFirebase(user);
  }

  UserProfile _profileFromFirebase(fb.User user) => UserProfile(
        email: user.email ?? '',
        nickname: user.displayName ?? (user.email?.split('@').first ?? 'User'),
      );

  String _message(fb.FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'Email sudah terdaftar.';
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'weak-password':
        return 'Password terlalu lemah (minimal 6 karakter).';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau password salah.';
      case 'network-request-failed':
        return 'Tidak ada koneksi internet.';
      default:
        return e.message ?? 'Autentikasi gagal (${e.code}).';
    }
  }
}
