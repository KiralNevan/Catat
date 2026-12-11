import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/daos/wallet_dao.dart';
import '../../core/theme/spacing.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/primary_button.dart';
import 'wallet_controller.dart';
import 'wallet_transfer_controller.dart';

Future<void> showWalletTransferSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (context) => const GlassSheet(child: WalletTransferSheet()),
  );
}

class WalletTransferSheet extends ConsumerStatefulWidget {
  const WalletTransferSheet({super.key});

  @override
  ConsumerState<WalletTransferSheet> createState() =>
      _WalletTransferSheetState();
}

class _WalletTransferSheetState extends ConsumerState<WalletTransferSheet> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  String? _fromId;
  String? _toId;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save(List<WalletBalance> wallets) async {
    final amount = int.tryParse(_amount.text.trim()) ?? 0;
    final fromId = _fromId;
    final toId = _toId;
    if (fromId == null || toId == null) {
      setState(() => _error = 'Pilih dompet asal dan tujuan.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await ref
          .read(walletTransferControllerProvider)
          .add(
            fromWalletId: fromId,
            toWalletId: toId,
            amount: amount,
            note: _note.text,
          );
      if (!mounted) return;
      navigator.pop();
      messenger.showSnackBar(
        const SnackBar(content: Text('Dana berhasil dipindahkan.')),
      );
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final balances = ref.watch(walletBalancesProvider);

    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.xl,
        right: AppSpacing.xl,
        top: AppSpacing.lg,
        bottom: AppSpacing.xl + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: balances.when(
        loading: () => const SizedBox(
          height: 160,
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (error, stack) => const Padding(
          padding: EdgeInsets.all(AppSpacing.lg),
          child: Text('Gagal memuat dompet.'),
        ),
        data: (wallets) {
          if (wallets.length < 2) {
            return const Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: Text('Butuh minimal 2 dompet untuk memindahkan dana.'),
            );
          }
          _fromId ??= wallets.first.id;
          _toId ??= wallets.firstWhere((w) => w.id != _fromId).id;
          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Pindah dana',
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                      tooltip: 'Tutup',
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                if (_error != null) ...[
                  Text(
                    _error!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.error,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                DropdownButtonFormField<String>(
                  key: const ValueKey('transfer-from'),
                  initialValue: _fromId,
                  dropdownColor: scheme.surfaceContainerHigh,
                  decoration: const InputDecoration(labelText: 'Dari dompet'),
                  items: [
                    for (final wallet in wallets)
                      DropdownMenuItem(
                        value: wallet.id,
                        child: Text(wallet.name),
                      ),
                  ],
                  onChanged: _saving
                      ? null
                      : (value) => setState(() => _fromId = value),
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  key: const ValueKey('transfer-to'),
                  initialValue: _toId,
                  dropdownColor: scheme.surfaceContainerHigh,
                  decoration: const InputDecoration(labelText: 'Ke dompet'),
                  items: [
                    for (final wallet in wallets)
                      DropdownMenuItem(
                        value: wallet.id,
                        child: Text(wallet.name),
                      ),
                  ],
                  onChanged: _saving
                      ? null
                      : (value) => setState(() => _toId = value),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  key: const ValueKey('transfer-amount'),
                  controller: _amount,
                  enabled: !_saving,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(12),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Nominal',
                    prefixText: 'Rp ',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: _note,
                  enabled: !_saving,
                  maxLength: 120,
                  decoration: const InputDecoration(
                    labelText: 'Catatan (opsional)',
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                PrimaryButton(
                  label: 'Pindahkan',
                  onPressed: _saving ? null : () => _save(wallets),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
