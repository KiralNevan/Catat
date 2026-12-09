class AuthSession {
  const AuthSession({required this.userId, required this.isAnonymous});

  final String userId;
  final bool isAnonymous;
}

class AuthException implements Exception {
  const AuthException(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => 'AuthException($code): $message';
}

abstract class AuthService {
  Future<AuthSession?> currentSession();

  Future<AuthSession> signInAnonymously();

  Future<void> signInWithGoogle();

  Future<void> sendEmailOtp(String email);

  Future<AuthSession> verifyEmailOtp(String email, String token);

  Future<void> linkAnonymousToGoogle();

  Future<void> linkAnonymousToEmail(String email);

  Future<void> signOut();
}

/// Dipakai saat Supabase belum dikonfigurasi (mis. unit test/desktop dev).
/// Auth nyata tetap lewat Supabase; kelas ini hanya menjaga app bisa dibuka.
class LocalAuthService implements AuthService {
  AuthSession? _session;

  @override
  Future<AuthSession?> currentSession() async => _session;

  @override
  Future<AuthSession> signInAnonymously() async {
    return _session ??= const AuthSession(
      userId: 'local-dev-user',
      isAnonymous: true,
    );
  }

  @override
  Future<void> signInWithGoogle() async {
    throw const AuthException(
      'auth_not_configured',
      'Supabase belum dikonfigurasi. Isi env lalu coba lagi.',
    );
  }

  @override
  Future<void> sendEmailOtp(String email) async {
    throw const AuthException(
      'auth_not_configured',
      'Supabase belum dikonfigurasi. Isi env lalu coba lagi.',
    );
  }

  @override
  Future<AuthSession> verifyEmailOtp(String email, String token) async {
    throw const AuthException(
      'auth_not_configured',
      'Supabase belum dikonfigurasi. Isi env lalu coba lagi.',
    );
  }

  @override
  Future<void> linkAnonymousToGoogle() async {
    throw const AuthException(
      'auth_not_configured',
      'Supabase belum dikonfigurasi. Isi env lalu coba lagi.',
    );
  }

  @override
  Future<void> linkAnonymousToEmail(String email) async {
    throw const AuthException(
      'auth_not_configured',
      'Supabase belum dikonfigurasi. Isi env lalu coba lagi.',
    );
  }

  @override
  Future<void> signOut() async {
    _session = null;
  }
}
