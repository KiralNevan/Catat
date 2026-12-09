import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/analytics/analytics.dart';
import 'core/config/env.dart';
import 'core/observability/sentry_init.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (Env.hasSupabase) {
    await Supabase.initialize(
      url: Env.supabaseUrl,
      anonKey: Env.supabaseAnonKey, // ignore: deprecated_member_use
    );
  }

  final analytics = createAnalytics();
  await analytics.init();

  await SentryInit.run(() {
    runApp(
      ProviderScope(
        overrides: [
          analyticsProvider.overrideWithValue(analytics),
        ],
        child: const AppRoot(),
      ),
    );
  });
}
