import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;

import '../../core/journal/session_record.dart';
import 'community_repository.dart';

/// Community/Leaderboard berbasis Firestore. Peringkat berdasarkan KONSISTENSI
/// kebiasaan sehat (`consistencyScore`), bukan durasi screen-time terpanjang.
///
/// Hanya menampilkan nickname + skor (data yang diunggah bersifat opt-in lewat
/// cloud sync). Statistik lokal tetap dihitung dari Journal perangkat.
///
/// Belum diuji terhadap proyek Firebase nyata pada sesi pembuatan.
class FirebaseCommunityRepository implements CommunityBackend {
  FirebaseCommunityRepository({
    FirebaseFirestore? firestore,
    fb.FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? fb.FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final fb.FirebaseAuth _auth;

  @override
  bool get isBackendAvailable => true;

  @override
  Future<List<LeaderboardEntry>> fetchLeaderboard(
    LeaderboardPeriod period,
  ) async {
    // Catatan: filter per-periode (weekly/monthly) memerlukan field waktu +
    // index di Firestore; untuk sekarang menampilkan peringkat keseluruhan.
    final uid = _auth.currentUser?.uid;
    final snap = await _firestore
        .collection('leaderboard')
        .orderBy('consistencyScore', descending: true)
        .limit(50)
        .get();

    var rank = 0;
    return snap.docs.map((d) {
      rank++;
      final data = d.data();
      return LeaderboardEntry(
        rank: rank,
        nickname: (data['nickname'] as String?) ?? 'Anon',
        consistencyScore: (data['consistencyScore'] as num?)?.toInt() ?? 0,
        isCurrentUser: d.id == uid,
      );
    }).toList();
  }

  @override
  LocalHabitStats computeLocalStats(List<SessionRecord> sessions) =>
      const CommunityRepository().computeLocalStats(sessions);
}
