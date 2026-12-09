import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:posthog_flutter/posthog_flutter.dart';

import '../config/env.dart';

final analyticsProvider = Provider<Analytics>((ref) => NoopAnalytics());

abstract class Analytics {
  Future<void> init();

  Future<void> capture(
    String event, {
    Map<String, Object?> properties = const {},
  });
}

class NoopAnalytics implements Analytics {
  @override
  Future<void> init() async {}

  @override
  Future<void> capture(
    String event, {
    Map<String, Object?> properties = const {},
  }) async {}
}

class SanitizedAnalytics implements Analytics {
  SanitizedAnalytics(this._inner);

  final Analytics _inner;

  static const _blockedKeys = {
    'text',
    'note',
    'amount',
    'raw_text',
    'rawtext',
    'email',
    'phone',
    'token',
    'question',
    'query',
    'category',
    'wallet',
  };

  static Map<String, Object?> sanitize(Map<String, Object?> input) {
    final safe = <String, Object?>{};
    input.forEach((key, value) {
      final normalized = key.toLowerCase();
      if (_blockedKeys.contains(normalized)) return;
      if (value == null) return;
      if (value is String) {
        if (value.length > 80 || value.contains('@')) return;
        safe[key] = value;
      } else if (value is num || value is bool) {
        safe[key] = value;
      }
    });
    return safe;
  }

  @override
  Future<void> init() => _inner.init();

  @override
  Future<void> capture(
    String event, {
    Map<String, Object?> properties = const {},
  }) {
    return _inner.capture(event, properties: sanitize(properties));
  }
}

class PosthogAnalytics implements Analytics {
  bool _ready = false;

  @override
  Future<void> init() async {
    if (!Env.hasPosthog) return;
    final config = PostHogConfig(Env.posthogKey);
    config.host = Env.posthogHost;
    config.captureApplicationLifecycleEvents = false;
    await Posthog().setup(config);
    _ready = true;
  }

  @override
  Future<void> capture(
    String event, {
    Map<String, Object?> properties = const {},
  }) async {
    if (!_ready) return;
    final safe = <String, Object>{};
    SanitizedAnalytics.sanitize(properties).forEach((key, value) {
      if (value != null) safe[key] = value;
    });
    await Posthog().capture(eventName: event, properties: safe);
  }
}

Analytics createAnalytics() {
  return SanitizedAnalytics(PosthogAnalytics());
}
