import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/spacing.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/primary_button.dart';
import '../speech_service.dart';

Future<String?> showVoiceSheet(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    builder: (context) => const GlassSheet(child: VoiceSheet()),
  );
}

class VoiceSheet extends ConsumerStatefulWidget {
  const VoiceSheet({super.key});

  @override
  ConsumerState<VoiceSheet> createState() => _VoiceSheetState();
}

class _VoiceSheetState extends ConsumerState<VoiceSheet>
    with WidgetsBindingObserver {
  final _text = TextEditingController();
  late final SpeechService _speech;
  bool _listening = false;
  bool _hasError = false;
  String _error = '';
  double _level = 0;

  @override
  void initState() {
    super.initState();
    _speech = ref.read(speechServiceProvider);
    WidgetsBinding.instance.addObserver(this);
    unawaited(_start());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_speech.cancel());
    _text.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && _listening) {
      unawaited(_speech.cancel());
      if (mounted) {
        setState(() {
          _listening = false;
          _hasError = true;
          _error = 'Suara dibatalkan karena app pindah ke belakang.';
        });
      }
    }
  }

  Future<void> _start() async {
    setState(() {
      _hasError = false;
      _error = '';
      _listening = true;
    });
    try {
      await _speech.start(
        onPartial: (partial) {
          if (!mounted) return;
          _text.value = TextEditingValue(
            text: partial,
            selection: TextSelection.collapsed(offset: partial.length),
          );
        },
        onLevel: (level) {
          if (mounted) setState(() => _level = (level / 10).clamp(0, 1));
        },
        onError: (message) {
          if (!mounted) return;
          setState(() {
            _listening = false;
            _hasError = true;
            _error = _friendlySpeechError(message);
          });
        },
      );
    } on SpeechPermissionDenied {
      if (mounted) {
        setState(() {
          _listening = false;
          _hasError = true;
          _error =
              'Izin mikrofon belum aktif. Aktifkan izin mikrofon di pengaturan HP, lalu coba lagi.';
        });
      }
    } on SpeechUnavailable catch (error) {
      if (mounted) {
        setState(() {
          _listening = false;
          _hasError = true;
          _error = error.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _listening = false;
          _hasError = true;
          _error = 'Mikrofon tidak tersedia. Coba lagi.';
        });
      }
    }
  }

  String _friendlySpeechError(String message) {
    final code = message.toLowerCase();
    if (code.contains('timeout')) return 'Nggak kedengeran. Coba lagi, ya.';
    if (code.contains('no_match') ||
        code.contains('not_recognized') ||
        code.contains('no match')) {
      return 'Belum kedengeran. Coba bicara lebih dekat.';
    }
    if (code.contains('network')) return 'Sinyalnya lagi ngadat. Coba lagi.';
    if (code.contains('permission')) {
      return 'Izin mikrofon belum aktif. Aktifkan di pengaturan HP.';
    }
    return 'Suara belum kebaca. Coba lagi, ya.';
  }

  Future<void> _useText() async {
    final text = _text.text.trim();
    if (text.isEmpty) {
      setState(() {
        _hasError = true;
        _error = 'Belum ada suara yang dikenali. Coba bicara lagi.';
      });
      return;
    }
    final finalText = await _speech.stop();
    if (!mounted) return;
    Navigator.of(context).pop((finalText.isEmpty ? text : finalText).trim());
  }

  Future<void> _cancel() async {
    await _speech.cancel();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Bilang pakai suara',
                      style: theme.textTheme.headlineMedium,
                    ),
                  ),
                  IconButton(
                    onPressed: _cancel,
                    icon: const Icon(Icons.close),
                    tooltip: 'Tutup',
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Center(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    color: _hasError
                        ? scheme.errorContainer
                        : scheme.primaryContainer,
                    shape: BoxShape.circle,
                    boxShadow: _listening
                        ? [
                            BoxShadow(
                              color: scheme.primary.withValues(
                                alpha: 0.2 + _level * 0.4,
                              ),
                              blurRadius: 24,
                              spreadRadius: 4 + _level * 12,
                            ),
                          ]
                        : null,
                  ),
                  child: Icon(
                    _hasError ? Icons.mic_off : Icons.mic,
                    size: 40,
                    color: _hasError
                        ? scheme.onErrorContainer
                        : scheme.onPrimaryContainer,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                _hasError
                    ? 'Butuh bantuan?'
                    : _listening
                    ? 'Mendengarkan…'
                    : 'Selesai',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
              if (_hasError) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _error,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.error,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              TextField(
                controller: _text,
                maxLines: 3,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: 'Transkrip',
                  hintText: 'Hasil suara muncul di sini, bisa diedit dulu.',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              PrimaryButton(
                label: _hasError && _text.text.trim().isEmpty
                    ? 'Coba lagi'
                    : 'Gunakan teks',
                onPressed: _hasError && _text.text.trim().isEmpty
                    ? _start
                    : _useText,
              ),
              TextButton(onPressed: _cancel, child: const Text('Batal')),
            ],
          ),
        ),
      ),
    );
  }
}
