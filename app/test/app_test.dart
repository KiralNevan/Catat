import 'package:catat/app.dart';
import 'package:catat/core/auth/auth_providers.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fakes.dart';

Widget _app() {
  return ProviderScope(
    overrides: [
      authServiceProvider.overrideWithValue(FakeAuthService()),
      profileRepositoryProvider.overrideWithValue(TestProfileRepository()),
      secureStoreProvider.overrideWithValue(InMemorySecureStore()),
    ],
    child: const CatatApp(),
  );
}

void main() {
  testWidgets('shell membuka tab catat dan ringkasan', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text('Halo!'), findsOneWidget);
    expect(find.text('Catat'), findsWidgets);

    await tester.tap(find.text('Ringkasan'));
    await tester.pumpAndSettle();

    expect(find.text('Ringkasan belum ada'), findsOneWidget);
  });

  testWidgets('tombol profil membuka pengaturan', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Profil'));
    await tester.pumpAndSettle();

    expect(find.text('Profil'), findsWidgets);
    expect(find.text('Kunci aplikasi'), findsOneWidget);
  });
}
