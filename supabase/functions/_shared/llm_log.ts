import type { LlmInvocation } from "./llm.ts";
import type { LlmParseResult } from "./schema.ts";

export type ParseSource = "rule" | "llm" | "fallback";

export type LlmRequestRecord = {
  user_id: string;
  fn: string;
  prompt_version: string;
  model: string;
  input_tokens: number | null;
  output_tokens: number | null;
  latency_ms: number;
  ok: boolean;
  category_source: ParseSource | null;
  wallet_source: ParseSource | null;
  error_code: string | null;
};

export type LlmRequestMetadata = {
  categorySource?: ParseSource | null;
  walletSource?: ParseSource | null;
  errorCode?: string | null;
};

export function toLlmRequestRecord(
  userId: string,
  fn: string,
  invocation: LlmInvocation,
  ok = true,
  metadata: LlmRequestMetadata = {},
): LlmRequestRecord {
  return {
    user_id: userId,
    fn,
    prompt_version: invocation.promptVersion,
    model: invocation.model,
    input_tokens: invocation.inputTokens,
    output_tokens: invocation.outputTokens,
    latency_ms: invocation.latencyMs,
    ok,
    category_source: metadata.categorySource ?? null,
    wallet_source: metadata.walletSource ?? null,
    error_code: metadata.errorCode ?? null,
  };
}

export function toLlmFailureRecord(params: {
  userId: string;
  fn: string;
  promptVersion: string;
  model: string;
  latencyMs: number;
  errorCode: string;
  categorySource: ParseSource | null;
  walletSource: ParseSource | null;
}): LlmRequestRecord {
  return {
    user_id: params.userId,
    fn: params.fn,
    prompt_version: params.promptVersion,
    model: params.model,
    input_tokens: null,
    output_tokens: null,
    latency_ms: params.latencyMs,
    ok: false,
    category_source: params.categorySource,
    wallet_source: params.walletSource,
    error_code: params.errorCode,
  };
}

/**
 * Ringkasan sumber keputusan per request (bukan per item):
 * - kategori: "fallback" bila ada item tanpa rule yang tetap tanpa kategori,
 *   "llm" bila LLM mengisi kategori, "rule" bila semua dari rule.
 * - dompet: "rule" bila semua dompet cocok deterministik, "llm" bila LLM
 *   mengisi dompet yang belum cocok, "fallback" bila memakai default/gagal.
 * Tidak menyimpan teks, nominal, atau nama merchant.
 */
export function summarizeParseSources(params: {
  llm: LlmParseResult | null;
  forcedCategoryIds: Array<string | null>;
  forcedWalletIds: Array<string | null>;
}): { categorySource: ParseSource; walletSource: ParseSource } {
  let categoryFromLlm = false;
  let categoryFallback = false;
  let walletFromLlm = false;

  for (let index = 0; index < params.forcedCategoryIds.length; index++) {
    const llmItem = findLlmItem(params.llm, index);
    if (params.forcedCategoryIds[index] === null) {
      if (params.llm !== null && (llmItem?.category_id ?? null) !== null) {
        categoryFromLlm = true;
      } else {
        categoryFallback = true;
      }
    }
    if (params.forcedWalletIds[index] === null) {
      if (params.llm !== null && (llmItem?.wallet_id ?? null) !== null) {
        walletFromLlm = true;
      }
    }
  }

  const categorySource: ParseSource = categoryFallback
    ? "fallback"
    : categoryFromLlm
    ? "llm"
    : "rule";
  const walletAllRule = params.forcedWalletIds.every((id) => id !== null);
  const walletSource: ParseSource = walletAllRule
    ? "rule"
    : walletFromLlm
    ? "llm"
    : "fallback";

  return { categorySource, walletSource };
}

function findLlmItem(llm: LlmParseResult | null, index: number) {
  if (llm === null) return undefined;
  return llm.items.find((item) => item.index === index) ?? llm.items[index];
}
