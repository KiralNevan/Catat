import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/llm_consent.dart';
import '../../core/auth/llm_consent_provider.dart';
import '../../core/db/app_database.dart';
import '../../core/parser/amount_parser.dart';
import '../../core/parser/category_matcher.dart';
import '../../core/parser/wallet_matcher.dart';
import '../../core/sync/sync_providers.dart';
import '../../core/widgets/widget_service.dart';
import '../notifications/reminder_service.dart';

class CaptureViewState {
  const CaptureViewState({this.sending = false, this.error});

  final bool sending;
  final String? error;

  CaptureViewState copyWith({
    bool? sending,
    String? error,
    bool clearError = false,
  }) {
    return CaptureViewState(
      sending: sending ?? this.sending,
      error: clearError ? null : error ?? this.error,
    );
  }
}

class CaptureController extends Notifier<CaptureViewState> {
  @override
  CaptureViewState build() => const CaptureViewState();

  Future<bool> submit(String rawText, {String source = 'text'}) async {
    final text = rawText.trim();
    if (text.isEmpty) {
      state = state.copyWith(error: 'Tulis dulu catatannya.');
      return false;
    }
    if (text.length > 500) {
      state = state.copyWith(error: 'Maksimal 500 karakter.');
      return false;
    }

    final amounts = extractAmounts(text);
    if (amounts.isEmpty) {
      state = state.copyWith(
        error: 'Nominal belum ketemu. Coba tulis seperti "makan 25rb".',
      );
      return false;
    }
    if (amounts.length > 10) {
      state = state.copyWith(error: 'Maksimal 10 transaksi per kalimat.');
      return false;
    }

    state = const CaptureViewState(sending: true);

    try {
      final database = ref.read(databaseProvider);
      final sync = ref.read(syncEngineProvider);
      final uuid = ref.read(uuidProvider);
      final now = ref.read(clockProvider)();
      final clientId = uuid.v4();
      final allowLlm = ref.read(llmConsentProvider) == LlmConsent.granted;
      final segments = splitCaptureSegments(text);
      final categories = await database.categoryDao.all();
      final rules = await database.merchantRuleDao.all();
      final walletRules = await database.walletRuleDao.all();
      final wallets = await database.walletDao.all();
      final defaultWallet = await database.walletDao.defaultWallet();

      await database.pendingCaptureDao.insertCapture(
        PendingCapturesCompanion.insert(
          clientId: clientId,
          content: text,
          createdAt: now,
          nextAttemptAt: now,
          source: Value(source),
        ),
      );

      final rows = <TransactionsCompanion>[];
      for (var index = 0; index < amounts.length; index++) {
        final segment = segments.length == amounts.length
            ? segments[index]
            : text;
        final cleaned = stripWalletMentions(
          noteFromText(segment),
          wallets,
          rules: walletRules,
        );
        final noteSource = cleaned.isEmpty ? segment : cleaned;
        final note = noteSource.length > 120
            ? noteSource.substring(0, 120)
            : noteSource;
        final categoryText = stripWalletMentions(
          segment,
          wallets,
          rules: walletRules,
        );
        final match = matchCategoryDetailed(categoryText, rules, categories);
        final walletId =
            matchWallet(segment, wallets, rules: walletRules) ??
            defaultWallet?.id;
        rows.add(
          TransactionsCompanion.insert(
            id: uuid.v4(),
            clientId: clientId,
            itemIndex: Value(index),
            amount: amounts[index].value,
            kind: Value(match?.kind ?? 'expense'),
            categoryId: Value(match?.categoryId),
            walletId: Value(walletId),
            note: Value(note),
            rawText: Value(text),
            occurredAt: now,
            status: Value(allowLlm ? 'pending' : 'needs_review'),
            source: Value(source),
            createdAt: now,
            updatedAt: now,
            syncStatus: const Value('pending'),
          ),
        );
      }
      await database.transactionDao.insertAll(rows);
      unawaited(ref.read(widgetServiceProvider).refreshToday());
      unawaited(ref.read(reminderServiceProvider).onCapture(now));
      // Simpan lokal dulu supaya UI langsung responsif. Sinkronisasi/AI
      // berjalan di belakang; kartu berubah saat hasil server datang.
      if (allowLlm) {
        unawaited(sync.pushPending());
      } else {
        unawaited(sync.pushEdits());
      }
      state = const CaptureViewState();
      return true;
    } catch (_) {
      state = const CaptureViewState(
        error: 'Gagal menyimpan catatan. Coba lagi.',
      );
      return false;
    }
  }

  void clearError() {
    if (state.error != null) {
      state = state.copyWith(clearError: true);
    }
  }
}

final captureControllerProvider =
    NotifierProvider<CaptureController, CaptureViewState>(
      CaptureController.new,
    );
