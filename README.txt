============================================================
ORANG 1 — MESIN DETEKSI POSISI (SENSOR, KALIBRASI, MONITORING)
Paket kontribusi untuk integrasi ke branch GitHub
============================================================

Folder ini sudah mengikuti struktur ROOT repository MOVA. Artinya: isi folder ini
dapat LANGSUNG disalin ke root project pada branch Orang 1, dan setiap file akan
otomatis jatuh ke lokasi yang benar (lib/..., test/...). Tidak perlu mengatur
lokasi file satu per satu.

Sumber asli : E:\Downloads\MOVA\MOVA\04_MOVA_FINAL
Isi folder  : SALINAN (copy) file milik Orang 1 (26 file) + README.txt ini.
Catatan     : paket ini BUKAN aplikasi Flutter mandiri; import ke file anggota
              lain memang masih ada. Pengerjaan & pengujian dilakukan di project
              MOVA lengkap pada branch Orang 1, bukan di folder ini.

------------------------------------------------------------
1. FOKUS DAN TANGGUNG JAWAB
------------------------------------------------------------
Algoritma inti deteksi postur: pembacaan sensor, kemiringan/rotasi, kalibrasi
baseline, deteksi orientasi/landscape, klasifikasi Normal/Warning real-time,
serta UI kalibrasi & koreksi.

------------------------------------------------------------
2. DAFTAR FILE DALAM PAKET INI (26 file; relative path = lokasi di repo)
------------------------------------------------------------
LOGIC / CORE (12):
  lib/core/sensors/vector3.dart            : Vektor 3D + operasi matematis dasar.
  lib/core/sensors/device_orientation.dart : Enum & util orientasi layar.
  lib/core/sensors/sensor_sample.dart      : Model satu sampel sensor.
  lib/core/sensors/sensor_service.dart     : Stream accelerometer/gyroscope -> sample.
  lib/core/posture/posture_config.dart     : Parameter/ambang batas engine.
  lib/core/posture/posture_state.dart      : Enum status + struktur evaluasi.
  lib/core/posture/posture_baseline.dart   : Model baseline acuan per orientasi.
  lib/core/posture/posture_analyzer.dart   : Inti algoritma evaluasi postur.
  lib/core/posture/posture_monitor.dart    : Orkestrator engine (integrasi pusat).
  lib/core/posture/calibration_controller.dart       : Proses & state kalibrasi.
  lib/core/posture/orientation_baseline_store.dart   : Simpan/serialisasi baseline.
  lib/core/posture/auto_recalibration_controller.dart: Logika auto-rekalibrasi.
STATE (1):
  lib/state/monitor_controller.dart        : Controller utama pemantauan.
UI SCREEN (2):
  lib/ui/screens/calibration_screen.dart
  lib/ui/screens/tabs/correction_screen.dart
UI WIDGET (6):
  lib/ui/widgets/orientation_visualizer.dart
  lib/ui/widgets/calibration_ring_painter.dart
  lib/ui/widgets/hero_status_circle.dart
  lib/ui/widgets/score_ring.dart           (lihat dependency: dipakai Orang 2 & 3)
  lib/ui/widgets/active_monitoring_banner.dart
  lib/ui/widgets/status_pill.dart
UI TEKNIS (1):
  lib/ui/posture_demo_page.dart            : Demo engine (dipakai feature_extension_test).
TEST (4):
  test/posture_logic_test.dart
  test/feature_extension_test.dart
  test/landscape_test.dart
  test/mirror_fix_test.dart

------------------------------------------------------------
3. DEPENDENCY PADA ANGGOTA LAIN (jangan disalin — milik orang lain)
------------------------------------------------------------
- monitor_controller.dart memakai milik Orang 2: PostureGuidance,
  HapticFeedbackService, BackgroundPostureService, ActivityEstimator.
- monitor_controller.dart memakai milik Orang 3: SettingsController,
  JournalController, LocalStore, SessionRecord.
- hero_status_circle.dart memakai enum HeroStatus dari lib/ui/naomi_models.dart
  (owner Orang 2).
