import 'package:supabase_flutter/supabase_flutter.dart';

import 'profile.dart';

class ProfileException implements Exception {
  const ProfileException(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => 'ProfileException($code): $message';
}

abstract class ProfileRepository {
  Future<UserProfile> ensureProfile(
    String userId, {
    int retries = 3,
    Duration retryDelay = const Duration(milliseconds: 300),
  });

  Future<void> updatePreferences({
    required String userId,
    required ProfileTone tone,
    String? timezone,
    int? paydayDay,
  });

  Future<void> updateLlmConsent({
    required String userId,
    required bool granted,
  });
}

class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  @override
  Future<UserProfile> ensureProfile(
    String userId, {
    int retries = 3,
    Duration retryDelay = const Duration(milliseconds: 300),
  }) async {
    for (var attempt = 0; attempt <= retries; attempt++) {
      final row = await _client
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();
      if (row != null) return UserProfile.fromMap(row);
      if (attempt < retries) await Future<void>.delayed(retryDelay);
    }
    throw const ProfileException(
      'profile_missing',
      'Profil belum siap. Coba lagi.',
    );
  }

  @override
  Future<void> updatePreferences({
    required String userId,
    required ProfileTone tone,
    String? timezone,
    int? paydayDay,
  }) async {
    final values = <String, dynamic>{'tone': tone.dbValue};
    if (timezone != null) values['timezone'] = timezone;
    if (paydayDay != null) values['payday_day'] = paydayDay;
    await _client.from('profiles').update(values).eq('id', userId);
  }

  @override
  Future<void> updateLlmConsent({
    required String userId,
    required bool granted,
  }) async {
    await _client
        .from('profiles')
        .update({
          'llm_consent_at': granted
              ? DateTime.now().toUtc().toIso8601String()
              : null,
        })
        .eq('id', userId);
  }
}

class LocalProfileRepository implements ProfileRepository {
  UserProfile? _profile;

  @override
  Future<UserProfile> ensureProfile(
    String userId, {
    int retries = 3,
    Duration retryDelay = const Duration(milliseconds: 300),
  }) async {
    return _profile ??= UserProfile(
      id: userId,
      plan: 'free',
      timezone: 'Asia/Jakarta',
      tone: ProfileTone.santai,
    );
  }

  @override
  Future<void> updatePreferences({
    required String userId,
    required ProfileTone tone,
    String? timezone,
    int? paydayDay,
  }) async {
    _profile =
        (_profile ??
                UserProfile(
                  id: userId,
                  plan: 'free',
                  timezone: 'Asia/Jakarta',
                  tone: tone,
                ))
            .copyWith(tone: tone, paydayDay: paydayDay);
  }

  @override
  Future<void> updateLlmConsent({
    required String userId,
    required bool granted,
  }) async {
    _profile = _profile?.copyWith(
      llmConsentAt: granted ? DateTime.now() : null,
      clearLlmConsent: !granted,
    );
  }
}
