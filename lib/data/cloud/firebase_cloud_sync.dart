import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;

import '../community/community_repository.dart';
import '../local/journal_repository.dart';
import '../local/local_store.dart';
import 'cloud_sync_service.dart';

/// Cloud Backup & Cross-Device Sync berbasis Firestore.
///
/// Aktif hanya bila Firebase terinisialisasi (lihat `MovaFirebase`) DAN pengguna
/// sudah login via Firebase Auth. Mengunggah profil, riwayat sesi, dan skor
/// konsistensi (untuk leaderboard bila opt-in). Tidak memalsukan sukses:
/// kegagalan jaringan/izin dikembalikan sebagai [SyncState.error].
///
/// Belum diuji terhadap proyek Firebase nyata pada sesi pembuatan.
class FirebaseCloudSync implements CloudBackend {
  FirebaseCloudSync(
    LocalStore store, {
    FirebaseFirestore? firestore,
    fb.FirebaseAuth? auth,
    JournalRepository? journal,
  })  : _store = store,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? fb.FirebaseAuth.instance,
        _journal = journal ?? JournalRepository(store);

  final LocalStore _store;
  final FirebaseFirestore _firestore;
  final fb.FirebaseAuth _auth;
  final JournalRepository _journal;

  @override
  bool get isConfigured => true;

  @override
  List<String> get backedUpItems => const [
        'Profil pengguna (nickname & preferensi)',
        'Riwayat sesi (Journal) & ringkasan progress',
        'Achievements',
        'Consistency score untuk leaderboard (jika opt-in)',
      ];

  @override
  SyncStatus get status {
    if (_auth.currentUser == null) {
      return SyncStatus(
        SyncState.error,
        lastSyncAt: _store.lastSyncAt,
        message: 'Masuk dulu untuk mengaktifkan sinkronisasi cloud.',
      );
    }
    return SyncStatus(SyncState.idle, lastSyncAt: _store.lastSyncAt);
  }

  @override
  Future<SyncStatus> sync() async {
    final user = _auth.currentUser;
    if (user == null) return status;

    try {
      final sessions = _journal.loadAll();
      final stats = const CommunityRepository().computeLocalStats(sessions);
      final nickname =
          user.displayName ?? (user.email?.split('@').first ?? 'User');
      final now = DateTime.now();

      final userDoc = _firestore.collection('users').doc(user.uid);
      await userDoc.set({
        'uid': user.uid,
        'email': user.email,
        'nickname': nickname,
        'lastSyncAt': now.toIso8601String(),
        'sessionCount': sessions.length,
        'consistencyScore': stats.consistencyScore,
        'activeDays': stats.activeDays,
      }, SetOptions(merge: true));

      // Firestore membatasi 500 operasi per batch → tulis bertahap.
      const chunkSize = 400;
      for (var i = 0; i < sessions.length; i += chunkSize) {
        final batch = _firestore.batch();
        for (final s in sessions.skip(i).take(chunkSize)) {
          batch.set(
            userDoc.collection('sessions').doc(s.id),
            s.toJson(),
            SetOptions(merge: true),
          );
        }
        await batch.commit();
      }

      // Leaderboard publik HANYA bila pengguna opt-in. Simpan nickname + skor
      // saja — tanpa email atau data sensor mentah (privasi).
      if (_store.communityOptIn) {
        await _firestore.collection('leaderboard').doc(user.uid).set({
          'nickname': nickname,
          'consistencyScore': stats.consistencyScore,
          'updatedAt': now.toIso8601String(),
        }, SetOptions(merge: true));
      }

      await _store.setLastSyncAt(now);
      return SyncStatus(SyncState.success, lastSyncAt: now);
    } catch (e) {
      return SyncStatus(
        SyncState.error,
        lastSyncAt: _store.lastSyncAt,
        message: 'Sinkronisasi gagal: $e',
      );
    }
  }
}
