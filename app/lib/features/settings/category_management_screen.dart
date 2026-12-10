import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/analytics/analytics.dart';
import '../../core/db/app_database.dart';
import '../../core/sync/sync_providers.dart';
import '../../core/theme/spacing.dart';
import '../../core/widgets/empty_state.dart';
import '../transactions/transaction_providers.dart';
import 'category_controller.dart';

class CategoryManagementScreen extends ConsumerWidget {
  const CategoryManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Kategori')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _add(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Tambah kategori'),
      ),
      body: categories.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) =>
            const Center(child: Text('Gagal memuat kategori.')),
        data: (items) {
          final expense = items
              .where((item) => item.kind == 'expense')
              .toList();
          final income = items.where((item) => item.kind == 'income').toList();
          if (expense.isEmpty && income.isEmpty) {
            return const EmptyState(
              icon: Icons.category_outlined,
              title: 'Belum ada kategori',
              message: 'Kategori bawaan akan muncul setelah sinkronisasi.',
            );
          }
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              if (expense.isNotEmpty) ...[
                const _SectionTitle('Pengeluaran'),
                for (final category in expense)
                  _CategoryTile(category: category),
                const SizedBox(height: AppSpacing.lg),
              ],
              if (income.isNotEmpty) ...[
                const _SectionTitle('Pemasukan'),
                for (final category in income)
                  _CategoryTile(category: category),
              ],
              const SizedBox(height: 120),
            ],
          );
        },
      ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final result = await showDialog<({String name, String kind})>(
      context: context,
      builder: (dialogContext) => const _AddCategoryDialog(),
    );
    if (result == null) return;
    try {
      await ref
          .read(categoryControllerProvider)
          .add(name: result.name, kind: result.kind);
    } on FormatException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }
}

class _AddCategoryDialog extends StatefulWidget {
  const _AddCategoryDialog();

  @override
  State<_AddCategoryDialog> createState() => _AddCategoryDialogState();
}

class _AddCategoryDialogState extends State<_AddCategoryDialog> {
  final _name = TextEditingController();
  String _kind = 'expense';

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    Navigator.of(context).pop((name: name, kind: _kind));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tambah kategori'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _name,
              autofocus: true,
              maxLength: 40,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nama kategori',
                hintText: 'Contoh: Nongkrong',
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                ChoiceChip(
                  label: const Text('Pengeluaran'),
                  selected: _kind == 'expense',
                  onSelected: (_) => setState(() => _kind = 'expense'),
                ),
                ChoiceChip(
                  label: const Text('Pemasukan'),
                  selected: _kind == 'income',
                  onSelected: (_) => setState(() => _kind = 'income'),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Simpan')),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}

class _CategoryTile extends ConsumerWidget {
  const _CategoryTile({required this.category});

  final Category category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(category.name),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: () => _rename(context, ref),
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Ubah nama',
          ),
          IconButton(
            onPressed: () => _delete(context, ref),
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Hapus',
          ),
        ],
      ),
    );
  }

  Future<void> _rename(BuildContext context, WidgetRef ref) async {
    final container = ProviderScope.containerOf(context, listen: false);
    final controller = TextEditingController(text: category.name);
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ubah nama kategori'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 40,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Nama kategori'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (result == null || result.isEmpty) return;
    final now = container.read(clockProvider)();
    await container
        .read(databaseProvider)
        .categoryDao
        .rename(category.id, result, now);
    await container
        .read(analyticsProvider)
        .capture('category_changed', properties: const {'action': 'rename'});
    unawaited(container.read(syncEngineProvider).pushCategoryEdits());
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final container = ProviderScope.containerOf(context, listen: false);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Hapus "${category.name}"?'),
        content: const Text(
          'Transaksi lama tetap ada, tetapi kategori ini tidak bisa dipilih '
          'lagi.',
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

    final now = container.read(clockProvider)();
    await container
        .read(databaseProvider)
        .categoryDao
        .softDelete(category.id, now);
    await container
        .read(analyticsProvider)
        .capture('category_changed', properties: const {'action': 'delete'});
    unawaited(container.read(syncEngineProvider).pushCategoryEdits());
  }
}
