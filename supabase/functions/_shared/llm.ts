import { type LlmParseResult, LlmParseSchema } from "./schema.ts";
import { PARSE_PROMPT_VERSION, PARSE_SYSTEM_PROMPT } from "./prompt.ts";

export const DEFAULT_LLM_TIMEOUT_MS = 6000;
export const MAX_LLM_ATTEMPTS = 2;

export type ParseLlmInput = {
  text: string;
  now: string;
  categories: Array<{ id: string; name: string; kind: string }>;
  wallets: Array<{ id: string; name: string }>;
  sessionId?: string;
};

/** Payload minimal untuk model: tanpa sessionId/field internal lain. */
export function buildParseLlmPayload(input: ParseLlmInput): string {
  return JSON.stringify({
    now: input.now,
    text: input.text,
    categories: input.categories.map(({ id, name, kind }) => ({
      id,
      name,
      kind,
    })),
    wallets: input.wallets.map(({ id, name }) => ({ id, name })),
  });
}

export type LlmInvocation = {
  result: LlmParseResult;
  model: string;
  promptVersion: string;
  inputTokens: number | null;
  outputTokens: number | null;
  latencyMs: number;
};

export class LlmError extends Error {
  latencyMs = 0;

  constructor(
    public readonly code: string,
    public readonly status?: number,
    message = code,
  ) {
    super(message);
    this.name = "LlmError";
  }
}

export function resolveLlmTimeoutMs(
  raw: string | undefined = Deno.env.get("LLM_TIMEOUT_MS"),
): number {
  if (!raw) return DEFAULT_LLM_TIMEOUT_MS;
  const parsed = Number(raw);
  if (!Number.isFinite(parsed) || parsed < 500 || parsed > 30000) {
    return DEFAULT_LLM_TIMEOUT_MS;
  }
  return Math.floor(parsed);
}

/** Retry hanya untuk timeout dan HTTP 5xx; 4xx dan respons invalid tidak. */
export function isRetryableLlmError(error: unknown): boolean {
  if (!(error instanceof LlmError)) return false;
  if (error.code === "llm_timeout") return true;
  return error.status !== undefined && error.status >= 500;
}

function normalizeLlmError(error: unknown): LlmError {
  if (error instanceof LlmError) return error;
  const name = error instanceof Error ? error.name : "";
  if (name === "TimeoutError" || name === "AbortError") {
    return new LlmError("llm_timeout");
  }
  return new LlmError("llm_unavailable");
}

export async function callParseLlm(
  input: ParseLlmInput,
): Promise<LlmParseResult> {
  const invocation = await callParseLlmWithUsage(input);
  return invocation.result;
}

export async function callParseLlmWithUsage(
  input: ParseLlmInput,
): Promise<LlmInvocation> {
  const apiKey = Deno.env.get("LLM_API_KEY");
  const baseUrl = Deno.env.get("LLM_BASE_URL") ?? "https://api.openai.com/v1";
  const model = Deno.env.get("LLM_MODEL") ?? "gpt-4o-mini";
  if (!apiKey) throw new LlmError("llm_not_configured");

  const timeoutMs = resolveLlmTimeoutMs();
  const started = Date.now();
  const body = {
    model,
    temperature: 0,
    response_format: { type: "json_object" },
    messages: [
      { role: "system", content: PARSE_SYSTEM_PROMPT },
      { role: "user", content: buildParseLlmPayload(input) },
    ],
  };

  let lastError = new LlmError("llm_unavailable");
  for (let attempt = 0; attempt < MAX_LLM_ATTEMPTS; attempt++) {
    try {
      const headers: Record<string, string> = {
        "content-type": "application/json",
        authorization: `Bearer ${apiKey}`,
      };
      if (input.sessionId) {
        headers["x-opencode-session"] = `ses_${input.sessionId}`;
      }

      const response = await fetch(
        `${baseUrl.replace(/\/$/, "")}/chat/completions`,
        {
          method: "POST",
          headers,
          body: JSON.stringify(body),
          signal: AbortSignal.timeout(timeoutMs),
        },
      );

      if (!response.ok) {
        throw new LlmError(
          `llm_http_${response.status}`,
          response.status,
        );
      }

      let json: unknown;
      try {
        json = await response.json();
      } catch {
        throw new LlmError("llm_invalid_response");
      }
      const content = (json as {
        choices?: Array<{ message?: { content?: unknown } }>;
      })?.choices?.[0]?.message?.content;
      if (typeof content !== "string") {
        throw new LlmError("llm_empty_response");
      }

      let parsedContent: unknown;
      try {
        parsedContent = JSON.parse(content);
      } catch {
        throw new LlmError("llm_invalid_response");
      }
      const parsed = LlmParseSchema.safeParse(parsedContent);
      if (!parsed.success) {
        throw new LlmError("llm_invalid_response");
      }

      const usage = json as {
        usage?: { prompt_tokens?: number; completion_tokens?: number };
      };
      return {
        result: parsed.data,
        model,
        promptVersion: PARSE_PROMPT_VERSION,
        inputTokens: usage?.usage?.prompt_tokens ?? null,
        outputTokens: usage?.usage?.completion_tokens ?? null,
        latencyMs: Date.now() - started,
      };
    } catch (error) {
      lastError = normalizeLlmError(error);
      lastError.latencyMs = Date.now() - started;
      if (!isRetryableLlmError(lastError)) break;
    }
  }

  throw lastError;
}
