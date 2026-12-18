import { assertEquals } from "jsr:@std/assert@1";
import {
  summarizeParseSources,
  toLlmFailureRecord,
  toLlmRequestRecord,
} from "./llm_log.ts";
import type { LlmParseResult } from "./schema.ts";

const categoryId = "11111111-1111-4111-8111-111111111111";
const walletId = "22222222-2222-4222-8222-222222222222";

function llmResult(overrides: {
  category_id?: string | null;
  wallet_id?: string | null;
} = {}): LlmParseResult {
  return {
    items: [{
      index: 0,
      kind: "expense",
      category_id: overrides.category_id === undefined
        ? categoryId
        : overrides.category_id,
      wallet_id: overrides.wallet_id === undefined
        ? walletId
        : overrides.wallet_id,
      note: "makan",
      occurred_at: "2026-12-09T12:00:00+07:00",
      confidence: 0.9,
    }],
  };
}

Deno.test("toLlmRequestRecord mencatat metadata non-PII", () => {
  const record = toLlmRequestRecord(
    "user-1",
    "parse-transaction",
    {
      result: llmResult(),
      model: "test-model",
      promptVersion: "parse-v4",
      inputTokens: 100,
      outputTokens: 20,
      latencyMs: 250,
    },
    true,
    { categorySource: "llm", walletSource: "rule", errorCode: null },
  );

  assertEquals(record.ok, true);
  assertEquals(record.category_source, "llm");
  assertEquals(record.wallet_source, "rule");
  assertEquals(record.error_code, null);
  assertEquals(record.prompt_version, "parse-v4");
  assertEquals("text" in record, false);
});

Deno.test("toLlmFailureRecord mencatat error code tanpa token", () => {
  const record = toLlmFailureRecord({
    userId: "user-1",
    fn: "parse-transaction",
    promptVersion: "parse-v4",
    model: "test-model",
    latencyMs: 6000,
    errorCode: "llm_timeout",
    categorySource: "fallback",
    walletSource: "rule",
  });

  assertEquals(record.ok, false);
  assertEquals(record.latency_ms, 6000);
  assertEquals(record.error_code, "llm_timeout");
  assertEquals(record.input_tokens, null);
  assertEquals(record.output_tokens, null);
});

Deno.test("summarizeParseSources: kategori dari LLM, dompet dari rule", () => {
  const sources = summarizeParseSources({
    llm: llmResult(),
    forcedCategoryIds: [null],
    forcedWalletIds: [walletId],
  });
  assertEquals(sources.categorySource, "llm");
  assertEquals(sources.walletSource, "rule");
});

Deno.test("summarizeParseSources: fallback saat LLM null", () => {
  const sources = summarizeParseSources({
    llm: null,
    forcedCategoryIds: [null],
    forcedWalletIds: [null],
  });
  assertEquals(sources.categorySource, "fallback");
  assertEquals(sources.walletSource, "fallback");
});

Deno.test("summarizeParseSources: dompet LLM saat belum cocok", () => {
  const sources = summarizeParseSources({
    llm: llmResult(),
    forcedCategoryIds: [categoryId],
    forcedWalletIds: [null],
  });
  assertEquals(sources.categorySource, "rule");
  assertEquals(sources.walletSource, "llm");
});

Deno.test("summarizeParseSources: kategori LLM null tetap fallback", () => {
  const sources = summarizeParseSources({
    llm: llmResult({ category_id: null }),
    forcedCategoryIds: [null],
    forcedWalletIds: [walletId],
  });
  assertEquals(sources.categorySource, "fallback");
  assertEquals(sources.walletSource, "rule");
});
