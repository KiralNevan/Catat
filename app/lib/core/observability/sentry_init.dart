import 'package:sentry_flutter/sentry_flutter.dart';

import '../config/env.dart';

class SentryInit {
  SentryInit._();

  static Future<void> run(void Function() appRunner) async {
    if (!Env.hasSentry) {
      appRunner();
      return;
    }

    await SentryFlutter.init(
      (options) {
        options.dsn = Env.sentryDsn;
        options.environment = Env.flavor;
        options.tracesSampleRate = 0.1;
        options.beforeSend = (event, hint) {
          event.user = null;
          event.request = null;
          return event;
        };
      },
      appRunner: appRunner,
    );
  }
}
