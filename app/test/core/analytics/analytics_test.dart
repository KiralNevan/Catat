import 'package:catat/core/analytics/analytics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('sanitizer membuang data sensitif dan string panjang', () async {
    final recorder = _RecordingAnalytics();
    final analytics = SanitizedAnalytics(recorder);

    await analytics.capture(
      'capture_saved',
      properties: {
        'text': 'makan siang 25rb',
        'note': 'nasi goreng',
        'amount': 25000,
        'email': 'a@b.com',
        'category': 'Makanan',
        'source': 'text',
        'duration_ms': 1200,
        'long_value': 'x' * 81,
        'nullable': null,
      },
    );

    expect(recorder.properties, {
      'source': 'text',
      'duration_ms': 1200,
    });
  });
}

class _RecordingAnalytics implements Analytics {
  Map<String, Object?> properties = {};

  @override
  Future<void> init() async {}

  @override
  Future<void> capture(
    String event, {
    Map<String, Object?> properties = const {},
  }) async {
    this.properties = properties;
  }
}
