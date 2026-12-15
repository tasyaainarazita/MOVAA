import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mova/core/usage/screen_time_logic.dart';
import 'package:mova/core/usage/usage_stats_service.dart';
import 'package:mova/data/local/local_store.dart';
import 'package:mova/state/screen_time_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // ===========================================================================
  // Logika murni (tanpa perangkat)
  // ===========================================================================
  group('validateLimit (batas jam+menit)', () {
    test('input valid 3 jam 45 menit = 225 menit', () {
      final v = validateLimit(3, 45);
      expect(v.isValid, isTrue);
      expect(v.limit, const Duration(minutes: 225));
      expect(v.error, isNull);
    });

    test('total 0 ditolak', () {
      final v = validateLimit(0, 0);
      expect(v.isValid, isFalse);
      expect(v.error, isNotNull);
    });

    test('menit > 59 ditolak', () {
      expect(validateLimit(1, 60).isValid, isFalse);
      expect(validateLimit(2, 75).isValid, isFalse);
    });

    test('jam > 23 ditolak (tidak melebihi satu hari)', () {
      expect(validateLimit(24, 0).isValid, isFalse);
    });

    test('nilai negatif ditolak', () {
      expect(validateLimit(-1, 30).isValid, isFalse);
      expect(validateLimit(1, -5).isValid, isFalse);
    });

    test('hanya menit (0 jam 45 menit) valid', () {
      final v = validateLimit(0, 45);
      expect(v.isValid, isTrue);
      expect(v.limit, const Duration(minutes: 45));
    });
  });

  group('usageRatio & usagePercent', () {
    test('null bila batas belum ada / 0', () {
      expect(usageRatio(const Duration(hours: 1), null), isNull);
      expect(usagePercent(const Duration(hours: 1), null), isNull);
      expect(usageRatio(const Duration(hours: 1), Duration.zero), isNull);
    });

    test('persentase dibulatkan benar', () {
      expect(
          usagePercent(const Duration(minutes: 90), const Duration(hours: 2)),
          75);
      expect(
          usagePercent(const Duration(hours: 3), const Duration(hours: 2)),
          150);
      expect(
          usagePercent(const Duration(minutes: 96), const Duration(hours: 2)),
          80);
    });
  });

  group('evaluateThreshold (aturan reminder)', () {
    const limit = Duration(hours: 2); // 120 menit

    test('di bawah 80% -> none', () {
      final t = evaluateThreshold(
        used: const Duration(minutes: 90), // 75%
        limit: limit,
        fired80: false,
        fired100: false,
      );
      expect(t, ScreenTimeThreshold.none);
    });

    test('tepat 80% belum dikirim -> warn80', () {
      final t = evaluateThreshold(
        used: const Duration(minutes: 96), // 80%
        limit: limit,
        fired80: false,
        fired100: false,
      );
      expect(t, ScreenTimeThreshold.warn80);
    });

    test('80% sudah dikirim -> none', () {
      final t = evaluateThreshold(
        used: const Duration(minutes: 100),
        limit: limit,
        fired80: true,
        fired100: false,
      );
      expect(t, ScreenTimeThreshold.none);
    });

    test('>= 100% belum dikirim -> reached100', () {
      final t = evaluateThreshold(
        used: const Duration(minutes: 120),
        limit: limit,
        fired80: false,
        fired100: false,
      );
      expect(t, ScreenTimeThreshold.reached100);
    });

    test('langsung lewat 100% pada update pertama -> reached100 (bukan warn80)', () {
      // Data pertama sudah melewati kedua ambang: utamakan 100%.
      final t = evaluateThreshold(
        used: const Duration(minutes: 200),
        limit: limit,
        fired80: false,
        fired100: false,
      );
      expect(t, ScreenTimeThreshold.reached100);
    });

    test('100% sudah dikirim -> none', () {
      final t = evaluateThreshold(
        used: const Duration(minutes: 130),
        limit: limit,
        fired80: true,
        fired100: true,
      );
      expect(t, ScreenTimeThreshold.none);
    });

    test('batas null -> none', () {
      final t = evaluateThreshold(
        used: const Duration(hours: 5),
        limit: null,
        fired80: false,
        fired100: false,
      );
      expect(t, ScreenTimeThreshold.none);
    });
  });

  group('dayKey & parseDayKey', () {
    test('format yyyy-MM-dd dengan padding', () {
      expect(dayKey(DateTime(2026, 1, 5)), '2026-01-05');
      expect(dayKey(DateTime(2026, 11, 29, 23, 59)), '2026-11-29');
    });

    test('parse balik konsisten', () {
      final d = parseDayKey('2026-11-29');
      expect(d, DateTime(2026, 11, 29));
      expect(parseDayKey('bukan-tanggal'), isNull);
      expect(parseDayKey('2026-13-40'), isNull);
    });
  });

  group('mergeHistory', () {
    test('hari ini ditimpa; hari lampau ambil terbesar; hari lama dipertahankan',
        () {
      final stored = <String, Duration>{
        '2026-11-27': const Duration(hours: 2),
        '2026-11-28': const Duration(hours: 5), // lebih besar dari fresh
        '2026-11-29': const Duration(hours: 1), // today lama
      };
      final fresh = <String, Duration>{
        '2026-11-28': const Duration(hours: 3), // lebih kecil -> diabaikan
        '2026-11-29': const Duration(hours: 4), // today -> ditimpa
      };
      final merged = mergeHistory(stored, fresh, '2026-11-29');

      expect(merged['2026-11-27'], const Duration(hours: 2)); // tetap
      expect(merged['2026-11-28'], const Duration(hours: 5)); // max
      expect(merged['2026-11-29'], const Duration(hours: 4)); // today ditimpa
    });

    test('hari baru dari fresh ditambahkan', () {
      final merged = mergeHistory(
        <String, Duration>{},
        <String, Duration>{'2026-11-29': const Duration(minutes: 30)},
        '2026-11-29',
      );
      expect(merged['2026-11-29'], const Duration(minutes: 30));
    });
  });

  group('encode/decode & historyToList', () {
    test('round-trip JSON menjaga nilai', () {
      final history = <String, Duration>{
        '2026-11-28': const Duration(minutes: 125),
        '2026-11-29': const Duration(minutes: 60),
      };
      final decoded = decodeHistory(encodeHistory(history));
      expect(decoded['2026-11-28'], const Duration(minutes: 125));
      expect(decoded['2026-11-29'], const Duration(minutes: 60));
    });

    test('decode mengabaikan kunci/nilai rusak', () {
      final decoded = decodeHistory(<String, dynamic>{
        'rusak': 1000,
        '2026-11-29': 'bukan-angka',
        '2026-11-28': 3600000,
      });
      expect(decoded.length, 1);
      expect(decoded['2026-11-28'], const Duration(hours: 1));
    });

    test('historyToList terurut terbaru dulu + batas hari', () {
      final history = <String, Duration>{
        '2026-11-27': const Duration(hours: 1),
        '2026-11-29': const Duration(hours: 3),
        '2026-11-28': const Duration(hours: 2),
      };
      final list = historyToList(history, limitDays: 2);
      expect(list.length, 2);
      expect(list.first.key, '2026-11-29');
      expect(list[1].key, '2026-11-28');
    });
  });

  // ===========================================================================
  // Controller (channel native di-mock) + persistensi
  // ===========================================================================
  group('ScreenTimeController', () {
    const channel = MethodChannel('com.kelompok6.mova/usage_stats');
    late bool granted;
    late Map<String, int> byDay;
    late List<String> reminders;

    Future<LocalStore> freshStore() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      return LocalStore.create();
    }

    setUp(() {
      granted = true;
      byDay = <String, int>{};
      reminders = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
        switch (call.method) {
          case 'hasUsageAccess':
            return granted;
          case 'queryScreenTimeByDay':
            return byDay;
          case 'postReminder':
            reminders.add((call.arguments as Map)['title'] as String);
            return true;
          case 'openUsageAccessSettings':
            return true;
          default:
            return null;
        }
      });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    ScreenTimeController makeController(LocalStore store) => ScreenTimeController(
          store: store,
          service: UsageStatsService(channel: channel),
          observeLifecycle: false,
          autoRefresh: false,
        );

    test('refresh mengisi waktu hari ini & menyimpan riwayat', () async {
      final store = await freshStore();
      final todayK = dayKey(DateTime.now());
      byDay = <String, int>{todayK: 2 * 3600 * 1000}; // 2 jam

      final c = makeController(store);
      await c.refresh();

      expect(c.permissionGranted, isTrue);
      expect(c.todayUsed, const Duration(hours: 2));
      // Riwayat tersimpan ke store.
      expect(store.screenTimeHistoryJson, isNotNull);
      expect(c.history().first.total, const Duration(hours: 2));
    });

    test('izin belum diberikan: tidak menampilkan angka nol sebagai data', () async {
      final store = await freshStore();
      granted = false;
      byDay = <String, int>{dayKey(DateTime.now()): 999};

      final c = makeController(store);
      await c.refresh();

      expect(c.permissionGranted, isFalse);
      expect(c.permissionChecked, isTrue);
      expect(c.todayUsed, Duration.zero); // tidak membaca data tanpa izin
      expect(c.hasHistory, isFalse);
    });

    test('setLimit memvalidasi dan menyimpan', () async {
      final store = await freshStore();
      final c = makeController(store);

      final err = await c.setLimit(25, 0); // invalid
      expect(err, isNotNull);
      expect(c.hasLimit, isFalse);

      final ok = await c.setLimit(3, 30);
      expect(ok, isNull);
      expect(c.dailyLimit, const Duration(minutes: 210));
      expect(store.screenTimeLimitMinutes, 210);

      // Persist antar instance.
      final c2 = makeController(store);
      expect(c2.dailyLimit, const Duration(minutes: 210));
    });

    test('clearLimit menghapus batas, pencatatan tetap jalan', () async {
      final store = await freshStore();
      final c = makeController(store);
      await c.setLimit(2, 0);
      expect(c.hasLimit, isTrue);

      await c.clearLimit();
      expect(c.hasLimit, isFalse);
      expect(store.screenTimeLimitMinutes, isNull);
    });

    test('reminder 80% dikirim sekali per hari', () async {
      final store = await freshStore();
      final todayK = dayKey(DateTime.now());
      final c = makeController(store);
      await c.setLimit(2, 0); // 120 menit

      // 80% = 96 menit.
      byDay = <String, int>{todayK: 96 * 60 * 1000};
      await c.refresh();
      expect(reminders.where((t) => t.contains('Mendekati')).length, 1);

      // Refresh lagi (masih 80-an%): tidak dikirim ulang.
      byDay = <String, int>{todayK: 100 * 60 * 1000};
      await c.refresh();
      expect(reminders.where((t) => t.contains('Mendekati')).length, 1);
    });

    test('langsung lewat 100%: hanya kirim notifikasi 100% (bukan dua)', () async {
      final store = await freshStore();
      final todayK = dayKey(DateTime.now());
      final c = makeController(store);
      await c.setLimit(2, 0);

      byDay = <String, int>{todayK: 200 * 60 * 1000}; // 167%
      await c.refresh();

      expect(reminders.where((t) => t.contains('tercapai')).length, 1);
      expect(reminders.where((t) => t.contains('Mendekati')).length, 0);
    });

    test('pengingat nonaktif: tidak mengirim notifikasi, pencatatan tetap', () async {
      final store = await freshStore();
      final todayK = dayKey(DateTime.now());
      final c = makeController(store);
      await c.setReminderEnabled(false);
      await c.setLimit(2, 0);

      byDay = <String, int>{todayK: 200 * 60 * 1000};
      await c.refresh();

      expect(reminders, isEmpty);
      expect(c.todayUsed, const Duration(minutes: 200)); // tetap tercatat
    });
  });
}