- score_ring.dart & status_pill.dart: owner Orang 1 sesuai acuan, namun
  score_ring dipakai layar Orang 2 (session_detail) & Orang 3 (community) ->
  koordinasi bila mengubah tampilannya.
- core/mova_core.dart (barrel, owner Orang 3) meng-export modul core Orang 1.
File-file dependency di atas SUDAH ADA di branch (checkout penuh), jadi tidak
perlu disalin dari paket ini.

============================================================
4. PANDUAN INTEGRASI GITHUB (LANGKAH DEMI LANGKAH)
============================================================
Ganti <URL_REPO> dan <folder-clone> sesuai repository & lokasi kerja Anda.
Branch Orang 1 (disarankan): feat/orang1-sensor-posture

LANGKAH A — Clone repository (sekali saja):
  git clone <URL_REPO> <folder-clone>
  cd <folder-clone>

LANGKAH B — Siapkan/pindah ke branch Orang 1:
  git fetch origin
  # bila branch sudah ada di remote:
  git checkout feat/orang1-sensor-posture
  # bila belum ada, buat dari branch utama (main/master):
  #   git checkout main
  #   git pull
  #   git checkout -b feat/orang1-sensor-posture

LANGKAH C — Salin isi paket ini ke root clone (KECUALI README.txt):
  PowerShell (robocopy — struktur folder otomatis terjaga):
    robocopy "E:\Downloads\MOVA\MOVA\PEMBAGIAN_CODE_MOVA\ORANG_1_SENSOR_POSTURE" "<folder-clone>" /E /XF README.txt
  (Opsi lain, Git Bash: rsync -av --exclude 'README.txt' \
     "/e/Downloads/MOVA/MOVA/PEMBAGIAN_CODE_MOVA/ORANG_1_SENSOR_POSTURE/" "<folder-clone>/")
  PENTING: JANGAN menyalin README.txt ini ke repo (/XF README.txt sudah
  mengecualikannya). File lain akan jatuh tepat ke lib/... dan test/...

LANGKAH D — Periksa perubahan sebelum commit:
  git status
  git diff
  Pastikan hanya file milik Orang 1 yang berubah. Jika ada file milik anggota
  lain ikut berubah, JANGAN lanjut — koordinasikan dulu.

LANGKAH E — Commit:
  git add lib/core/sensors lib/core/posture lib/state/monitor_controller.dart \
          lib/ui/screens/calibration_screen.dart lib/ui/screens/tabs/correction_screen.dart \
          lib/ui/widgets/orientation_visualizer.dart lib/ui/widgets/calibration_ring_painter.dart \
          lib/ui/widgets/hero_status_circle.dart lib/ui/widgets/score_ring.dart \
          lib/ui/widgets/active_monitoring_banner.dart lib/ui/widgets/status_pill.dart \
          lib/ui/posture_demo_page.dart test/posture_logic_test.dart \
          test/feature_extension_test.dart test/landscape_test.dart test/mirror_fix_test.dart
  # (atau `git add -A` bila yakin hanya file Orang 1 yang berubah)
  git commit -m "Orang 1: mesin deteksi posisi (sensor, kalibrasi, monitoring)"

LANGKAH F — Push:
  git push -u origin feat/orang1-sensor-posture

LANGKAH G — Pull Request (di GitHub):
  Buka repository di GitHub -> "Compare & pull request" dari
  feat/orang1-sensor-posture ke branch utama. Isi deskripsi, minta review,
  JANGAN merge sebelum disepakati tim.
  Urutan PR tim yang disarankan: Orang 3 -> Orang 1 -> Orang 2
  (karena Orang 1 & 2 bergantung pada fondasi Orang 3; Orang 2 memakai engine
  Orang 1).

CATATAN GITHUB:
- Tetap SATU project lengkap + SATU repository; branch Orang 1 tetap berisi
  SELURUH project, bukan hanya file ini.
- Jangan commit file sensitif/generated: build/, .dart_tool/, google-services.json.
- Verifikasi di project lengkap: flutter pub get; flutter test.

------------------------------------------------------------
5. REKAP & KOMPLEKSITAS
------------------------------------------------------------
lib=22, test=4. TOTAL=26 file. Kompleksitas: TINGGI (algoritma sensor).
