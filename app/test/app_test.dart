import 'package:catat/app.dart';
import 'package:catat/core/auth/auth_providers.dart';
import 'package:catat/core/db/app_database.dart';
import 'package:catat/core/sync/sync_providers.dart';
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tz;

import 'helpers/fakes.dart';

Widget _app(AppDatabase database) {
  return ProviderScope(
    overrides: [
      authServiceProvider.overrideWithValue(FakeAuthService()),
      profileRepositoryProvider.overrideWithValue(TestProfileRepository()),
      secureStoreProvider.overrideWithValue(InMemorySecureStore()),
      databaseProvider.overrideWithValue(database),
      connectivityProvider.overrideWithValue(FakeConnectivity()),
    ],
    child: const CatatApp(),
  );
}

void main() {
  setUpAll(tz.initializeTimeZones);

  testWidgets('shell membuka tab catat dan ringkasan', (tester) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    await tester.pumpWidget(_app(database));
    await tester.pumpAndSettle();

    expect(find.text('Masih adem, belum ada catatan'), findsOneWidget);
    expect(find.text('Bilang'), findsWidgets);

    await tester.tap(find.text('Ringkasan').last);
    await tester.pumpAndSettle();

    expect(find.text('Bulan ini masih lengang'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets('tombol profil membuka pengaturan', (tester) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    await tester.pumpWidget(_app(database));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Profil'));
    await tester.pumpAndSettle();

    expect(find.text('Profil'), findsWidgets);
    await tester.scrollUntilVisible(find.text('Kunci aplikasi'), 300);
    expect(find.text('Kunci aplikasi'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });
}
