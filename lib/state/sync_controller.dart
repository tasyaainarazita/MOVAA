import 'package:flutter/foundation.dart';

import '../data/cloud/cloud_sync_service.dart';

/// State untuk layar Cloud Sync & Backup. Tidak memalsukan sukses sync.
class SyncController extends ChangeNotifier {
  SyncController(this._service);

  final CloudBackend _service;
  bool _busy = false;

  bool get busy => _busy;
  bool get isConfigured => _service.isConfigured;
  List<String> get backedUpItems => _service.backedUpItems;
  SyncStatus get status => _service.status;

  Future<void> retrySync() async {
    _busy = true;
    notifyListeners();
    await _service.sync();
    _busy = false;
    notifyListeners();
  }
}
