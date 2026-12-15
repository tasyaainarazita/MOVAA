import 'package:firebase_core/firebase_core.dart';

/// Inisialisasi Firebase yang TIDAK memaksa.
///
/// Bila `google-services.json` belum ada (atau inisialisasi gagal karena sebab
/// lain), [ready] tetap `false` dan aplikasi memakai backend LOKAL — persis
/// seperti sebelum Firebase disiapkan. Tidak ada crash, tidak ada data palsu.
///
/// Catatan platform:
///   * Android: `Firebase.initializeApp()` tanpa argumen membaca konfigurasi
///     native dari `android/app/google-services.json` (lewat plugin
///     google-services). Cukup untuk MOVA yang menyasar Android.
///   * Multi-platform (iOS/web): jalankan `flutterfire configure`, lalu teruskan
///     `options: DefaultFirebaseOptions.currentPlatform` di bawah.
class MovaFirebase {
  MovaFirebase._();

  static bool _ready = false;

  /// True hanya bila Firebase benar-benar berhasil diinisialisasi.
  static bool get ready => _ready;

  /// Coba inisialisasi Firebase. Aman dipanggil tanpa konfigurasi: menangkap
  /// error dan mengembalikan `false` alih-alih membuat aplikasi gagal start.
  static Future<bool> tryInit() async {
    if (_ready) return true;
    try {
      await Firebase.initializeApp(
        // Setelah `flutterfire configure`, aktifkan baris berikut:
        // options: DefaultFirebaseOptions.currentPlatform,
      );
      _ready = true;
    } catch (_) {
      _ready = false;
    }
    return _ready;
  }
}
