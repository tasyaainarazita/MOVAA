import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mova/data/auth/auth_service.dart';
import 'package:mova/data/cloud/cloud_sync_service.dart';
import 'package:mova/data/local/journal_repository.dart';
import 'package:mova/data/local/local_store.dart';
import 'package:mova/state/auth_controller.dart';
import 'package:mova/state/journal_controller.dart';
import 'package:mova/state/sync_controller.dart';
import 'package:mova/ui/screens/tabs/profile_screen.dart';
import 'package:mova/ui/theme/mova_theme.dart';

/// Regresi: Profil TIDAK boleh blank. Memakai MovaTheme.light yang asli karena
/// bug blank berasal dari interaksi tema (minimumSize full-width) dengan tombol
/// "Edit" di dalam Row.
Future<Widget> _buildProfile() async {
  SharedPreferences.setMockInitialValues({});
  final store = await LocalStore.create();
  return MaterialApp(
    theme: MovaTheme.light,
    home: MultiProvider(
      providers: [
        Provider<LocalStore>.value(value: store),
        ChangeNotifierProvider(create: (_) => AuthController(AuthService(store))),
        ChangeNotifierProvider(
            create: (_) => JournalController(JournalRepository(store))),
        ChangeNotifierProvider(
            create: (_) => SyncController(CloudSyncService(store))),
      ],
      child: const ProfileScreen(),
    ),
  );
}

void main() {
  testWidgets('Profil ter-render penuh (tidak blank)', (tester) async {
    // Layar tinggi supaya seluruh isi ListView (termasuk tombol paling bawah)
    // ikut dibangun dan bisa diperiksa.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(await _buildProfile());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Profil'), findsOneWidget);
    expect(find.text('Pengguna MOVA'), findsOneWidget);
    expect(find.text('Pencapaian'), findsOneWidget);
    expect(find.text('Pengaturan'), findsOneWidget);
    expect(find.text('Komunitas & Peringkat'), findsOneWidget);
    expect(find.text('Keluar akun'), findsOneWidget);
  });
}
