import '../local/local_store.dart';

enum SyncState { notConfigured, idle, syncing, success, error, offline }

class SyncStatus {
  const SyncStatus(this.state, {this.lastSyncAt, this.message});

  final SyncState state;
  final DateTime? lastSyncAt;
  final String? message;
}

/// Kontrak Cloud Backup & Cross-Device Sync yang dipakai `SyncController`.
/// Implementasi:
///   * [CloudSyncService]  — STUB JUJUR lokal (default, belum ada backend).
///   * `FirebaseCloudSync` — Firestore (aktif bila Firebase dikonfigurasi).
abstract class CloudBackend {
  bool get isConfigured;
  List<String> get backedUpItems;
  SyncStatus get status;
  Future<SyncStatus> sync();
}

/// Layanan Cloud Backup & Cross-Device Sync — STUB JUJUR (default).
///
/// Belum ada backend yang dikonfigurasi (mis. Firebase/Firestore). Service ini
/// SENGAJA tidak memalsukan keberhasilan sinkronisasi. Status default adalah
/// [SyncState.notConfigured]. Begitu Firebase dihubungkan, `main()` akan memakai
/// `FirebaseCloudSync` sebagai gantinya — UI tidak perlu berubah.
///
/// Data yang AKAN dibackup saat cloud aktif:
///   * Profil pengguna (nickname, preferensi)
///   * Riwayat sesi (Journal) & ringkasan progress
///   * Achievements
///   * Opt-in leaderboard (consistency score), bila diizinkan pengguna
///
/// Yang TIDAK otomatis dipindah: baseline kalibrasi sudut bersifat per-perangkat
/// dan sebaiknya dikalibrasi ulang di HP baru (hardware sensor berbeda).
class CloudSyncService implements CloudBackend {
  CloudSyncService(this._store);

  final LocalStore _store;

  /// True hanya bila backend benar-benar dikonfigurasi. Untuk stub lokal ini
  /// selalu false.
  @override
  bool get isConfigured => false;

  @override
  List<String> get backedUpItems => const [
        'Profil pengguna (nickname & preferensi)',
        'Riwayat sesi (Journal) & ringkasan progress',
        'Achievements',
        'Consistency score untuk leaderboard (jika opt-in)',
      ];

  @override
  SyncStatus get status {
    if (!isConfigured) {
      return SyncStatus(
        SyncState.notConfigured,
        lastSyncAt: _store.lastSyncAt,
        message:
            'Cloud backend belum dikonfigurasi. Sinkronisasi antar-perangkat '
            'akan aktif setelah Firebase disiapkan.',
      );
    }
    return SyncStatus(SyncState.idle, lastSyncAt: _store.lastSyncAt);
  }

  /// Percobaan sinkronisasi manual. Tidak memalsukan sukses.
  @override
  Future<SyncStatus> sync() async {
    if (!isConfigured) {
      return status; // tetap notConfigured
    }
    return status;
  }
}
