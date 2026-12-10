import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'app.dart';
import 'core/analytics/analytics.dart';
import 'core/config/env.dart';
import 'core/observability/sentry_init.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();
  tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
  await initializeDateFormatting('id_ID');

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
        overrides: [analyticsProvider.overrideWithValue(analytics)],
        child: const AppRoot(),
      ),
    );
  });
}
