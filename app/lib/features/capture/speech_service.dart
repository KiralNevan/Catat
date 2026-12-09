import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_to_text.dart';

class SpeechPermissionDenied implements Exception {
  const SpeechPermissionDenied();
}

class SpeechUnavailable implements Exception {
  const SpeechUnavailable(this.message);

  final String message;
}

abstract class SpeechService {
  Future<bool> initialize();

  Future<void> start({
    required void Function(String partial) onPartial,
    void Function(String message)? onError,
    void Function(double level)? onLevel,
  });

  Future<String> stop();

  Future<void> cancel();
}

class SpeechToTextService implements SpeechService {
  SpeechToTextService({SpeechToText? speech}) : _speech = speech ?? SpeechToText();

  final SpeechToText _speech;
  bool _initialized = false;
  String _lastText = '';
  Completer<String>? _finalCompleter;
  void Function(String message)? _errorHandler;

  @override
  Future<bool> initialize() async {
    if (_initialized) return true;
    _initialized = await _speech.initialize(
      onError: (error) {
        _errorHandler?.call(error.errorMsg);
        if (!(_finalCompleter?.isCompleted ?? true)) {
          _finalCompleter?.complete(_lastText);
        }
      },
      finalTimeout: const Duration(seconds: 2),
    );
    return _initialized;
  }

  @override
  Future<void> start({
    required void Function(String partial) onPartial,
    void Function(String message)? onError,
    void Function(double level)? onLevel,
  }) async {
    if (!await initialize()) {
      throw const SpeechPermissionDenied();
    }

    _errorHandler = onError;
    _lastText = '';
    _finalCompleter = Completer<String>();
    await _speech.listen(
      onResult: (result) {
        _lastText = result.recognizedWords;
        onPartial(_lastText);
        if (result.finalResult && !(_finalCompleter?.isCompleted ?? true)) {
          _finalCompleter?.complete(_lastText);
        }
      },
      onSoundLevelChange: onLevel,
      listenOptions: SpeechListenOptions(
        localeId: 'id_ID',
        listenMode: ListenMode.dictation,
        partialResults: true,
        pauseFor: const Duration(seconds: 3),
        listenFor: const Duration(seconds: 30),
        cancelOnError: true,
        contextualPhrases: const [
          'makan',
          'ojol',
          'gopay',
          'tunai',
          'goceng',
          'ceban',
        ],
      ),
    );
  }

  @override
  Future<String> stop() async {
    await _speech.stop();
    final text = await (_finalCompleter?.future ??
            Future<String>.value(_lastText))
        .timeout(
      const Duration(seconds: 2),
      onTimeout: () => _lastText,
    );
    return text.trim();
  }

  @override
  Future<void> cancel() async {
    await _speech.cancel();
    _lastText = '';
    if (!(_finalCompleter?.isCompleted ?? true)) {
      _finalCompleter?.complete('');
    }
  }
}

final speechServiceProvider = Provider<SpeechService>((ref) {
  return SpeechToTextService();
});
