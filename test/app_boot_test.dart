import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mova/app.dart';
import 'package:mova/data/auth/auth_service.dart';
import 'package:mova/data/cloud/cloud_sync_service.dart';
import 'package:mova/data/community/community_repository.dart';
import 'package:mova/data/local/journal_repository.dart';
import 'package:mova/data/local/local_store.dart';
import 'package:mova/state/auth_controller.dart';
import 'package:mova/state/community_controller.dart';
import 'package:mova/state/journal_controller.dart';
import 'package:mova/state/monitor_controller.dart';
import 'package:mova/state/settings_controller.dart';
import 'package:mova/state/sync_controller.dart';

Future<Widget> _buildApp() async {
  SharedPreferences.setMockInitialValues({});
  final store = await LocalStore.create();
  final auth = AuthService(store);
  final journalRepo = JournalRepository(store);
  final cloud = CloudSyncService(store);
  const community = CommunityRepository();

  return MultiProvider(
    providers: [
      Provider<LocalStore>.value(value: store),
      ChangeNotifierProvider(create: (_) => SettingsController(store)),
      ChangeNotifierProvider(create: (_) => AuthController(auth)),
      ChangeNotifierProvider(create: (_) => JournalController(journalRepo)),
      ChangeNotifierProvider(create: (_) => SyncController(cloud)),
      ChangeNotifierProvider(create: (_) => CommunityController(community, store)),
      ChangeNotifierProvider(
        create: (ctx) => MonitorController(
          store: store,
          settings: ctx.read<SettingsController>(),
          journal: ctx.read<JournalController>(),
        ),
      ),
    ],
    child: const MovaApp(),
  );
}

void main() {
  testWidgets('MovaApp boots to splash and routes onward', (tester) async {
    await tester.pumpWidget(await _buildApp());

    // Frame pertama: Splash.
    await tester.pump();
    expect(find.text('Kebiasaan perangkat yang lebih sadar'), findsOneWidget);

    // Lewati delay splash -> onboarding (onboarding belum pernah dilihat).
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpAndSettle();
    expect(find.text('Lewati'), findsOneWidget);
    expect(find.text('Pahami kebiasaan perangkatmu'), findsOneWidget);
  });
}
