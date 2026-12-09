import type { LlmParseResult } from "./schema.ts";
import type { ParsedAmount } from "./parser.ts";

export type TransactionSource = "text" | "voice";

export type CategoryRow = { id: string; name: string; kind: string };
export type WalletRow = { id: string; name: string };

export type NewTransaction = {
  item_index: number;
  kind: "expense" | "income";
  amount: number;
  category_id: string | null;
  wallet_id: string | null;
  note: string;
  occurred_at: string;
  status: "confirmed" | "needs_review";
  source: TransactionSource;
};

export type BuildInput = {
  text: string;
  segments: string[];
  amounts: ParsedAmount[];
  llm: LlmParseResult | null;
  categories: CategoryRow[];
  wallets: WalletRow[];
  now: string;
  source?: TransactionSource;
};

export type BuildResult = {
  items: NewTransaction[];
  warnings: string[];
};

export function buildItems(input: BuildInput): BuildResult {
  const warnings = new Set<string>();
  const countMismatch = input.llm !== null &&
    input.llm.items.length !== input.amounts.length;
  if (countMismatch) warnings.add("llm_reconciled");
  if (input.llm === null) warnings.add("llm_unavailable");

  const items: NewTransaction[] = [];
  for (let index = 0; index < input.amounts.length; index++) {
    const amount = input.amounts[index];
    const llmItem = findLlmItem(input.llm, index);
    const kind = llmItem?.kind === "income" ? "income" : "expense";

    let categoryId = llmItem?.category_id ?? null;
    if (categoryId !== null) {
      const category = input.categories.find((candidate) =>
        candidate.id === categoryId && candidate.kind === kind
      );
      if (!category) {
        categoryId = null;
        warnings.add("category_rejected");
      }
    }

    let walletId = llmItem?.wallet_id ?? null;
    if (walletId !== null) {
      const wallet = input.wallets.find((candidate) =>
        candidate.id === walletId
      );
      if (!wallet) {
        walletId = null;
        warnings.add("wallet_rejected");
      }
    }

    const note = (llmItem?.note?.trim() ||
      input.segments[index] ||
      input.text).slice(0, 120);
    const occurredAt = validOccurredAt(llmItem?.occurred_at, input.now);
    const lowConfidence = (llmItem?.confidence ?? 0) < 0.7;
    const status: "confirmed" | "needs_review" = input.llm !== null &&
        !countMismatch &&
        !lowConfidence &&
        categoryId !== null
      ? "confirmed"
      : "needs_review";

    items.push({
      item_index: index,
      kind,
      amount: amount.value,
      category_id: categoryId,
      wallet_id: walletId,
      note,
      occurred_at: occurredAt,
      status,
      source: input.source ?? "text",
    });
  }

  return { items, warnings: [...warnings] };
}

function findLlmItem(
  llm: LlmParseResult | null,
  index: number,
) {
  if (llm === null) return undefined;
  return llm.items.find((item) => item.index === index) ?? llm.items[index];
}

function validOccurredAt(value: string | undefined, now: string): string {
  if (!value) return now;
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return now;
  const nowDate = new Date(now);
  const maxFuture = new Date(nowDate.getTime() + 24 * 60 * 60 * 1000);
  if (date.getTime() > maxFuture.getTime()) return now;
  return date.toISOString();
}
