import { assertEquals, assertRejects } from "jsr:@std/assert@1";
import { callParseLlmWithUsage, LlmError } from "./llm.ts";

const originalFetch = globalThis.fetch;

function mockResponse(content: unknown, ok = true, status = 200): Response {
  return new Response(
    JSON.stringify({
      choices: [{ message: { content: JSON.stringify(content) } }],
      usage: { prompt_tokens: 11, completion_tokens: 22 },
    }),
    {
      status,
      headers: { "content-type": "application/json" },
      statusText: ok ? "OK" : "Error",
    },
  );
}

Deno.test("callParseLlmWithUsage mengembalikan item valid", async () => {
  Deno.env.set("LLM_API_KEY", "test-key");
  Deno.env.set("LLM_BASE_URL", "https://llm.test/v1");
  Deno.env.set("LLM_MODEL", "test-model");

  globalThis.fetch = () =>
    Promise.resolve(
      mockResponse({
        items: [{
          index: 0,
          kind: "expense",
          category_id: null,
          wallet_id: null,
          note: "makan siang",
          occurred_at: "2026-12-09T12:00:00+07:00",
          confidence: 0.9,
        }],
      }),
    );

  try {
    const result = await callParseLlmWithUsage({
      text: "makan siang 25rb",
      now: "2026-12-09T12:00:00+07:00",
      categories: [],
      wallets: [],
    });

    assertEquals(result.result.items[0].note, "makan siang");
    assertEquals(result.inputTokens, 11);
    assertEquals(result.outputTokens, 22);
    assertEquals(result.model, "test-model");
  } finally {
    globalThis.fetch = originalFetch;
  }
});

Deno.test("callParseLlmWithUsage menolak schema invalid", async () => {
  Deno.env.set("LLM_API_KEY", "test-key");

  globalThis.fetch = () =>
    Promise.resolve(
      mockResponse({
        items: [{
          index: 0,
          category_id: null,
          wallet_id: null,
          note: "tanpa kind",
          occurred_at: "2026-12-09T12:00:00+07:00",
          confidence: 0.9,
        }],
      }),
    );

  try {
    await assertRejects(
      () =>
        callParseLlmWithUsage({
          text: "makan 25rb",
          now: "2026-12-09T12:00:00+07:00",
          categories: [],
          wallets: [],
        }),
      LlmError,
    );
  } finally {
    globalThis.fetch = originalFetch;
  }
});

Deno.test("callParseLlmWithUsage melempar error HTTP 5xx", async () => {
  Deno.env.set("LLM_API_KEY", "test-key");

  globalThis.fetch = () =>
    Promise.resolve(mockResponse({ error: "down" }, false, 503));

  try {
    await assertRejects(
      () =>
        callParseLlmWithUsage({
          text: "makan 25rb",
          now: "2026-12-09T12:00:00+07:00",
          categories: [],
          wallets: [],
        }),
      LlmError,
    );
  } finally {
    globalThis.fetch = originalFetch;
  }
});
