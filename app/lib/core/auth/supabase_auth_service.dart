import 'package:supabase_flutter/supabase_flutter.dart' hide AuthException;

import 'auth_service.dart';

class SupabaseAuthService implements AuthService {
  SupabaseAuthService({
    SupabaseClient? client,
    this.redirectUrl = 'bilangaja://login-callback',
  }) : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;
  final String redirectUrl;

  AuthSession _map(User user) {
    return AuthSession(userId: user.id, isAnonymous: user.isAnonymous);
  }

  @override
  Future<AuthSession?> currentSession() async {
    final user = _client.auth.currentUser;
    return user == null ? null : _map(user);
  }

  @override
  Future<AuthSession> signInAnonymously() async {
    final response = await _client.auth.signInAnonymously();
    final user = response.user;
    if (user == null) {
      throw const AuthException('auth_failed', 'Gagal membuat sesi anonim.');
    }
    return _map(user);
  }

  @override
  Future<void> signInWithGoogle() async {
    await _client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: redirectUrl,
      authScreenLaunchMode: LaunchMode.externalApplication,
    );
  }

  @override
  Future<void> sendEmailOtp(String email) async {
    await _client.auth.signInWithOtp(email: email);
  }

  @override
  Future<AuthSession> verifyEmailOtp(String email, String token) async {
    final response = await _client.auth.verifyOTP(
      email: email,
      token: token,
      type: OtpType.email,
    );
    final user = response.user;
    if (user == null) {
      throw const AuthException('otp_invalid', 'Kode OTP tidak valid.');
    }
    return _map(user);
  }

  @override
  Future<void> linkAnonymousToGoogle() async {
    await _client.auth.linkIdentity(
      OAuthProvider.google,
      redirectTo: redirectUrl,
      authScreenLaunchMode: LaunchMode.externalApplication,
    );
  }

  @override
  Future<void> linkAnonymousToEmail(String email) async {
    // Supabase menautkan email ke user anonim lewat updateUser + konfirmasi email.
    // Metode ini mengirim tautan konfirmasi, bukan OTP. Alur OTP dipakai untuk
    // login akun biasa lewat sendEmailOtp/verifyEmailOtp.
    await _client.auth.updateUser(
      UserAttributes(email: email),
      emailRedirectTo: redirectUrl,
    );
  }

  @override
  Future<void> signOut() => _client.auth.signOut();
}
