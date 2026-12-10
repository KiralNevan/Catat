import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/bootstrap_controller.dart';
import '../../core/auth/llm_consent.dart';
import '../../core/auth/llm_consent_provider.dart';
import '../../core/input/capture_intent.dart';
import '../../core/parser/amount_parser.dart';
import '../../core/sync/sync_engine.dart';
import '../../core/sync/sync_providers.dart';
import '../../core/theme/spacing.dart';
import '../../core/widgets/error_banner.dart';
import '../../core/widgets/llm_consent_sheet.dart';
import '../../core/widgets/money_text.dart';
import '../onboarding/upgrade_account_sheet.dart';
import '../transactions/widgets/transaction_history_list.dart';
import 'capture_controller.dart';
import 'widgets/capture_composer.dart';
import 'widgets/today_total_card.dart';
import 'widgets/voice_sheet.dart';

class CaptureScreen extends ConsumerStatefulWidget {
  const CaptureScreen({super.key});

  @override
  ConsumerState<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends ConsumerState<CaptureScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _focus = FocusNode();
  String _inputSource = 'text';
  String? _lastLinkMode;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final intent = ref.read(captureIntentProvider);
      if (intent != null) _handleIntent(intent);
    });
  }

  String? _currentLinkMode(BuildContext context) {
    try {
      return GoRouterState.of(context).uri.queryParameters['mode'];
    } catch (_) {
      // CaptureScreen juga dipakai di widget test tanpa GoRouter.
      return null;
    }
  }

  void _handleIntent(CaptureIntent intent) {
    ref.read(captureIntentProvider.notifier).clear();
    if (!mounted) return;
    if (intent == CaptureIntent.voice) {
      unawaited(_openVoice());
    } else {
      _focus.requestFocus();
    }
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (ref.read(llmConsentProvider) == LlmConsent.unknown) {
      final decision = await showLlmConsentSheet(context);
      if (!mounted) return;
      if (decision != null) {
        await ref
            .read(bootstrapProvider.notifier)
            .setLlmConsent(decision == LlmConsent.granted);
      }
    }

    final raw = _input.text;
    final ok = await ref
        .read(captureControllerProvider.notifier)
        .submit(raw, source: _inputSource);
    if (!ok || !mounted) return;

    final amounts = extractAmounts(raw);
    final total = amounts.fold<int>(0, (sum, item) => sum + item.value);
    _input.clear();
    _inputSource = 'text';
    _scrollToLatest();
    if (total > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Udah masuk. ${MoneyText(total).formatted}.'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
    final count = await ref.read(databaseProvider).transactionDao.count();
    if (!mounted) return;
    await maybeShowUpgradeSheet(context, ref, transactionCount: count);
  }

  bool _voiceSheetOpen = false;

  Future<void> _openVoice() async {
    // Deep link widget bisa masuk lewat dua jalur (initial link dan stream),
    // jadi jaga agar sheet suara tidak terbuka dua kali berturut-turut.
    if (_voiceSheetOpen) return;
    _voiceSheetOpen = true;
    try {
      final text = await showVoiceSheet(context);
      if (!mounted || text == null || text.trim().isEmpty) return;
      _inputSource = 'voice';
      _input.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
      // Satu tap dari sheet suara langsung menyimpan; tidak perlu tekan
      // Simpan lagi di layar Catat.
      await _submit();
    } finally {
      _voiceSheetOpen = false;
    }
  }

  void _scrollToLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final captureState = ref.watch(captureControllerProvider);
    final syncStatus = ref.watch(syncEngineProvider).status;
    ref.listen(captureIntentProvider, (previous, next) {
      if (next != null) _handleIntent(next);
    });

    final linkMode = _currentLinkMode(context);
    if (linkMode != null && linkMode != _lastLinkMode) {
      _lastLinkMode = linkMode;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _handleIntent(
          linkMode == 'voice' ? CaptureIntent.voice : CaptureIntent.keyboard,
        );
      });
    }

    return SafeArea(
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              0,
            ),
            child: TodayTotalCard(),
          ),
          if (captureState.error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                0,
              ),
              child: ErrorBanner(
                message: captureState.error!,
                onRetry: () {
                  ref.read(captureControllerProvider.notifier).clearError();
                  _submit();
                },
              ),
            ),
          StreamBuilder<SyncStatus>(
            stream: syncStatus,
            initialData: SyncStatus.idle,
            builder: (context, snapshot) {
              final status = snapshot.data ?? SyncStatus.idle;
              if (status == SyncStatus.offline) {
                return const Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.sm,
                    AppSpacing.lg,
                    0,
                  ),
                  child: ErrorBanner(
                    message:
                        'Lagi offline. Catatanmu aman di HP, nanti dikirim.',
                  ),
                );
              }
              if (status == SyncStatus.error) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.sm,
                    AppSpacing.lg,
                    0,
                  ),
                  child: ErrorBanner(
                    message: 'Sinyalnya lagi ngadat. Catatanmu aman di HP.',
                    onRetry: () => ref.read(syncEngineProvider).pushPending(),
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),
          Expanded(
            child: TransactionHistoryList(
              scrollController: _scroll,
              hideTodayHeader: true,
              emptyTitle: 'Masih adem, belum ada catatan',
              emptyMessage: 'Bilang aja: "makan siang 25rb" atau "kopi 18rb".',
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: CaptureComposer(
              input: _input,
              focusNode: _focus,
              sending: captureState.sending,
              onSubmit: _submit,
              onVoice: _openVoice,
            ),
          ),
        ],
      ),
    );
  }
}
