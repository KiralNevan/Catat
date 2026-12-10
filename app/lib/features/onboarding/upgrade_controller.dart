import 'package:flutter/foundation.dart';

import '../../core/analytics/analytics.dart';
import '../../core/auth/auth_service.dart';

enum UpgradeStep { choice, emailSent, browserOpened, done }

class UpgradeController extends ChangeNotifier {
  UpgradeController({
    required this.auth,
    required this.analytics,
  });

  final AuthService auth;
  final Analytics analytics;

  UpgradeStep _step = UpgradeStep.choice;
  String _email = '';
  String? _error;
  bool _busy = false;

  UpgradeStep get step => _step;
  String get email => _email;
  String? get error => _error;
  bool get busy => _busy;

  void setEmail(String value) {
    _email = value.trim();
    _error = null;
    notifyListeners();
  }

  Future<void> continueWithGoogle() async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await auth.linkAnonymousToGoogle();
      final session = await auth.currentSession();
      if (session != null && !session.isAnonymous) {
        await _markUpgraded('google');
      } else {
        _step = UpgradeStep.browserOpened;
      }
    } catch (error) {
      _error = _messageFor(error);
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> linkEmail() async {
    if (!_email.contains('@')) {
      _error = 'Email belum valid.';
      notifyListeners();
      return;
    }

    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await auth.linkAnonymousToEmail(_email);
      _step = UpgradeStep.emailSent;
      await analytics.capture(
        'upgrade_email_sent',
        properties: {'method': 'email'},
      );
    } catch (error) {
      _error = _messageFor(error);
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> refreshStatus() async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      final session = await auth.currentSession();
      if (session != null && !session.isAnonymous) {
        await _markUpgraded('email');
      } else {
        _error = 'Belum terdeteksi. Coba klik tautan di email dulu.';
      }
    } catch (error) {
      _error = _messageFor(error);
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> _markUpgraded(String method) async {
    _step = UpgradeStep.done;
    await analytics.capture(
      'anonymous_upgraded',
      properties: {'method': method},
    );
  }

  String _messageFor(Object error) {
    if (error is AuthException) return error.message;
    return 'Gagal memproses. Coba lagi.';
  }
}
