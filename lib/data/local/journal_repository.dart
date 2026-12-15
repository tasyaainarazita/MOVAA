import 'dart:convert';

import '../../core/journal/session_record.dart';
import 'local_store.dart';

/// Penyimpanan riwayat sesi monitoring di perangkat (local-first).
///
/// Cloud sync belum dikonfigurasi; data di sini adalah sumber kebenaran lokal
/// dan nantinya bisa diunggah saat backend tersedia.
class JournalRepository {
  JournalRepository(this._store);

  final LocalStore _store;

  List<SessionRecord> loadAll() {
    final raw = _store.journalJson;
    if (raw == null || raw.isEmpty) return <SessionRecord>[];
    try {
      final list = (jsonDecode(raw) as List)
          .map((e) => SessionRecord.fromJson(e as Map<String, dynamic>))
          .toList();
      list.sort((a, b) => b.startedAt.compareTo(a.startedAt));
      return list;
    } catch (_) {
      return <SessionRecord>[];
    }
  }

  Future<void> add(SessionRecord record) async {
    final all = loadAll()..insert(0, record);
    await _saveAll(all);
  }

  Future<void> delete(String id) async {
    final all = loadAll()..removeWhere((r) => r.id == id);
    await _saveAll(all);
  }

  Future<void> clear() async {
    await _store.setJournalJson('[]');
  }

  Future<void> _saveAll(List<SessionRecord> all) async {
    await _store.setJournalJson(
      jsonEncode(all.map((r) => r.toJson()).toList()),
    );
  }
}
