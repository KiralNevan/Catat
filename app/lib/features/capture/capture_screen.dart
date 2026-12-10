import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/bootstrap_controller.dart';
import '../../core/auth/llm_consent.dart';
import '../../core/auth/llm_consent_provider.dart';
import '../../core/input/capture_intent.dart';
import '../../core/sync/sync_engine.dart';
import '../../core/sync/sync_providers.dart';
import '../../core/theme/spacing.dart';
import '../../core/widgets/error_banner.dart';
import '../../core/widgets/llm_consent_sheet.dart';
import '../../core/widgets/primary_button.dart';
import '../onboarding/upgrade_account_sheet.dart';
import '../transactions/widgets/transaction_history_list.dart';
import 'capture_controller.dart';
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

    final ok = await ref
        .read(captureControllerProvider.notifier)
        .submit(_input.text, source: _inputSource);
    if (!ok || !mounted) return;

    _input.clear();
    _inputSource = 'text';
    _scrollToLatest();
    final count = await ref.read(databaseProvider).transactionDao.count();
    if (!mounted) return;
    await maybeShowUpgradeSheet(context, ref, transactionCount: count);
  }

  Future<void> _openVoice() async {
    final text = await showVoiceSheet(context);
    if (!mounted || text == null || text.trim().isEmpty) return;
    _inputSource = 'voice';
    _input.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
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
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              0,
            ),
            child: _Composer(
              input: _input,
              focusNode: _focus,
              sending: captureState.sending,
              onSubmit: _submit,
              onVoice: _openVoice,
            ),
          ),
          if (captureState.error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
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
                    AppSpacing.md,
                    AppSpacing.lg,
                    0,
                  ),
                  child: ErrorBanner(
                    message:
                        'Offline. Catatanmu aman di HP dan dikirim saat online.',
                  ),
                );
              }
              if (status == SyncStatus.error) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    0,
                  ),
                  child: ErrorBanner(
                    message: 'Gagal mengirim catatan. Coba lagi.',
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
              emptyTitle: 'Belum ada catatan hari ini',
              emptyMessage:
                  'Tulis satu kalimat di atas. Contoh: "makan siang 25rb".',
            ),
          ),
        ],
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.input,
    required this.focusNode,
    required this.sending,
    required this.onSubmit,
    required this.onVoice,
  });

  final TextEditingController input;
  final FocusNode focusNode;
  final bool sending;
  final VoidCallback onSubmit;
  final VoidCallback onVoice;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            TextField(
              controller: input,
              focusNode: focusNode,
              maxLength: 500,
              maxLines: 3,
              minLines: 1,
              enabled: !sending,
              textInputAction: TextInputAction.newline,
              decoration: const InputDecoration(
                hintText: 'Makan siang 25rb, ojol 18rb…',
                border: InputBorder.none,
                counterText: '',
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                IconButton(
                  onPressed: sending ? null : onVoice,
                  icon: const Icon(Icons.mic),
                  tooltip: 'Catat suara',
                ),
                IconButton(
                  onPressed: null,
                  icon: const Icon(Icons.photo_camera_outlined),
                  tooltip: 'Scan struk (V1.2)',
                ),
                const Spacer(),
                SizedBox(
                  width: 152,
                  child: PrimaryButton(
                    label: 'Simpan',
                    loading: sending,
                    onPressed: onSubmit,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
