import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/analytics/analytics.dart';
import '../../core/parser/merchant_pattern.dart';
import '../../core/sync/sync_providers.dart';

/// Menawarkan aturan "selalu" setelah kategori dikoreksi. Jika pengguna
/// setuju, pattern merchant disimpan supaya capture berikutnya langsung
/// memakai kategori yang sama tanpa LLM.
Future<void> maybeLearnCategoryRule({
  required BuildContext context,
  required WidgetRef ref,
  required String? rawText,
  required String? note,
  required String categoryId,
  required DateTime now,
}) async {
  final pattern = suggestMerchantPattern(rawText, note);
  if (pattern == null) return;

  final database = ref.read(databaseProvider);
  final existing = await database.merchantRuleDao.byPattern(pattern);
  if (!context.mounted) return;
  if (existing?.categoryId == categoryId) return;

  final always = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text('Selalu untuk "$pattern"?'),
      content: const Text(
        'Transaksi berikutnya dengan kata ini langsung memakai kategori '
        'yang sama.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Tidak'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Ya, selalu'),
        ),
      ],
    ),
  );
  if (!context.mounted || always != true) return;

  await database.merchantRuleDao.upsertLocal(
    pattern: pattern,
    categoryId: categoryId,
    now: now,
  );
  unawaited(ref.read(syncEngineProvider).pushMerchantRules());
  await ref.read(analyticsProvider).capture('merchant_rule_saved');
}
