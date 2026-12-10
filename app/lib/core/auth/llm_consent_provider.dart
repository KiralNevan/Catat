import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'bootstrap_controller.dart';
import 'llm_consent.dart';

/// Keputusan consent yang aktif. `unknown` berarti pengguna belum memilih.
final llmConsentProvider = Provider<LlmConsent>((ref) {
  return ref.watch(bootstrapProvider).value?.llmConsent ?? LlmConsent.unknown;
});
