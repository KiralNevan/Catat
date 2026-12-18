import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/analytics/analytics.dart';
import '../../core/parser/merchant_pattern.dart';
import '../../core/sync/sync_providers.dart';

/// Menawarkan aturan "selalu" setelah dompet dikoreksi. Jika pengguna setuju,
/// pattern disimpan supaya capture berikutnya langsung memakai dompet sama.
Future<void> maybeLearnWalletRule({
  required BuildContext context,
  required WidgetRef ref,
  required String? rawText,
  required String? note,
  required String walletId,
  required DateTime now,
}) async {
  final pattern = suggestMerchantPattern(rawText, note);
  if (pattern == null) return;

  final database = ref.read(databaseProvider);
  final existing = await database.walletRuleDao.byPattern(pattern);
  if (!context.mounted) return;
  if (existing?.walletId == walletId) return;

  final always = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text('Selalu untuk "$pattern"?'),
      content: const Text(
        'Transaksi berikutnya dengan kata ini langsung memakai dompet '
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

  await database.walletRuleDao.upsertLocal(
    pattern: pattern,
    walletId: walletId,
    now: now,
  );
  unawaited(ref.read(syncEngineProvider).pushWalletRules());
  await ref.read(analyticsProvider).capture('wallet_rule_saved');
}
