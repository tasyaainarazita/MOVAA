import 'package:shared_preferences/shared_preferences.dart';

/// Pembungkus tipis di atas [SharedPreferences].
///
/// Satu-satunya tempat key string penyimpanan lokal didefinisikan, supaya
/// seluruh controller memakai sumber yang sama. Dimuat sekali di `main()`
/// sebelum `runApp`, sehingga getter bersifat sinkron.
class LocalStore {
  LocalStore(this._prefs);

  final SharedPreferences _prefs;

  static Future<LocalStore> create() async {
    final prefs = await SharedPreferences.getInstance();
    return LocalStore(prefs);
  }

  // --- keys ------------------------------------------------------------------
  static const _kOnboardingSeen = 'onboarding_seen';
  static const _kHaptic = 'pref_haptic_enabled';
  static const _kBackground = 'pref_background_enabled';
  static const _kAutoRecal = 'pref_auto_recal_landscape';
  static const _kBreakMinutes = 'pref_break_reminder_minutes';
  static const _kNotifAsked = 'pref_notif_permission_asked';
  static const _kBaselineStore = 'baseline_store_json';
  static const _kJournal = 'journal_sessions_json';
  static const _kUsers = 'auth_users_json';
  static const _kCurrentUser = 'auth_current_email';
  static const _kCommunityOptIn = 'community_opt_in';
  static const _kLastSyncAt = 'cloud_last_sync_at';

  // --- generic ---------------------------------------------------------------
  String? getString(String key) => _prefs.getString(key);
  Future<void> setString(String key, String value) =>
      _prefs.setString(key, value);
  Future<void> remove(String key) => _prefs.remove(key);

  // --- onboarding ------------------------------------------------------------
  bool get onboardingSeen => _prefs.getBool(_kOnboardingSeen) ?? false;
  Future<void> setOnboardingSeen(bool v) => _prefs.setBool(_kOnboardingSeen, v);

  // --- settings --------------------------------------------------------------
  bool get hapticEnabled => _prefs.getBool(_kHaptic) ?? true;
  Future<void> setHaptic(bool v) => _prefs.setBool(_kHaptic, v);

  /// Suara peringatan — default NONAKTIF (sesuai revisi V4).
  bool get soundEnabled => _prefs.getBool('pref_sound_enabled') ?? false;
  Future<void> setSound(bool v) => _prefs.setBool('pref_sound_enabled', v);

  bool get backgroundEnabled => _prefs.getBool(_kBackground) ?? false;
  Future<void> setBackground(bool v) => _prefs.setBool(_kBackground, v);

  bool get autoRecalLandscape => _prefs.getBool(_kAutoRecal) ?? true;
  Future<void> setAutoRecal(bool v) => _prefs.setBool(_kAutoRecal, v);

  int get breakReminderMinutes => _prefs.getInt(_kBreakMinutes) ?? 30;
  Future<void> setBreakReminderMinutes(int v) =>
      _prefs.setInt(_kBreakMinutes, v);

  bool get notifPermissionAsked => _prefs.getBool(_kNotifAsked) ?? false;
  Future<void> setNotifPermissionAsked(bool v) =>
      _prefs.setBool(_kNotifAsked, v);

  // --- baseline (per device) -------------------------------------------------
  String? get baselineStoreJson => _prefs.getString(_kBaselineStore);
  Future<void> setBaselineStoreJson(String json) =>
      _prefs.setString(_kBaselineStore, json);
  Future<void> clearBaselineStore() => _prefs.remove(_kBaselineStore);

  // --- journal ---------------------------------------------------------------
  String? get journalJson => _prefs.getString(_kJournal);
  Future<void> setJournalJson(String json) => _prefs.setString(_kJournal, json);

