import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/spacing.dart';
import 'delete_account_controller.dart';

class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  ConsumerState<DeleteAccountScreen> createState() =>
      _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(deleteAccountControllerProvider);
    final canDelete =
        _confirm.text.trim() == 'HAPUS' && !state.busy && !state.done;

    if (state.done) {
      return Scaffold(
        appBar: AppBar(title: const Text('Hapus akun')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_circle_outline, size: 48),
                SizedBox(height: AppSpacing.lg),
                Text('Akun dihapus. Menyiapkan halaman awal…'),
                SizedBox(height: AppSpacing.lg),
                CircularProgressIndicator(),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Hapus akun')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Card(
            margin: EdgeInsets.zero,
            elevation: 0,
            color: theme.colorScheme.errorContainer.withValues(alpha: 0.35),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.delete_forever_outlined,
                        color: theme.colorScheme.error,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'Hapus akun dan semua data?',
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Text(
                    'Tindakan ini permanen dan tidak bisa dibatalkan.',
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const Text('• Akun dan seluruh data di server dihapus.'),
                  const Text(
                    '• Transaksi, dompet, kategori, dan PIN di HP '
                    'dihapus.',
                  ),
                  const Text('• Aplikasi mulai lagi dari onboarding.'),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const ListTile(
            contentPadding: EdgeInsets.zero,
            enabled: false,
            leading: Icon(Icons.file_download_outlined),
            title: Text('Ekspor data sebelum hapus'),
            subtitle: Text('Ekspor belum tersedia. Fitur ini datang di V1.2.'),
          ),
          const Divider(),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Ketik HAPUS untuk mengonfirmasi',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _confirm,
            enabled: !state.busy,
            autocorrect: false,
            textCapitalization: TextCapitalization.characters,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'HAPUS',
              border: OutlineInputBorder(),
            ),
          ),
          if (state.error != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              state.error!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          FilledButton.icon(
            onPressed: canDelete
                ? () => ref
                      .read(deleteAccountControllerProvider.notifier)
                      .delete()
                : null,
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.error,
              foregroundColor: theme.colorScheme.onError,
              minimumSize: const Size.fromHeight(52),
            ),
            icon: state.busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.delete_forever_outlined),
            label: const Text('Hapus akun dan semua data'),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            onPressed: state.busy ? null : () => context.pop(),
            child: const Text('Batal'),
          ),
        ],
      ),
    );
  }
}
