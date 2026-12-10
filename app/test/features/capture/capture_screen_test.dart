import 'package:catat/core/auth/llm_consent.dart';
import 'package:catat/core/auth/llm_consent_provider.dart';
import 'package:catat/core/db/app_database.dart';
import 'package:catat/core/input/capture_intent.dart';
import 'package:catat/core/sync/sync_providers.dart';
import 'package:catat/features/capture/capture_screen.dart';
import 'package:catat/features/capture/speech_service.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

import '../../helpers/fakes.dart';

void main() {
  testWidgets('capture menampilkan kartu setelah simpan', (tester) async {
    final now = DateTime.utc(2026, 12, 9, 12);
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(database),
          connectivityProvider.overrideWithValue(FakeConnectivity()),
          uuidProvider.overrideWithValue(const Uuid()),
          clockProvider.overrideWithValue(() => now),
          llmConsentProvider.overrideWithValue(LlmConsent.granted),
        ],
        child: const MaterialApp(home: Scaffold(body: CaptureScreen())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Masih adem, belum ada catatan'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'makan siang 25rb');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('-Rp25.000'), findsWidgets);
    expect(find.text('Perlu dicek'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets('mic langsung menyimpan transkrip tanpa tekan Simpan lagi', (
    tester,
  ) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    final speech = FakeSpeechService(initialText: 'ojol 18 ribu');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(database),
          connectivityProvider.overrideWithValue(FakeConnectivity()),
          speechServiceProvider.overrideWithValue(speech),
          llmConsentProvider.overrideWithValue(LlmConsent.granted),
        ],
        child: const MaterialApp(home: Scaffold(body: CaptureScreen())),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Bilang pakai suara'));
    await tester.pumpAndSettle();

    expect(find.text('Mendengarkan…'), findsOneWidget);
    expect(find.text('ojol 18 ribu'), findsWidgets);

    await tester.tap(find.widgetWithText(FilledButton, 'Simpan').last);
    await tester.pumpAndSettle();

    expect(find.text('-Rp18.000'), findsWidgets);
    expect(find.text('Masih adem, belum ada catatan'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets('trigger suara ganda hanya membuka satu sheet', (tester) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    final speech = FakeSpeechService();
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(database),
        connectivityProvider.overrideWithValue(FakeConnectivity()),
        speechServiceProvider.overrideWithValue(speech),
        llmConsentProvider.overrideWithValue(LlmConsent.granted),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: Scaffold(body: CaptureScreen())),
      ),
    );
    await tester.pumpAndSettle();

    container.read(captureIntentProvider.notifier).set(CaptureIntent.voice);
    await tester.pumpAndSettle();
    expect(find.text('Bilang pakai suara'), findsOneWidget);

    container.read(captureIntentProvider.notifier).set(CaptureIntent.voice);
    await tester.pumpAndSettle();
    expect(find.text('Bilang pakai suara'), findsOneWidget);
    expect(speech.startCalls, 1);

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets('capture menolak input kosong', (tester) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(database),
          connectivityProvider.overrideWithValue(FakeConnectivity()),
          llmConsentProvider.overrideWithValue(LlmConsent.granted),
        ],
        child: const MaterialApp(home: Scaffold(body: CaptureScreen())),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Simpan'));
    await tester.pump();

    expect(find.text('Tulis dulu catatannya.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });
}
