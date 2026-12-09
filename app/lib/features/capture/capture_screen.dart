import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/finance.dart';
import '../../core/sync/sync_engine.dart';
import '../../core/sync/sync_providers.dart';
import '../../core/theme/spacing.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_banner.dart';
import '../../core/widgets/money_text.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/transaction_card.dart';
import '../onboarding/upgrade_account_sheet.dart';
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
  String _inputSource = 'text';

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final ok = await ref.read(captureControllerProvider.notifier).submit(
          _input.text,
          source: _inputSource,
        );
    if (!ok || !mounted) return;

    _input.clear();
    _inputSource = 'text';
    await _scrollToLatest();
    final count = await ref.read(databaseProvider).transactionDao.count();
    if (!mounted) return;
    await maybeShowUpgradeSheet(
      context,
      ref,
      transactionCount: count,
    );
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

  Future<void> _scrollToLatest() async {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final captureState = ref.watch(captureControllerProvider);
    final transactions = ref.watch(todayTransactionsProvider);
    final syncStatus = ref.watch(syncEngineProvider).status;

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
                    message: 'Offline. Catatanmu aman di HP dan dikirim saat online.',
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
            child: transactions.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => Center(
                child: Text(
                  'Gagal memuat catatan.',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return const EmptyState(
                    icon: Icons.edit_note,
                    title: 'Belum ada catatan hari ini',
                    message: 'Tulis satu kalimat di atas. Contoh: "makan siang 25rb".',
                  );
                }
                final total = items
                    .where((item) => item.kind == 'expense')
                    .fold<int>(0, (sum, item) => sum + item.amount);
                return ListView(
                  controller: _scroll,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    Row(
                      children: [
                        Text('Hari ini', style: theme.textTheme.titleMedium),
                        const Spacer(),
                        MoneyText(
                          -total,
                          style: theme.textTheme.titleMedium,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    for (final item in items) ...[
                      TransactionCard(
                        amount: item.amount,
                        note: item.note ?? item.rawText ?? 'Catatan',
                        categoryName: item.categoryId == null
                            ? 'Tanpa kategori'
                            : 'Terkategori',
                        status: TransactionStatus.fromDb(item.status),
                        kind: TransactionKind.fromDb(item.kind),
                        occurredAt: item.occurredAt,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                  ],
                );
              },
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
    required this.sending,
    required this.onSubmit,
    required this.onVoice,
  });

  final TextEditingController input;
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
