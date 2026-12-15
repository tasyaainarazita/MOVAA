import 'package:flutter_test/flutter_test.dart';
import 'package:mova/core/mova_core.dart';
import 'package:mova/core/journal/session_record.dart';
import 'package:mova/data/auth/auth_service.dart';
import 'package:mova/data/community/community_repository.dart';
import 'package:mova/data/local/journal_repository.dart';
import 'package:mova/data/local/local_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<LocalStore> freshStore() async {
    SharedPreferences.setMockInitialValues({});
    return LocalStore.create();
  }

  group('SessionRecord (Tasya — Journal)', () {
    test('fromStats + JSON round-trip menjaga nilai', () {
      const stats = PostureSessionStats(
        activeDuration: Duration(seconds: 100),
        goodDuration: Duration(seconds: 80),
        badDuration: Duration(seconds: 20),
        correctionCount: 2,
      );
      final rec = SessionRecord.fromStats(
        startedAt: DateTime(2026, 11, 17, 10),
        endedAt: DateTime(2026, 11, 17, 10, 2),
        stats: stats,
        orientation: ScreenOrientation.portrait,
      );
      expect(rec.positionScore, closeTo(80, 0.1));
      expect(rec.correctionCount, 2);

      final restored = SessionRecord.fromJson(rec.toJson());
      expect(restored.positionScore, rec.positionScore);
      expect(restored.orientation, ScreenOrientation.portrait);
      expect(restored.activeMs, 100000);
    });
  });

  group('JournalRepository', () {
    test('add, load (terurut terbaru dulu), dan clear', () async {
      final store = await freshStore();
      final repo = JournalRepository(store);
      expect(repo.loadAll(), isEmpty);

      SessionRecord mk(DateTime t, double score) => SessionRecord.fromStats(
            startedAt: t,
            endedAt: t.add(const Duration(minutes: 1)),
            stats: PostureSessionStats(
              activeDuration: const Duration(seconds: 60),
              goodDuration: Duration(milliseconds: (600 * score).round()),
            ),
            orientation: ScreenOrientation.portrait,
          );

      await repo.add(mk(DateTime(2026, 11, 10), 50));
      await repo.add(mk(DateTime(2026, 11, 17), 90));

      final all = repo.loadAll();
      expect(all.length, 2);
      expect(all.first.startedAt.day, 17); // terbaru dulu

      await repo.clear();
      expect(repo.loadAll(), isEmpty);
    });
  });

  group('AuthService (local-only)', () {
    test('signup, login benar/salah, email unik, dan reset lokal', () async {
      final store = await freshStore();
      final auth = AuthService(store);

      final a = await auth.signUp(
          email: 'Tasya@Mail.com', password: 'secret1', nickname: 'Tasya');
      expect(a.ok, isTrue);
      expect(auth.isLoggedIn, isTrue);
      expect(auth.currentUser!.email, 'tasya@mail.com'); // dinormalisasi

      // email duplikat ditolak
      final dup = await auth.signUp(
          email: 'tasya@mail.com', password: 'other1', nickname: 'x');
      expect(dup.ok, isFalse);

      await auth.logOut();
      expect(auth.isLoggedIn, isFalse);

      final wrong = await auth.logIn(email: 'tasya@mail.com', password: 'nope');
      expect(wrong.ok, isFalse);

      final ok = await auth.logIn(email: 'tasya@mail.com', password: 'secret1');
      expect(ok.ok, isTrue);

      // password tidak disimpan plaintext
      expect(store.usersJson, isNot(contains('secret1')));

      // reset lokal
      final reset = await auth.resetPasswordLocal(
          email: 'tasya@mail.com', newPassword: 'brandnew1');
      expect(reset, isTrue);
      await auth.logOut();
      expect(
          (await auth.logIn(email: 'tasya@mail.com', password: 'brandnew1')).ok,
          isTrue);
    });
  });

  group('CommunityRepository (konsistensi lokal)', () {
    test('menghitung consistency dari sesi, bukan durasi terpanjang', () {
      const repo = CommunityRepository();
      expect(repo.isBackendAvailable, isFalse);
      expect(repo.computeLocalStats(const []).consistencyScore, 0);

      final now = DateTime.now();
      final sessions = [
        SessionRecord.fromStats(
          startedAt: now,
          endedAt: now.add(const Duration(minutes: 1)),
          stats: const PostureSessionStats(
            activeDuration: Duration(seconds: 60),
            goodDuration: Duration(seconds: 54),
          ),
          orientation: ScreenOrientation.portrait,
        ),
      ];
      final stats = repo.computeLocalStats(sessions);
      expect(stats.totalSessions, 1);
      expect(stats.consistencyScore, greaterThan(0));
      expect(stats.consistencyScore, lessThanOrEqualTo(100));
    });
  });
}
