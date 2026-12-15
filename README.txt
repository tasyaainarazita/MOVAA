============================================================
ORANG 2 — KONTEKS, FEEDBACK & BACKGROUND (AKTIVITAS, SCREEN TIME, ALERT)
Paket kontribusi untuk integrasi ke branch GitHub
============================================================

Folder ini sudah mengikuti struktur ROOT repository MOVA. Isi folder ini dapat
LANGSUNG disalin ke root project pada branch Orang 2, dan setiap file otomatis
jatuh ke lokasi yang benar (lib/..., test/..., android/...). Tidak perlu mengatur
lokasi file satu per satu.

Sumber asli : E:\Downloads\MOVA\MOVA\04_MOVA_FINAL
Isi folder  : SALINAN (copy) file milik Orang 2 (27 file) + README.txt ini.
Catatan     : paket ini BUKAN aplikasi Flutter mandiri. Pengerjaan & pengujian
              dilakukan di project MOVA lengkap pada branch Orang 2.

------------------------------------------------------------
1. FOKUS DAN TANGGUNG JAWAB
------------------------------------------------------------
Estimasi aktivitas, Smart Monitoring (auto pause/resume), background service,
Progressive Posture Alert + notifikasi, screen time, feedback (haptic),
dashboard Beranda, dan Riwayat (journal). Termasuk jembatan native Android.

------------------------------------------------------------
2. DAFTAR FILE DALAM PAKET INI (27 file; relative path = lokasi di repo)
------------------------------------------------------------
LOGIC / CORE (7):
  lib/core/posture/activity_estimator.dart : Estimasi aktivitas Diam/Berjalan
       (di folder posture TETAPI milik Orang 2 sesuai acuan).
  lib/core/usage/screen_time_logic.dart    : Logika batas & pengingat waktu layar.
  lib/core/usage/usage_stats_service.dart  : Bridge Dart <-> UsageStatsManager.
  lib/core/feedback/haptic_feedback_service.dart : Getaran halus koreksi.
  lib/core/guidance/posture_guidance.dart  : Panduan koreksi real-time.
  lib/core/background/background_posture_service.dart : Bridge foreground service.
  lib/core/journal/session_record.dart     : Model catatan sesi + JSON.
STATE (2):
  lib/state/screen_time_controller.dart
  lib/state/journal_controller.dart
UI SCREEN (4):
  lib/ui/screens/tabs/home_screen.dart
  lib/ui/screens/tabs/journal_screen.dart
  lib/ui/screens/supporting/screen_time_settings_screen.dart
  lib/ui/screens/supporting/session_detail_screen.dart
UI WIDGET & OVERLAY (6):
  lib/ui/widgets/screen_time_card.dart
  lib/ui/widgets/weekly_trend_chart.dart
  lib/ui/widgets/metric_grid_card.dart
  lib/ui/widgets/metric_tile.dart
  lib/ui/overlays/overlays.dart            (confirmDestructive dipakai Orang 3)
  lib/ui/widgets/score_donut.dart
UI MODEL BERSAMA (1):
  lib/ui/naomi_models.dart                 (HeroStatus dipakai widget Orang 1)
NATIVE ANDROID (2):
  android/app/src/main/kotlin/com/kelompok6/mova/MovaForegroundService.kt
  android/app/src/main/kotlin/com/kelompok6/mova/UsageStatsBridge.kt
TEST (5):
  test/activity_estimator_test.dart
  test/background_service_test.dart
  test/screen_time_test.dart
  test/progressive_alert_test.dart
  test/posture_guidance_test.dart

------------------------------------------------------------
3. DEPENDENCY PADA ANGGOTA LAIN (jangan disalin — milik orang lain)
------------------------------------------------------------
- Mengonsumsi output engine Orang 1: SensorSample, PostureEvaluation,
  PostureBaseline, PostureMonitor.
- journal_controller.dart memakai JournalRepository & LocalStore (Orang 3).
- NATIVE: MovaForegroundService.kt & UsageStatsBridge.kt dipanggil via
  MethodChannel yang DIDAFTARKAN di MainActivity.kt (owner Orang 3). Nama channel
  harus persis: "com.kelompok6.mova/background_service" & "/usage_stats".
  Perubahan izin di AndroidManifest.xml (owner Orang 3) wajib dikoordinasikan.

