enum LlmConsent {
  unknown,
  granted,
  declined;

  bool get isGranted => this == LlmConsent.granted;

  String get storageValue => switch (this) {
    LlmConsent.unknown => 'unknown',
    LlmConsent.granted => 'granted',
    LlmConsent.declined => 'declined',
  };

  static LlmConsent fromStorage(String? value) {
    return switch (value) {
      'granted' => LlmConsent.granted,
      'declined' => LlmConsent.declined,
      _ => LlmConsent.unknown,
    };
  }
}
