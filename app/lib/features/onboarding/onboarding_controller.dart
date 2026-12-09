import 'package:flutter/foundation.dart';

import '../../core/auth/profile.dart';

class OnboardingController extends ChangeNotifier {
  OnboardingController({
    required ProfileTone initialTone,
    required int initialReminderHour,
  })  : _tone = initialTone,
        _reminderHour = initialReminderHour;

  String _sampleText = '';
  ProfileTone _tone;
  int _reminderHour;

  String get sampleText => _sampleText;
  ProfileTone get tone => _tone;
  int get reminderHour => _reminderHour;

  void setSampleText(String value) {
    _sampleText = value;
    notifyListeners();
  }

  void setTone(ProfileTone value) {
    _tone = value;
    notifyListeners();
  }

  void setReminderHour(int value) {
    _reminderHour = value.clamp(0, 23);
    notifyListeners();
  }
}
