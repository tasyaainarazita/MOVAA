import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'data/auth/auth_backend.dart';
import 'data/auth/auth_service.dart';
import 'data/auth/firebase_auth_service.dart';
import 'data/cloud/cloud_sync_service.dart';
import 'data/cloud/firebase_cloud_sync.dart';
import 'data/community/community_repository.dart';
import 'data/community/firebase_community_repository.dart';
import 'data/firebase/firebase_bootstrap.dart';
import 'data/local/journal_repository.dart';
import 'data/local/local_store.dart';
import 'state/auth_controller.dart';
import 'state/community_controller.dart';
import 'state/journal_controller.dart';
import 'state/monitor_controller.dart';
import 'state/screen_time_controller.dart';
import 'state/settings_controller.dart';
import 'state/sync_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final store = await LocalStore.create();
  final journalRepo = JournalRepository(store);

  // Coba aktifkan Firebase. Bila google-services.json belum ada atau init gagal,
  // aplikasi tetap berjalan memakai backend LOKAL (default, teruji) — tanpa
  // crash dan tanpa data palsu.
  final cloudReady = await MovaFirebase.tryInit();

  final AuthBackend authService =
      cloudReady ? FirebaseAuthService() : AuthService(store);
  final CloudBackend cloudService =
      cloudReady ? FirebaseCloudSync(store) : CloudSyncService(store);
  final CommunityBackend communityRepo =
      cloudReady ? FirebaseCommunityRepository() : const CommunityRepository();

  runApp(
    MultiProvider(
      providers: [
        Provider<LocalStore>.value(value: store),
        ChangeNotifierProvider(create: (_) => SettingsController(store)),
        ChangeNotifierProvider(create: (_) => ScreenTimeController(store: store)),
        ChangeNotifierProvider(create: (_) => AuthController(authService)),
        ChangeNotifierProvider(create: (_) => JournalController(journalRepo)),
        ChangeNotifierProvider(create: (_) => SyncController(cloudService)),
        ChangeNotifierProvider(
            create: (_) => CommunityController(communityRepo, store)),
        ChangeNotifierProvider(
          create: (ctx) => MonitorController(
            store: store,
            settings: ctx.read<SettingsController>(),
            journal: ctx.read<JournalController>(),
          ),
        ),
      ],
      child: const MovaApp(),
    ),
  );
}