============================================================
4. PANDUAN INTEGRASI GITHUB (LANGKAH DEMI LANGKAH)
============================================================
Ganti <URL_REPO> dan <folder-clone> sesuai repository & lokasi kerja Anda.
Branch Orang 2 (disarankan): feat/orang2-monitoring-feedback

LANGKAH A — Clone repository (sekali saja):
  git clone <URL_REPO> <folder-clone>
  cd <folder-clone>

LANGKAH B — Siapkan/pindah ke branch Orang 2:
  git fetch origin
  git checkout feat/orang2-monitoring-feedback
  # bila belum ada:
  #   git checkout main && git pull && git checkout -b feat/orang2-monitoring-feedback

LANGKAH C — Salin isi paket ini ke root clone (KECUALI README.txt):
  PowerShell (robocopy — struktur lib/test/android otomatis terjaga):
    robocopy "E:\Downloads\MOVA\MOVA\PEMBAGIAN_CODE_MOVA\ORANG_2_MONITORING_FEEDBACK" "<folder-clone>" /E /XF README.txt
  (Git Bash: rsync -av --exclude 'README.txt' \
     "/e/Downloads/MOVA/MOVA/PEMBAGIAN_CODE_MOVA/ORANG_2_MONITORING_FEEDBACK/" "<folder-clone>/")
  PENTING: JANGAN menyalin README.txt ke repo. File Kotlin akan jatuh tepat ke
  android/app/src/main/kotlin/com/kelompok6/mova/ (kedalaman path WAJIB utuh).

LANGKAH D — Periksa perubahan:
  git status
  git diff
  Pastikan hanya file milik Orang 2 yang berubah; jika file anggota lain ikut
  berubah, koordinasikan dulu (terutama MainActivity.kt & AndroidManifest.xml).

LANGKAH E — Commit:
  git add lib/core/posture/activity_estimator.dart lib/core/usage lib/core/feedback \
          lib/core/guidance lib/core/background lib/core/journal/session_record.dart \
          lib/state/screen_time_controller.dart lib/state/journal_controller.dart \
          lib/ui/screens/tabs/home_screen.dart lib/ui/screens/tabs/journal_screen.dart \
          lib/ui/screens/supporting/screen_time_settings_screen.dart \
          lib/ui/screens/supporting/session_detail_screen.dart \
          lib/ui/widgets/screen_time_card.dart lib/ui/widgets/weekly_trend_chart.dart \
          lib/ui/widgets/metric_grid_card.dart lib/ui/widgets/metric_tile.dart \
          lib/ui/overlays/overlays.dart lib/ui/widgets/score_donut.dart lib/ui/naomi_models.dart \
          android/app/src/main/kotlin/com/kelompok6/mova/MovaForegroundService.kt \
          android/app/src/main/kotlin/com/kelompok6/mova/UsageStatsBridge.kt \
          test/activity_estimator_test.dart test/background_service_test.dart \
          test/screen_time_test.dart test/progressive_alert_test.dart test/posture_guidance_test.dart
  git commit -m "Orang 2: konteks, feedback & background (aktivitas, screen time, alert)"

LANGKAH F — Push:
  git push -u origin feat/orang2-monitoring-feedback

LANGKAH G — Pull Request (di GitHub):
  Buat PR dari feat/orang2-monitoring-feedback ke branch utama; minta review;
  JANGAN merge sebelum disepakati. Urutan PR tim: Orang 3 -> Orang 1 -> Orang 2
  (Orang 2 bergantung pada engine Orang 1 & fondasi Orang 3).

CATATAN GITHUB:
- Satu project + satu repo; branch Orang 2 tetap berisi SELURUH project.
- Jangan commit build/, .dart_tool/, google-services.json.
- Verifikasi: flutter pub get; flutter test.

------------------------------------------------------------
5. REKAP & KOMPLEKSITAS
------------------------------------------------------------
lib=20, native=2, test=5. TOTAL=27 file. Kompleksitas: TINGGI (integrasi native
Android + background + izin sistem).
