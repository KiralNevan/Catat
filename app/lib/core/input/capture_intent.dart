import 'package:flutter_riverpod/flutter_riverpod.dart';

enum CaptureIntent { voice, keyboard }

CaptureIntent? parseCaptureUri(Uri uri) {
  if (uri.scheme.toLowerCase() != 'bilangaja') return null;
  if (uri.host.toLowerCase() != 'capture') return null;
  if (uri.path.isNotEmpty && uri.path != '/') return null;
  final mode = uri.queryParameters['mode']?.toLowerCase();
  return mode == 'voice' ? CaptureIntent.voice : CaptureIntent.keyboard;
}

class CaptureIntentController extends Notifier<CaptureIntent?> {
  @override
  CaptureIntent? build() => null;

  void set(CaptureIntent intent) => state = intent;

  void clear() => state = null;
}

final captureIntentProvider =
    NotifierProvider<CaptureIntentController, CaptureIntent?>(
      CaptureIntentController.new,
    );
