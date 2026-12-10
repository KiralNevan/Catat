enum ProfileTone {
  serius,
  santai,
  galak;

  String get dbValue => name;

  String get label => switch (this) {
    ProfileTone.serius => 'Serius',
    ProfileTone.santai => 'Santai',
    ProfileTone.galak => 'Galak',
  };

  String get description => switch (this) {
    ProfileTone.serius => 'Jelas, singkat, tanpa basa-basi.',
    ProfileTone.santai => 'Kayak teman yang bantu ingat.',
    ProfileTone.galak => 'Tegas, tapi tetap sayang.',
  };

  static ProfileTone fromDb(String? value) {
    return switch (value) {
      'serius' => ProfileTone.serius,
      'galak' => ProfileTone.galak,
      _ => ProfileTone.santai,
    };
  }
}

class UserProfile {
  const UserProfile({
    required this.id,
    required this.plan,
    required this.timezone,
    required this.tone,
    this.paydayDay,
    this.llmConsentAt,
  });

  final String id;
  final String plan;
  final String timezone;
  final ProfileTone tone;
  final int? paydayDay;
  final DateTime? llmConsentAt;

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      id: map['id'] as String,
      plan: map['plan'] as String? ?? 'free',
      timezone: map['timezone'] as String? ?? 'Asia/Jakarta',
      tone: ProfileTone.fromDb(map['tone'] as String?),
      paydayDay: map['payday_day'] as int?,
      llmConsentAt: map['llm_consent_at'] == null
          ? null
          : DateTime.tryParse(map['llm_consent_at'] as String),
    );
  }

  UserProfile copyWith({
    ProfileTone? tone,
    int? paydayDay,
    DateTime? llmConsentAt,
    bool clearLlmConsent = false,
  }) {
    return UserProfile(
      id: id,
      plan: plan,
      timezone: timezone,
      tone: tone ?? this.tone,
      paydayDay: paydayDay ?? this.paydayDay,
      llmConsentAt: clearLlmConsent ? null : llmConsentAt ?? this.llmConsentAt,
    );
  }
}