  // --- auth (LOKAL, bukan cloud) ---------------------------------------------
  String? get usersJson => _prefs.getString(_kUsers);
  Future<void> setUsersJson(String json) => _prefs.setString(_kUsers, json);
  String? get currentUserEmail => _prefs.getString(_kCurrentUser);
  Future<void> setCurrentUserEmail(String? email) async {
    if (email == null) {
      await _prefs.remove(_kCurrentUser);
    } else {
      await _prefs.setString(_kCurrentUser, email);
    }
  }

  // --- community -------------------------------------------------------------
  bool get communityOptIn => _prefs.getBool(_kCommunityOptIn) ?? false;
  Future<void> setCommunityOptIn(bool v) =>
      _prefs.setBool(_kCommunityOptIn, v);

  // --- cloud -----------------------------------------------------------------
  DateTime? get lastSyncAt {
    final s = _prefs.getString(_kLastSyncAt);
    return s == null ? null : DateTime.tryParse(s);
  }

  Future<void> setLastSyncAt(DateTime? t) async {
    if (t == null) {
      await _prefs.remove(_kLastSyncAt);
    } else {
      await _prefs.setString(_kLastSyncAt, t.toIso8601String());
    }
  }

  // --- sesi monitoring (bertahan setelah swipe Recent Apps) ------------------
  static const _kMonitoringActive = 'monitoring_active';
  static const _kSessionStartedAt = 'session_started_at';

  /// True bila ada sesi monitoring yang ditandai aktif (dipakai untuk
  /// menyinkronkan ulang status saat app dibuka kembali).
  bool get monitoringActive => _prefs.getBool(_kMonitoringActive) ?? false;
  Future<void> setMonitoringActive(bool v) =>
      _prefs.setBool(_kMonitoringActive, v);

  DateTime? get sessionStartedAt {
    final s = _prefs.getString(_kSessionStartedAt);
    return s == null ? null : DateTime.tryParse(s);
  }

  Future<void> setSessionStartedAt(DateTime? t) async {
    if (t == null) {
      await _prefs.remove(_kSessionStartedAt);
    } else {
      await _prefs.setString(_kSessionStartedAt, t.toIso8601String());
    }
  }

  // --- screen time (waktu layar) ---------------------------------------------
  // Independen dari pemantauan postur.
  static const _kScreenLimitMinutes = 'screen_time_limit_minutes';
  static const _kScreenReminderEnabled = 'screen_time_reminder_enabled';
  static const _kScreenHistory = 'screen_time_history_json';
  static const _kScreenReminderState = 'screen_time_reminder_state_json';

  /// Batas waktu layar harian dalam menit, atau null bila belum diatur.
  int? get screenTimeLimitMinutes {
    final v = _prefs.getInt(_kScreenLimitMinutes);
    return (v == null || v <= 0) ? null : v;
  }

  Future<void> setScreenTimeLimitMinutes(int minutes) =>
      _prefs.setInt(_kScreenLimitMinutes, minutes);

  Future<void> clearScreenTimeLimit() => _prefs.remove(_kScreenLimitMinutes);

  /// Pengingat waktu layar aktif. Default: aktif (true) — menonaktifkannya tidak
  /// menghentikan pencatatan screen time.
  bool get screenTimeReminderEnabled =>
      _prefs.getBool(_kScreenReminderEnabled) ?? true;

  Future<void> setScreenTimeReminderEnabled(bool v) =>
      _prefs.setBool(_kScreenReminderEnabled, v);

  /// Riwayat harian: JSON map `{ 'yyyy-MM-dd': millis }`.
  String? get screenTimeHistoryJson => _prefs.getString(_kScreenHistory);
  Future<void> setScreenTimeHistoryJson(String json) =>
      _prefs.setString(_kScreenHistory, json);

  /// Status ambang reminder hari ini (sekali per hari).
  String? get screenTimeReminderStateJson =>
      _prefs.getString(_kScreenReminderState);
  Future<void> setScreenTimeReminderStateJson(String json) =>
      _prefs.setString(_kScreenReminderState, json);
}
