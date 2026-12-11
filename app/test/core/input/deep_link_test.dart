import 'package:catat/core/input/capture_intent.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('URI capture memetakan mode voice dan keyboard', () {
    expect(
      parseCaptureUri(Uri.parse('bilangaja://capture?mode=voice')),
      CaptureIntent.voice,
    );
    expect(
      parseCaptureUri(Uri.parse('bilangaja://capture')),
      CaptureIntent.keyboard,
    );
    expect(
      parseCaptureUri(Uri.parse('bilangaja://capture?mode=keyboard')),
      CaptureIntent.keyboard,
    );
  });

  test('URI tidak dikenal diabaikan', () {
    expect(parseCaptureUri(Uri.parse('bilangaja://login-callback')), isNull);
    expect(parseCaptureUri(Uri.parse('https://example.com')), isNull);
    expect(parseCaptureUri(Uri.parse('bilangaja://capture/extra')), isNull);
  });

  test('intent bisa di-set dan dibersihkan', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    container.read(captureIntentProvider.notifier).set(CaptureIntent.voice);
    expect(container.read(captureIntentProvider), CaptureIntent.voice);

    container.read(captureIntentProvider.notifier).clear();
    expect(container.read(captureIntentProvider), isNull);
  });
}
