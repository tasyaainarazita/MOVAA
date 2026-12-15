import 'package:flutter/foundation.dart';

import '../data/local/local_store.dart';

/// Preferensi aplikasi yang bisa diubah dari layar Settings.
class SettingsController extends ChangeNotifier {
  SettingsController(this._store)
      : _haptic = _store.hapticEnabled,
        _sound = _store.soundEnabled,
        _background = _store.backgroundEnabled,
        _autoRecal = _store.autoRecalLandscape,
        _breakMinutes = _store.breakReminderMinutes;

  final LocalStore _store;

  bool _haptic;
  bool _sound;
  bool _background;
  bool _autoRecal;
  int _breakMinutes;

  bool get hapticEnabled => _haptic;
  bool get soundEnabled => _sound;
  bool get backgroundEnabled => _background;
  bool get autoRecalLandscape => _autoRecal;
  int get breakReminderMinutes => _breakMinutes;

  static const breakOptions = <int>[20, 30, 45, 60];

  Future<void> setHaptic(bool v) async {
    _haptic = v;
    await _store.setHaptic(v);
    notifyListeners();
  }

  Future<void> setSound(bool v) async {
    _sound = v;
    await _store.setSound(v);
    notifyListeners();
  }

  Future<void> setBackground(bool v) async {
    _background = v;
    await _store.setBackground(v);
    notifyListeners();
  }

  Future<void> setAutoRecal(bool v) async {
    _autoRecal = v;
    await _store.setAutoRecal(v);
    notifyListeners();
  }

  Future<void> setBreakReminderMinutes(int v) async {
    _breakMinutes = v;
    await _store.setBreakReminderMinutes(v);
    notifyListeners();
  }
}
