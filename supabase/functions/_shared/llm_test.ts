import { assertEquals, assertRejects } from "jsr:@std/assert@1";
import {
  callParseLlmWithUsage,
  DEFAULT_LLM_TIMEOUT_MS,
  LlmError,
  resolveLlmTimeoutMs,
} from "./llm.ts";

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

const baseInput = {
  text: "makan 25rb",
  now: "2026-12-09T12:00:00+07:00",
  categories: [],
  wallets: [],
};

Deno.test("callParseLlmWithUsage tidak retry HTTP 4xx", async () => {
  Deno.env.set("LLM_API_KEY", "test-key");
  let calls = 0;
  globalThis.fetch = () => {
    calls++;
    return Promise.resolve(mockResponse({ error: "bad" }, false, 400));
  };

  try {
    const error = await assertRejects(
      () => callParseLlmWithUsage(baseInput),
      LlmError,
    );
    assertEquals(calls, 1);
    assertEquals((error as LlmError).code, "llm_http_400");
    assertEquals((error as LlmError).status, 400);
  } finally {
    globalThis.fetch = originalFetch;
  }
});

Deno.test("callParseLlmWithUsage retry sekali untuk HTTP 5xx", async () => {
  Deno.env.set("LLM_API_KEY", "test-key");
  let calls = 0;
  globalThis.fetch = () => {
    calls++;
    return Promise.resolve(mockResponse({ error: "down" }, false, 503));
  };

  try {
    const error = await assertRejects(
      () => callParseLlmWithUsage(baseInput),
      LlmError,
    );
    assertEquals(calls, 2);
    assertEquals((error as LlmError).code, "llm_http_503");
  } finally {
    globalThis.fetch = originalFetch;
  }
});

Deno.test("callParseLlmWithUsage retry sekali untuk timeout", async () => {
  Deno.env.set("LLM_API_KEY", "test-key");
  let calls = 0;
  globalThis.fetch = () => {
    calls++;
    return Promise.reject(
      new DOMException("The operation timed out.", "TimeoutError"),
    );
  };

  try {
    const error = await assertRejects(
      () => callParseLlmWithUsage(baseInput),
      LlmError,
    );
    assertEquals(calls, 2);
    assertEquals((error as LlmError).code, "llm_timeout");
    assertEquals(typeof (error as LlmError).latencyMs, "number");
  } finally {
    globalThis.fetch = originalFetch;
  }
});

Deno.test("callParseLlmWithUsage tidak retry respons schema invalid", async () => {
  Deno.env.set("LLM_API_KEY", "test-key");
  let calls = 0;
  globalThis.fetch = () => {
    calls++;
    return Promise.resolve(mockResponse({ items: "bukan-array" }));
  };

  try {
    const error = await assertRejects(
      () => callParseLlmWithUsage(baseInput),
      LlmError,
    );
    assertEquals(calls, 1);
    assertEquals((error as LlmError).code, "llm_invalid_response");
  } finally {
    globalThis.fetch = originalFetch;
  }
});

Deno.test("resolveLlmTimeoutMs default 6 detik dan memvalidasi env", () => {
  assertEquals(DEFAULT_LLM_TIMEOUT_MS, 6000);
  assertEquals(resolveLlmTimeoutMs(undefined), 6000);
  assertEquals(resolveLlmTimeoutMs("4500"), 4500);
  assertEquals(resolveLlmTimeoutMs("abc"), 6000);
  assertEquals(resolveLlmTimeoutMs("100"), 6000);
  assertEquals(resolveLlmTimeoutMs("999999"), 6000);
});

Deno.test("callParseLlmWithUsage mengirim payload ringkas parse-v4", async () => {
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
    assertEquals(result.promptVersion, "parse-v4");
  } finally {
    globalThis.fetch = originalFetch;
  }
});
