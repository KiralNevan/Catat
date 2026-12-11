import 'package:flutter/material.dart';

import '../../../core/theme/colors.dart';
import '../../../core/theme/glass.dart';
import '../../../core/theme/spacing.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/primary_button.dart';

class CaptureComposer extends StatelessWidget {
  const CaptureComposer({
    super.key,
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
    final dark = GlassTokens.isDark(context);

    return GlassCard(
      radius: 24,
      blur: false,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: dark ? 0.08 : 0.38),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white.withValues(alpha: dark ? 0.12 : 0.55),
              ),
            ),
            child: TextField(
              controller: input,
              focusNode: focusNode,
              maxLength: 500,
              maxLines: 3,
              minLines: 1,
              enabled: !sending,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) {
                if (!sending) onSubmit();
              },
              decoration: InputDecoration(
                hintText: 'Bilang aja, misalnya: kopi 18rb…',
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                isDense: true,
                counterText: '',
                contentPadding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.sm,
                ),
                hintStyle: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant.withValues(
                    alpha: 0.8,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              IconButton.filled(
                onPressed: sending ? null : onVoice,
                tooltip: 'Bilang pakai suara',
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.coin,
                  foregroundColor: AppColors.ink,
                  minimumSize: const Size(46, 46),
                ),
                icon: const Icon(Icons.mic_none_rounded),
              ),
              const SizedBox(width: AppSpacing.xs),
              IconButton(
                onPressed: null,
                tooltip: 'Scan struk (V1.2)',
                icon: Icon(
                  Icons.photo_camera_outlined,
                  color: theme.colorScheme.onSurfaceVariant.withValues(
                    alpha: 0.55,
                  ),
                ),
              ),
              const Spacer(),
              SizedBox(
                width: 132,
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
    );
  }
}
