import { type LlmParseResult, LlmParseSchema } from "./schema.ts";
import { PARSE_PROMPT_VERSION, PARSE_SYSTEM_PROMPT } from "./prompt.ts";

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
  constructor(
    public readonly code: string,
    message = code,
  ) {
    super(message);
    this.name = "LlmError";
  }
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

  let lastError: unknown;
  for (let attempt = 0; attempt < 2; attempt++) {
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
          signal: AbortSignal.timeout(8000),
        },
      );

      if (!response.ok) {
        throw new LlmError(`llm_http_${response.status}`);
      }

      const json = await response.json();
      const content = json?.choices?.[0]?.message?.content;
      if (typeof content !== "string") {
        throw new LlmError("llm_empty_response");
      }

      return {
        result: LlmParseSchema.parse(JSON.parse(content)),
        model,
        promptVersion: PARSE_PROMPT_VERSION,
        inputTokens: json?.usage?.prompt_tokens ?? null,
        outputTokens: json?.usage?.completion_tokens ?? null,
        latencyMs: Date.now() - started,
      };
    } catch (error) {
      lastError = error;
      if (error instanceof LlmError && error.code.startsWith("llm_http_4")) {
        break;
      }
    }
  }

  if (lastError instanceof LlmError) throw lastError;
  throw new LlmError("llm_unavailable");
}
