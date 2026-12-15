import 'dart:convert';

import 'package:flutter/widgets.dart';

import '../core/usage/screen_time_logic.dart';
import '../core/usage/usage_stats_service.dart';
import '../data/local/local_store.dart';

/// Controller Screen Time Monitoring (independen dari pemantauan postur).
///
/// Tanggung jawab:
///   * Mengambil total waktu layar hari ini dari Android (UsageStatsManager).
///   * Menyimpan riwayat harian secara lokal (tidak menghapus data lama).
///   * Mengelola batas harian kustom (jam+menit) & toggle pengingat.
///   * Mengirim heads-up reminder pada 80% & 100% batas — masing-masing sekali
///     per hari (reset tengah malam).
///
/// Kejujuran data: angka hanya berasal dari UsageStatsManager. Bila izin Usage
/// Access belum diberikan, controller TIDAK menampilkan angka nol seolah data
/// terbaca — UI memakai [permissionGranted] untuk membedakannya.
class ScreenTimeController extends ChangeNotifier with WidgetsBindingObserver {
  ScreenTimeController({
    required LocalStore store,
    UsageStatsService? service,
    bool observeLifecycle = true,
    bool autoRefresh = true,
  })  : _store = store,
        _service = service ?? UsageStatsService(),
        _observeLifecycle = observeLifecycle {
    _loadFromStore();
    if (_observeLifecycle) {
      WidgetsBinding.instance.addObserver(this);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (autoRefresh) refresh();
      });
    } else if (autoRefresh) {
      refresh();
    }
  }

  final LocalStore _store;
  final UsageStatsService _service;
  final bool _observeLifecycle;

  // --- observable state ------------------------------------------------------
  bool _permissionGranted = false;
  Duration _todayUsed = Duration.zero;
  Duration? _limit;
  bool _reminderEnabled = true;
  bool _refreshing = false;
  bool _checkedPermission = false;
  Map<String, Duration> _history = <String, Duration>{};
  ReminderDayState _reminderState = ReminderDayState.empty('');

  bool get permissionGranted => _permissionGranted;

  /// True setelah status izin pernah dicek sekali (agar UI tak berkedip antara
  /// "belum tahu" dan "belum diizinkan").
  bool get permissionChecked => _checkedPermission;
  Duration get todayUsed => _todayUsed;
  Duration? get dailyLimit => _limit;
  bool get hasLimit => _limit != null;
  bool get reminderEnabled => _reminderEnabled;
  bool get isRefreshing => _refreshing;

  /// Rasio penggunaan terhadap batas (0..n), atau null bila batas belum diatur.
  double? get limitRatio => usageRatio(_todayUsed, _limit);

  /// Persentase bulat terhadap batas, atau null bila batas belum diatur.
  int? get limitPercent => usagePercent(_todayUsed, _limit);

  /// Riwayat harian terurut (terbaru dulu), dibatasi [limitDays].
  List<DailyScreenTime> history({int limitDays = 14}) =>
      historyToList(_history, limitDays: limitDays);

  bool get hasHistory => _history.isNotEmpty;

  // --- load & persist --------------------------------------------------------
  void _loadFromStore() {
    final mins = _store.screenTimeLimitMinutes;
    _limit = mins == null ? null : Duration(minutes: mins);
    _reminderEnabled = _store.screenTimeReminderEnabled;

    final rawHist = _store.screenTimeHistoryJson;
    if (rawHist != null && rawHist.isNotEmpty) {
      try {
        _history = decodeHistory(jsonDecode(rawHist) as Map<String, dynamic>);
      } catch (_) {
        _history = <String, Duration>{};
      }
    }
    final todayK = dayKey(DateTime.now());
    _todayUsed = _history[todayK] ?? Duration.zero;

    final rawState = _store.screenTimeReminderStateJson;
    if (rawState != null && rawState.isNotEmpty) {
      try {
        _reminderState =
            ReminderDayState.fromJson(jsonDecode(rawState) as Map<String, dynamic>);
      } catch (_) {
        _reminderState = ReminderDayState.empty(todayK);
      }
    } else {
      _reminderState = ReminderDayState.empty(todayK);
    }
  }

  Future<void> _persistHistory() =>
      _store.setScreenTimeHistoryJson(jsonEncode(encodeHistory(_history)));

  Future<void> _persistReminderState() => _store
      .setScreenTimeReminderStateJson(jsonEncode(_reminderState.toJson()));

  // --- refresh ---------------------------------------------------------------
  /// Ambil ulang data dari perangkat, perbarui riwayat, lalu evaluasi reminder.
  Future<void> refresh() async {
    if (_refreshing) return;
    _refreshing = true;
    notifyListeners();
    try {
      _permissionGranted = await _service.hasPermission();
      _checkedPermission = true;
      if (_permissionGranted) {
        final byDayMs = await _service.screenTimeByDay(days: 7);
        final fresh = byDayMs.map(
            (key, value) => MapEntry(key, Duration(milliseconds: value)));
        final todayK = dayKey(DateTime.now());
        _history = mergeHistory(_history, fresh, todayK);
        _todayUsed = fresh[todayK] ?? _history[todayK] ?? Duration.zero;
        await _persistHistory();
        await _evaluateReminder();
      }
    } finally {
      _refreshing = false;
      notifyListeners();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      refresh();
    }
  }

  /// Buka layar izin Usage Access.
  Future<void> openPermissionSettings() => _service.openPermissionSettings();

  // --- limit & reminder settings ---------------------------------------------
  /// Simpan batas harian dari input jam+menit. Mengembalikan pesan kesalahan
  /// (Bahasa Indonesia) bila tidak valid, atau null bila berhasil.
  Future<String?> setLimit(int hours, int minutes) async {
    final v = validateLimit(hours, minutes);
    if (!v.isValid) return v.error;
    _limit = v.limit;
    await _store.setScreenTimeLimitMinutes(v.limit!.inMinutes);
    // Batas berubah → evaluasi ulang ambang hari ini dari awal agar konsisten
    // tanpa spam (status "sekali per hari" direset untuk batas baru).
    _reminderState = ReminderDayState.empty(dayKey(DateTime.now()));
    await _persistReminderState();
    await _evaluateReminder();
    notifyListeners();
    return null;
  }

  /// Hapus batas harian. Pencatatan screen time tetap berjalan.
  Future<void> clearLimit() async {
    _limit = null;
    await _store.clearScreenTimeLimit();
    notifyListeners();
  }

  /// Aktif/nonaktifkan pengingat. Tidak memengaruhi pencatatan screen time.
  Future<void> setReminderEnabled(bool enabled) async {
    _reminderEnabled = enabled;
    await _store.setScreenTimeReminderEnabled(enabled);
    notifyListeners();
  }

  // --- reminder dispatch -----------------------------------------------------
  Future<void> _evaluateReminder() async {
    if (!_reminderEnabled || _limit == null) return;

    final todayK = dayKey(DateTime.now());
    // Reset tengah malam: status hari kemarin tidak berlaku lagi.
    if (_reminderState.dayKey != todayK) {
      _reminderState = ReminderDayState.empty(todayK);
    }

    final threshold = evaluateThreshold(
      used: _todayUsed,
      limit: _limit,
      fired80: _reminderState.fired80,
      fired100: _reminderState.fired100,
    );

    switch (threshold) {
      case ScreenTimeThreshold.reached100:
        await _service.postReminder(
          title: 'Batas waktu layar tercapai',
          message:
              'Kamu sudah mencapai batas waktu layar harian yang kamu tetapkan. '
              'Pertimbangkan untuk mengambil jeda.',
        );
        // Tandai keduanya agar 80% tak ikut terkirim bila terlewati sekaligus.
        _reminderState =
            _reminderState.copyWith(fired80: true, fired100: true);
        await _persistReminderState();
        break;
      case ScreenTimeThreshold.warn80:
        await _service.postReminder(
          title: 'Mendekati batas waktu layar',
          message:
              'Waktu layar kamu sudah mencapai 80% dari batas harian. Luangkan '
              'waktu untuk beristirahat jika memungkinkan.',
        );
        _reminderState = _reminderState.copyWith(fired80: true);
        await _persistReminderState();
        break;
      case ScreenTimeThreshold.none:
        break;
    }
  }

  @override
  void dispose() {
    if (_observeLifecycle) {
      WidgetsBinding.instance.removeObserver(this);
    }
    super.dispose();
  }
}
