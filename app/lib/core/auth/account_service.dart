import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';

class AccountDeleteException implements Exception {
  const AccountDeleteException(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => 'AccountDeleteException($code): $message';
}

abstract class AccountService {
  Future<void> deleteAccount({required String confirm});
}

class SupabaseAccountService implements AccountService {
  SupabaseAccountService({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  @override
  Future<void> deleteAccount({required String confirm}) async {
    try {
      await _client.functions.invoke(
        'delete-account',
        body: {'confirm': confirm},
      );
    } on FunctionException catch (error) {
      final details = _asMap(error.details);
      final code = details['error']?.toString() ?? 'delete_failed';
      throw AccountDeleteException(code, _messageFor(code));
    }
  }

  String _messageFor(String code) {
    return switch (code) {
      'reauth_required' =>
        'Sesi terlalu lama. Masuk ulang lewat Tautkan akun, lalu coba lagi.',
      'unauthorized' => 'Sesi tidak valid. Masuk ulang lalu coba lagi.',
      _ => 'Gagal menghapus akun. Coba lagi.',
    };
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    if (value is String && value.isNotEmpty) {
      final decoded = jsonDecode(value);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    }
    return const {};
  }
}

/// Dipakai saat Supabase belum dikonfigurasi (dev/desktop): sesi lokal
/// dianggap cukup untuk menghapus data lokal.
class LocalAccountService implements AccountService {
  @override
  Future<void> deleteAccount({required String confirm}) async {}
}
