import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/analytics/analytics.dart';
import '../../core/auth/bootstrap_controller.dart';
import '../../core/auth/profile.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/glass.dart';
import '../../core/theme/spacing.dart';
import '../../core/widgets/brand.dart';
import 'onboarding_controller.dart';
import 'widgets/intro_page.dart';
import 'widgets/reminder_picker.dart';
import 'widgets/sample_chip.dart';
import 'widgets/tone_selector.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  late final OnboardingController _controller;
  late final TextEditingController _sampleField;
  final _pageController = PageController();
  int _page = 0;
  bool _saving = false;
  String? _error;

  static const _samples = ['makan siang 25rb', 'ojol 18rb', 'kopi 20rb'];

  @override
  void initState() {
    super.initState();
    final data = ref.read(bootstrapProvider).value;
    _controller = OnboardingController(
      initialTone: data?.profile.tone ?? ProfileTone.santai,
      initialReminderHour: data?.reminderHour ?? 20,
    );
    _sampleField = TextEditingController();
    unawaited(ref.read(analyticsProvider).capture('onboarding_started'));
  }

  @override
  void dispose() {
    _controller.dispose();
    _sampleField.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _next() {
    if (_page < 2) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
      return;
    }
    unawaited(_complete());
  }

  Future<void> _complete() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(bootstrapProvider.notifier)
          .completeOnboarding(
            tone: _controller.tone,
            reminderHour: _controller.reminderHour,
          );
      await ref
          .read(analyticsProvider)
          .capture(
            'onboarding_completed',
            properties: {
              'tone': _controller.tone.dbValue,
              'reminder_hour': _controller.reminderHour,
            },
          );
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Gagal menyiapkan akun. Coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.lg,
                AppSpacing.xl,
                0,
              ),
              child: Row(
                children: [
                  const BrandWordmark(fontSize: 20),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.6),
                      ),
                    ),
                    child: Text(
                      '${_page + 1}/3',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.sm,
                  AppSpacing.xl,
                  0,
                ),
                child: Text(
                  _error!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (page) => setState(() => _page = page),
                children: [
                  IntroPage(
                    mascot: AjaPose.wave,
                    title: 'Bilang aja, nanti aku catat.',
                    subtitle:
                        'Catat pengeluaran cukup lewat chat atau suara. Nominal dihitung di HP, kategori dibantu AI kalau kamu izinkan.',
                    onNext: _next,
                  ),
                  IntroPage(
                    mascot: AjaPose.happy,
                    title: 'Coba dulu, santai aja.',
                    subtitle:
                        'Pilih contoh atau tulis sendiri. Nggak perlu daftar buat mulai.',
                    onNext: _next,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: _sampleField,
                          maxLength: 500,
                          maxLines: 2,
                          onChanged: _controller.setSampleText,
                          decoration: const InputDecoration(
                            hintText: 'Contoh: makan siang 25rb',
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: [
                            for (final sample in _samples)
                              SampleChip(
                                label: sample,
                                selected: _sampleField.text == sample,
                                onTap: () {
                                  setState(() {
                                    _sampleField.text = sample;
                                    _sampleField.selection =
                                        TextSelection.collapsed(
                                          offset: sample.length,
                                        );
                                  });
                                  _controller.setSampleText(sample);
                                },
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IntroPage(
                    mascot: AjaPose.thinking,
                    title: 'Mau diajak ngomong kayak gimana?',
                    subtitle:
                        'Pilih nada yang paling nyaman. Bisa diubah kapan saja di Profil.',
                    onNext: _next,
                    nextLabel: _saving ? 'Menyiapkan…' : 'Mulai bilang',
                    loading: _saving,
                    child: Column(
                      children: [
                        ToneSelector(
                          selected: _controller.tone,
                          onChanged: _controller.setTone,
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        ReminderPicker(
                          hour: _controller.reminderHour,
                          onChanged: _controller.setReminderHour,
                        ),
                        const ReminderHint(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < 3; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == _page ? 20 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: i == _page
                            ? AppColors.coin
                            : Colors.white.withValues(
                                alpha: GlassTokens.isDark(context) ? 0.18 : 0.5,
                              ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
