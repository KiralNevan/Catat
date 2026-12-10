import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/input/capture_intent.dart';
import '../../core/router/app_router.dart';

class DeepLinkListener extends ConsumerStatefulWidget {
  const DeepLinkListener({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<DeepLinkListener> createState() => _DeepLinkListenerState();
}

class _DeepLinkListenerState extends ConsumerState<DeepLinkListener> {
  final AppLinks _links = AppLinks();
  StreamSubscription<Uri>? _subscription;

  @override
  void initState() {
    super.initState();
    unawaited(_listen());
  }

  Future<void> _listen() async {
    try {
      final initial = await _links.getInitialLink();
      if (initial != null) _handle(initial);
      _subscription = _links.uriLinkStream.listen(_handle, onError: (_) {});
    } catch (_) {
      // Plugin tidak tersedia di test/desktop.
    }
  }

  void _handle(Uri uri) {
    final intent = parseCaptureUri(uri);
    if (intent == null) return;
    ref.read(captureIntentProvider.notifier).set(intent);
    appRouter.go('/capture');
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
