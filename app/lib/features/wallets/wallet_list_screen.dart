import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/app_database.dart';
import '../../core/db/daos/wallet_dao.dart';
import '../../core/theme/spacing.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/money_text.dart';
import 'wallet_controller.dart';
import 'wallet_transfer_controller.dart';
import 'wallet_transfer_sheet.dart';

class WalletListScreen extends ConsumerWidget {
  const WalletListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balances = ref.watch(walletBalancesProvider);
    final transfers = ref.watch(walletTransfersProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dompet'),
        actions: [
          IconButton(
            onPressed: () => showWalletTransferSheet(context),
            icon: const Icon(Icons.swap_horiz),
            tooltip: 'Pindah dana',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _add(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Tambah dompet'),
      ),
      body: balances.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) =>
            const Center(child: Text('Gagal memuat dompet.')),
        data: (items) {
          if (items.isEmpty) {
            return const EmptyState(
              icon: Icons.account_balance_wallet_outlined,
              title: 'Belum ada dompet',
              message: 'Tambahkan dompet untuk memisahkan sumber dana.',
            );
          }
          final transferRows = transfers.asData?.value ?? const [];
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              if (transferRows.isNotEmpty) ...[
                _TransferHistory(transfers: transferRows, wallets: items),
                const SizedBox(height: AppSpacing.md),
              ],
              for (final wallet in items) _WalletTile(wallet: wallet),
              const SizedBox(height: 80),
            ],
          );
        },
      ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final name = await _textDialog(
      context,
      title: 'Tambah dompet',
      hint: 'Contoh: Dompet kampus',
    );
    if (name == null || name.trim().isEmpty) return;
    try {
      await ref.read(walletControllerProvider).add(name);
    } on FormatException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }
}

class _TransferHistory extends StatelessWidget {
  const _TransferHistory({required this.transfers, required this.wallets});

  final List<WalletTransfer> transfers;
  final List<WalletBalance> wallets;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final names = {for (final wallet in wallets) wallet.id: wallet.name};
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Pemindahan terakhir', style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            for (final transfer in transfers.take(3))
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${names[transfer.fromWalletId] ?? 'Dompet'} → '
                        '${names[transfer.toWalletId] ?? 'Dompet'}',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                    MoneyText(
                      transfer.amount,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _WalletTile extends ConsumerWidget {
  const _WalletTile({required this.wallet});

  final WalletBalance wallet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primaryContainer,
          child: Icon(
            Icons.account_balance_wallet_outlined,
            color: theme.colorScheme.onPrimaryContainer,
          ),
        ),
        title: Row(
          children: [
            Flexible(
              child: Text(
                wallet.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (wallet.isDefault) ...[
              const SizedBox(width: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Default',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: MoneyText(
            wallet.balance,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: wallet.balance < 0
                  ? theme.colorScheme.error
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        onTap: wallet.isDefault
            ? null
            : () async {
                await ref.read(walletControllerProvider).setDefault(wallet.id);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('${wallet.name} jadi default.')),
                );
              },
        trailing: PopupMenuButton<String>(
          tooltip: 'Aksi dompet',
          onSelected: (value) => _onAction(context, ref, value),
          itemBuilder: (context) => [
            if (!wallet.isDefault)
              const PopupMenuItem(
                value: 'default',
                child: Text('Jadikan default'),
              ),
            const PopupMenuItem(value: 'rename', child: Text('Ubah nama')),
            const PopupMenuItem(
              value: 'balance',
              child: Text('Ubah saldo awal'),
            ),
            const PopupMenuItem(value: 'delete', child: Text('Hapus')),
          ],
        ),
      ),
    );
  }

  Future<void> _onAction(
    BuildContext context,
    WidgetRef ref,
    String action,
  ) async {
    final controller = ref.read(walletControllerProvider);
    switch (action) {
      case 'default':
        await controller.setDefault(wallet.id);
        break;
      case 'rename':
        final name = await _textDialog(
          context,
          title: 'Ubah nama dompet',
          hint: 'Nama dompet',
          initial: wallet.name,
        );
        if (name == null || name.trim().isEmpty) return;
        await controller.rename(wallet.id, name);
        break;
      case 'balance':
        final value = await _textDialog(
          context,
          title: 'Saldo awal',
          hint: '0',
          initial: '${wallet.openingBalance}',
          keyboardType: TextInputType.number,
        );
        if (value == null) return;
        final amount = int.tryParse(value.replaceAll(RegExp(r'[^0-9]'), ''));
        if (amount == null) return;
        await controller.setOpeningBalance(wallet.id, amount);
        break;
      case 'delete':
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text('Hapus "${wallet.name}"?'),
            content: const Text(
              'Transaksi lama tetap ada. Dompet ini tidak muncul lagi di '
              'pilihan.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Hapus'),
              ),
            ],
          ),
        );
        if (confirmed != true) return;
        await controller.delete(wallet.id);
        break;
    }
  }
}

Future<String?> _textDialog(
  BuildContext context, {
  required String title,
  required String hint,
  String initial = '',
  TextInputType? keyboardType,
}) async {
  final controller = TextEditingController(text: initial);
  final result = await showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: controller,
        autofocus: true,
        keyboardType: keyboardType,
        maxLength: 40,
        decoration: InputDecoration(hintText: hint),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(controller.text),
          child: const Text('Simpan'),
        ),
      ],
    ),
  );
  controller.dispose();
  return result;
}
