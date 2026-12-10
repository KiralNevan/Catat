import 'package:catat/features/onboarding/upgrade_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
  test('link email memvalidasi dan masuk tahap email terkirim', () async {
    final auth = FakeAuthService();
    final analytics = RecordingAnalytics();
    final controller = UpgradeController(auth: auth, analytics: analytics);
    addTearDown(controller.dispose);

    controller.setEmail('bukan-email');
    await controller.linkEmail();
    expect(controller.error, 'Email belum valid.');

    controller.setEmail('dinda@example.com');
    await controller.linkEmail();
    expect(controller.step, UpgradeStep.emailSent);
    expect(analytics.events['upgrade_email_sent']?['method'], 'email');
  });

  test('link Google yang langsung tertaut menandai selesai', () async {
    final auth = FakeAuthService();
    final analytics = RecordingAnalytics();
    final controller = UpgradeController(auth: auth, analytics: analytics);
    addTearDown(controller.dispose);

    await controller.continueWithGoogle();

    expect(controller.step, UpgradeStep.done);
    expect(analytics.events['anonymous_upgraded']?['method'], 'google');
  });
}
