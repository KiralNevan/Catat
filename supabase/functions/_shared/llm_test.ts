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

Deno.test("callParseLlmWithUsage mengirim payload ringkas parse-v3", async () => {
  Deno.env.set("LLM_API_KEY", "test-key");
  Deno.env.set("LLM_BASE_URL", "https://llm.test/v1");
  Deno.env.set("LLM_MODEL", "test-model");

  const categoryId = "11111111-1111-4111-8111-111111111111";
  const walletId = "22222222-2222-4222-8222-222222222222";
  let requestBody: Record<string, unknown> | null = null;
  globalThis.fetch = (_input, init) => {
    requestBody = JSON.parse(String(init?.body));
    return Promise.resolve(
      mockResponse({
        items: [{
          index: 0,
          kind: "expense",
          category_id: categoryId,
          wallet_id: walletId,
          note: "es teh manis hangat",
          occurred_at: "2026-12-09T12:00:00+07:00",
          confidence: 0.95,
        }],
      }),
    );
  };

  try {
    const result = await callParseLlmWithUsage({
      text: "es teh manis hangat 5000 gopay",
      now: "2026-12-09T12:00:00+07:00",
      categories: [{
        id: categoryId,
        name: "Makanan",
        kind: "expense",
        sort_order: 10,
      } as { id: string; name: string; kind: string }],
      wallets: [{ id: walletId, name: "E-wallet", is_default: true } as {
        id: string;
        name: string;
      }],
      sessionId: "session-rahasia",
    });

    assertEquals(requestBody !== null, true);
    const messages = requestBody!.messages as Array<{
      role: string;
      content: string;
    }>;
    const userPayload = JSON.parse(messages[1].content) as Record<
      string,
      unknown
    >;
    const categories = userPayload.categories as Array<Record<string, unknown>>;
    const wallets = userPayload.wallets as Array<Record<string, unknown>>;
    assertEquals(userPayload.sessionId, undefined);
    assertEquals(categories, [{
      id: categoryId,
      name: "Makanan",
      kind: "expense",
    }]);
    assertEquals(wallets, [{ id: walletId, name: "E-wallet" }]);
    assertEquals(requestBody!.temperature, 0);
    assertEquals(result.promptVersion, "parse-v3");
  } finally {
    globalThis.fetch = originalFetch;
  }
});
