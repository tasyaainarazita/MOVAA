import 'package:flutter/foundation.dart';

import '../core/journal/session_record.dart';
import '../data/community/community_repository.dart';
import '../data/local/local_store.dart';

/// State Community/Leaderboard. Partisipasi opt-in; tanpa ranking palsu.
class CommunityController extends ChangeNotifier {
  CommunityController(this._repo, this._store)
      : _optedIn = _store.communityOptIn;

  final CommunityBackend _repo;
  final LocalStore _store;
  bool _optedIn;

  bool get isBackendAvailable => _repo.isBackendAvailable;
  bool get optedIn => _optedIn;

  Future<void> setOptIn(bool v) async {
    _optedIn = v;
    await _store.setCommunityOptIn(v);
    notifyListeners();
  }

  LocalHabitStats localStats(List<SessionRecord> sessions) =>
      _repo.computeLocalStats(sessions);

  Future<List<LeaderboardEntry>> leaderboard(LeaderboardPeriod period) =>
      _repo.fetchLeaderboard(period);
}
