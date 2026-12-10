import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/analytics/analytics.dart';
import '../../core/db/app_database.dart';
import '../../core/sync/sync_providers.dart';
import '../../core/widgets/widget_service.dart';

final undoWindowProvider = Provider<Duration>(
  (ref) => const Duration(seconds: 5),
);

class UndoEntry {
  const UndoEntry({required this.rows, required this.clientId});

  final List<Transaction> rows;
  final String clientId;

  bool get isBatch => rows.length > 1;
}

class UndoController extends Notifier<UndoEntry?> {
  Timer? _timer;

  @override
  UndoEntry? build() {
    ref.onDispose(() => _timer?.cancel());
    return null;
  }

  Future<UndoEntry?> deleteTransaction(Transaction transaction) async {
    final database = ref.read(databaseProvider);
    final dao = database.transactionDao;
    final rows = await dao.rowsByClientId(transaction.clientId);
    if (rows.isEmpty) rows.add(transaction);

    final now = ref.read(clockProvider)();
    await dao.softDeleteMany(rows.map((row) => row.id).toList(), now);
    unawaited(ref.read(widgetServiceProvider).refreshToday());

    final entry = UndoEntry(rows: rows, clientId: transaction.clientId);
    _timer?.cancel();
    state = entry;
    _timer = Timer(ref.read(undoWindowProvider), () {
      if (state == entry) state = null;
    });
    return entry;
  }

  Future<void> undo() async {
    final entry = state;
    if (entry == null) return;

    _timer?.cancel();
    _timer = null;
    state = null;

    final database = ref.read(databaseProvider);
    final now = ref.read(clockProvider)();
    await database.transactionDao.restoreRows(entry.rows, now);
    unawaited(ref.read(widgetServiceProvider).refreshToday());
    await ref
        .read(analyticsProvider)
        .capture('capture_edited', properties: const {'action': 'undo_delete'});
    unawaited(ref.read(syncEngineProvider).pushEdits());
  }

  void dismiss() {
    _timer?.cancel();
    _timer = null;
    state = null;
  }
}

final undoControllerProvider = NotifierProvider<UndoController, UndoEntry?>(
  UndoController.new,
);

Future<void> deleteTransactionWithUndo(
  BuildContext context,
  WidgetRef ref,
  Transaction transaction,
) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final messenger = ScaffoldMessenger.of(context);
  final entry = await container
      .read(undoControllerProvider.notifier)
      .deleteTransaction(transaction);
  if (entry == null || !context.mounted) return;

  await container
      .read(analyticsProvider)
      .capture('capture_edited', properties: const {'action': 'delete'});
  showUndoSnackBar(messenger, container, entry);
}

void showUndoSnackBar(
  ScaffoldMessengerState messenger,
  ProviderContainer container,
  UndoEntry entry,
) {
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(
        entry.isBatch
            ? 'Semua transaksi di kalimat itu dihapus.'
            : 'Transaksi dihapus.',
      ),
      duration: container.read(undoWindowProvider),
      action: SnackBarAction(
        label: entry.isBatch ? 'Urungkan semua' : 'Urungkan',
        onPressed: () {
          unawaited(container.read(undoControllerProvider.notifier).undo());
        },
      ),
    ),
  );
}
