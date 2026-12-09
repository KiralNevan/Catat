import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/analytics/analytics.dart';
import 'core/observability/sentry_init.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final analytics = createAnalytics();
  await analytics.init();

  await SentryInit.run(() {
    runApp(
      ProviderScope(
        overrides: [
          analyticsProvider.overrideWithValue(analytics),
        ],
        child: const CatatApp(),
      ),
    );
  });
}
