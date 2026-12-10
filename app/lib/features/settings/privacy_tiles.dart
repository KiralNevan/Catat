import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/llm_consent.dart';
import '../../core/auth/llm_consent_provider.dart';

class PrivacyTile extends ConsumerWidget {
  const PrivacyTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final consent = ref.watch(llmConsentProvider);
    final subtitle = switch (consent) {
      LlmConsent.granted => 'Kategori AI aktif',
      LlmConsent.declined => 'Kategori AI nonaktif',
      LlmConsent.unknown => 'Belum dipilih',
    };
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.privacy_tip_outlined),
      title: const Text('Privasi dan AI'),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push('/privacy'),
    );
  }
}

class DeleteAccountTile extends StatelessWidget {
  const DeleteAccountTile({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        Icons.delete_forever_outlined,
        color: theme.colorScheme.error,
      ),
      title: Text(
        'Hapus akun dan semua data',
        style: TextStyle(color: theme.colorScheme.error),
      ),
      subtitle: const Text('Permanen, termasuk data di server'),
      onTap: () => context.push('/delete-account'),
    );
  }
}
