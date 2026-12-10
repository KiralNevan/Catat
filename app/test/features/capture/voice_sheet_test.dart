import 'package:catat/features/capture/speech_service.dart';
import 'package:catat/features/capture/widgets/voice_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
  testWidgets('voice sheet menampilkan transkrip dan mengembalikan teks', (
    tester,
  ) async {
    final speech = FakeSpeechService(initialText: 'ojol 18 ribu');
    final container = ProviderContainer(
      overrides: [speechServiceProvider.overrideWithValue(speech)],
    );
    addTearDown(container.dispose);
    String? result;

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  result = await showModalBottomSheet<String>(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => const VoiceSheet(),
                  );
                },
                child: const Text('Buka mic'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka mic'));
    await tester.pumpAndSettle();

    expect(speech.startCalls, 1);
    expect(find.text('Mendengarkan…'), findsOneWidget);
    expect(find.text('ojol 18 ribu'), findsOneWidget);

    await tester.tap(find.text('Gunakan teks'));
    await tester.pumpAndSettle();

    expect(result, 'ojol 18 ribu');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets('voice sheet menampilkan error izin mikrofon', (tester) async {
    final speech = FakeSpeechService(permissionGranted: false);
    final container = ProviderContainer(
      overrides: [speechServiceProvider.overrideWithValue(speech)],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: Scaffold(body: VoiceSheet()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Izin mikrofon'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });
}
