import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/env.dart';
import '../security/secure_store.dart';
import 'account_service.dart';
import 'auth_service.dart';
import 'profile_repository.dart';
import 'supabase_auth_service.dart';

final secureStoreProvider = Provider<SecureStore>((ref) {
  return FlutterSecureStore();
});

final authServiceProvider = Provider<AuthService>((ref) {
  if (Env.hasSupabase) return SupabaseAuthService();
  return LocalAuthService();
});

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  if (Env.hasSupabase) return SupabaseProfileRepository();
  return LocalProfileRepository();
});

final accountServiceProvider = Provider<AccountService>((ref) {
  if (Env.hasSupabase) return SupabaseAccountService();
  return LocalAccountService();
});
