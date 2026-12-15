import 'package:flutter/foundation.dart';

import '../core/journal/session_record.dart';
import '../data/local/journal_repository.dart';

/// State riwayat sesi (Journal).
class JournalController extends ChangeNotifier {
  JournalController(this._repo) {
    _sessions = _repo.loadAll();
  }

  final JournalRepository _repo;
  List<SessionRecord> _sessions = const [];

  List<SessionRecord> get sessions => _sessions;
  bool get isEmpty => _sessions.isEmpty;

  Future<void> add(SessionRecord record) async {
    await _repo.add(record);
    _sessions = _repo.loadAll();
    notifyListeners();
  }

  Future<void> delete(String id) async {
    await _repo.delete(id);
    _sessions = _repo.loadAll();
    notifyListeners();
  }

  Future<void> clearAll() async {
    await _repo.clear();
    _sessions = const [];
    notifyListeners();
  }

  // --- ringkasan agregat untuk Home/Journal ---------------------------------
  int get totalSessions => _sessions.length;

  double get avgScore {
    if (_sessions.isEmpty) return 0;
    return _sessions.map((s) => s.positionScore).reduce((a, b) => a + b) /
        _sessions.length;
  }

  Duration get totalActive => Duration(
      milliseconds: _sessions.fold<int>(0, (sum, s) => sum + s.activeMs));

  /// Rata-rata score per hari (7 hari terakhir), untuk chart mingguan.
  /// Mengembalikan map tanggal(00:00) -> avg score. Hanya hari dengan data.
  Map<DateTime, double> weeklyScores() {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day)
        .subtract(const Duration(days: 6));
    final buckets = <DateTime, List<double>>{};
    for (final s in _sessions) {
      final day = DateTime(s.startedAt.year, s.startedAt.month, s.startedAt.day);
      if (day.isBefore(start)) continue;
      buckets.putIfAbsent(day, () => []).add(s.positionScore);
    }
    return buckets.map((k, v) =>
        MapEntry(k, v.reduce((a, b) => a + b) / v.length));
  }
}
