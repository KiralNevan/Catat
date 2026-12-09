import type { LlmInvocation } from "./llm.ts";

export type LlmRequestRecord = {
  user_id: string;
  fn: string;
  prompt_version: string;
  model: string;
  input_tokens: number | null;
  output_tokens: number | null;
  latency_ms: number;
  ok: boolean;
};

export function toLlmRequestRecord(
  userId: string,
  fn: string,
  invocation: LlmInvocation,
  ok = true,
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
  };
}
