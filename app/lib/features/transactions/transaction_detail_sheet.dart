import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/analytics/analytics.dart';
import '../../../core/db/app_database.dart';
import '../../../core/security/secure_screen.dart';
import '../../../core/sync/sync_providers.dart';
import '../../../core/theme/spacing.dart';
import '../../../core/widgets/error_banner.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/widget_service.dart';
import 'amount_input_formatter.dart';
import 'category_learning.dart';
import 'transaction_providers.dart';
import 'undo_controller.dart';
import 'wallet_learning.dart';

Future<void> showTransactionDetailSheet(
  BuildContext context,
  Transaction transaction,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (context) =>
        GlassSheet(child: TransactionDetailSheet(transaction: transaction)),
  );
}

class TransactionDetailSheet extends ConsumerStatefulWidget {
  const TransactionDetailSheet({super.key, required this.transaction});

  final Transaction transaction;

  @override
  ConsumerState<TransactionDetailSheet> createState() =>
      _TransactionDetailSheetState();
}

class _TransactionDetailSheetState
    extends ConsumerState<TransactionDetailSheet> {
  late final TextEditingController _amount;
  late final TextEditingController _note;
  late DateTime _date;
  late String _kind;
  String? _categoryId;
  String? _walletId;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _amount = TextEditingController(
      text: ThousandsInputFormatter.format(widget.transaction.amount),
    );
    _note = TextEditingController(text: widget.transaction.note ?? '');
    _date = widget.transaction.occurredAt.toLocal();
    _kind = widget.transaction.kind;
    _categoryId = widget.transaction.categoryId;
    _walletId = widget.transaction.walletId;
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      helpText: 'Pilih tanggal',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (picked == null) return;
    setState(() {
      _date = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _date.hour,
        _date.minute,
        _date.second,
      );
    });
  }

  Future<void> _save() async {
    final amount = ThousandsInputFormatter.parse(_amount.text);
    if (amount <= 0) {
      setState(() => _error = 'Nominal harus lebih dari 0.');
      return;
    }
    if (amount >= 100000000000) {
      setState(() => _error = 'Nominal terlalu besar.');
      return;
    }
    final note = _note.text.trim();
    if (note.length > 120) {
      setState(() => _error = 'Catatan maksimal 120 karakter.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final database = ref.read(databaseProvider);
    final analytics = ref.read(analyticsProvider);
    final sync = ref.read(syncEngineProvider);
    final now = ref.read(clockProvider)();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final categoryChanged = _categoryId != widget.transaction.categoryId;
    final walletChanged = _walletId != widget.transaction.walletId;

    try {
      await database.transactionDao.saveEdit(
        id: widget.transaction.id,
        amount: amount,
        categoryId: _categoryId,
        walletId: _walletId,
        occurredAt: _date.toUtc(),
        note: note.isEmpty ? null : note,
        now: now,
        kind: _kind,
      );
      await analytics.capture('capture_edited');
      if (categoryChanged) {
        await analytics.capture('category_changed');
      }
      if (walletChanged) {
        await analytics.capture('wallet_changed');
      }

      if (!mounted) return;
      setState(() => _saving = false);
      if (categoryChanged && _categoryId != null) {
        await maybeLearnCategoryRule(
          context: context,
          ref: ref,
          rawText: widget.transaction.rawText,
          note: note.isEmpty ? widget.transaction.note : note,
          categoryId: _categoryId!,
          now: now,
        );
      }
      if (mounted && walletChanged && _walletId != null) {
        await maybeLearnWalletRule(
          context: context,
          ref: ref,
          rawText: widget.transaction.rawText,
          note: note.isEmpty ? widget.transaction.note : note,
          walletId: _walletId!,
          now: now,
        );
      }

      if (!mounted) return;
      unawaited(ref.read(widgetServiceProvider).refreshToday());
      navigator.pop();
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        const SnackBar(content: Text('Perubahan disimpan.')),
      );
      unawaited(sync.pushEdits());
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Gagal menyimpan perubahan. Coba lagi.';
      });
    }
  }

  Future<void> _delete() async {
    final container = ProviderScope.containerOf(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final entry = await container
        .read(undoControllerProvider.notifier)
        .deleteTransaction(widget.transaction);
    if (!mounted || entry == null) return;

    await container
        .read(analyticsProvider)
        .capture('capture_edited', properties: const {'action': 'delete'});
    navigator.pop();
    showUndoSnackBar(messenger, container, entry);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final categories =
        ref.watch(categoriesProvider).asData?.value ?? const <Category>[];
    final wallets =
        ref.watch(walletsProvider).asData?.value ?? const <Wallet>[];
    final visibleCategories = categories
        .where((category) => category.kind == _kind)
        .toList();

    final categoryValue =
        visibleCategories.any((item) => item.id == _categoryId)
        ? _categoryId!
        : '';
    final walletValue = wallets.any((item) => item.id == _walletId)
        ? _walletId!
        : '';

    return SecureScreenScope(
      enabled: true,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.lg + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text('Ubah transaksi', style: theme.textTheme.titleLarge),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                    tooltip: 'Tutup',
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              if (_error != null) ...[
                ErrorBanner(message: _error!),
                const SizedBox(height: AppSpacing.md),
              ],
              TextField(
                controller: _amount,
                enabled: !_saving,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  const ThousandsInputFormatter(),
                  LengthLimitingTextInputFormatter(15),
                ],
                decoration: const InputDecoration(
                  labelText: 'Nominal',
                  prefixText: 'Rp ',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                key: const ValueKey('transaction-kind'),
                initialValue: _kind,
                dropdownColor: scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(20),
                decoration: const InputDecoration(labelText: 'Jenis'),
                items: const [
                  DropdownMenuItem(
                    value: 'expense',
                    child: Text('Pengeluaran'),
                  ),
                  DropdownMenuItem(value: 'income', child: Text('Pemasukan')),
                ],
                onChanged: _saving
                    ? null
                    : (value) {
                        if (value == null || value == _kind) return;
                        final nextCategories = categories.where(
                          (category) => category.kind == value,
                        );
                        setState(() {
                          _kind = value;
                          if (!nextCategories.any(
                            (category) => category.id == _categoryId,
                          )) {
                            _categoryId = null;
                          }
                        });
                      },
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                key: ValueKey('transaction-category-$_kind'),
                initialValue: categoryValue,
                dropdownColor: scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(20),
                decoration: const InputDecoration(labelText: 'Kategori'),
                items: [
                  const DropdownMenuItem(
                    value: '',
                    child: Text('Tanpa kategori'),
                  ),
                  for (final category in visibleCategories)
                    DropdownMenuItem(
                      value: category.id,
                      child: Text(category.name),
                    ),
                ],
                onChanged: _saving
                    ? null
                    : (value) => setState(
                        () => _categoryId = value == null || value.isEmpty
                            ? null
                            : value,
                      ),
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                key: const ValueKey('transaction-wallet'),
                initialValue: walletValue,
                dropdownColor: scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(20),
                decoration: const InputDecoration(labelText: 'Dompet'),
                items: [
                  const DropdownMenuItem(
                    value: '',
                    child: Text('Tanpa dompet'),
                  ),
                  for (final wallet in wallets)
                    DropdownMenuItem(
                      value: wallet.id,
                      child: Text(wallet.name),
                    ),
                ],
                onChanged: _saving
                    ? null
                    : (value) => setState(
                        () => _walletId = value == null || value.isEmpty
                            ? null
                            : value,
                      ),
              ),
              const SizedBox(height: AppSpacing.sm),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_today_outlined),
                title: const Text('Tanggal'),
                subtitle: Text(
                  DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(_date),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: _saving ? null : _pickDate,
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: _note,
                enabled: !_saving,
                maxLength: 120,
                maxLines: 2,
                minLines: 1,
                decoration: const InputDecoration(labelText: 'Catatan'),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  TextButton.icon(
                    onPressed: _saving ? null : _delete,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Hapus'),
                    style: TextButton.styleFrom(foregroundColor: scheme.error),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: 152,
                    child: PrimaryButton(
                      label: 'Simpan',
                      loading: _saving,
                      onPressed: _save,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
