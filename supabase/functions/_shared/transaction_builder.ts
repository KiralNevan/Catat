import type { LlmParseResult } from "./schema.ts";
import { type ParsedAmount, stripAmounts } from "./parser.ts";
import { stripWalletMentions, type WalletRuleRow } from "./wallet_matcher.ts";

export type TransactionSource = "text" | "voice";

export type CategoryRow = {
  id: string;
  name: string;
  kind: string;
  sort_order?: number;
};
export type WalletRow = {
  id: string;
  name: string;
  is_default?: boolean;
};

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
  forcedCategoryIds?: (string | null)[];
  forcedWalletIds?: (string | null)[];
  walletRules?: WalletRuleRow[];
  defaultWalletId?: string | null;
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

  const items: NewTransaction[] = [];
  let missingCategory = false;

  for (let index = 0; index < input.amounts.length; index++) {
    const amount = input.amounts[index];
    const llmItem = findLlmItem(input.llm, index);
    const forcedId = input.forcedCategoryIds?.[index] ?? null;
    const forcedCategory = forcedId === null
      ? null
      : input.categories.find((candidate) => candidate.id === forcedId) ??
        null;
    const kind: "expense" | "income" = forcedCategory
      ? forcedCategory.kind === "income" ? "income" : "expense"
      : llmItem?.kind === "income"
      ? "income"
      : "expense";

    let categoryId = forcedCategory?.id ?? llmItem?.category_id ?? null;
    if (categoryId !== null && forcedCategory === null) {
      const category = input.categories.find((candidate) =>
        candidate.id === categoryId && candidate.kind === kind
      );
      if (!category) {
        categoryId = null;
        warnings.add("category_rejected");
      }
    }

    let walletId = input.forcedWalletIds?.[index] ??
      llmItem?.wallet_id ??
      null;
    if (walletId !== null) {
      const wallet = input.wallets.find((candidate) =>
        candidate.id === walletId
      );
      if (!wallet) {
        walletId = null;
        warnings.add("wallet_rejected");
      }
    }
    if (walletId === null && input.defaultWalletId) {
      const fallback = input.wallets.find((candidate) =>
        candidate.id === input.defaultWalletId
      );
      if (fallback) walletId = fallback.id;
    }

    const rawNote = llmItem?.note?.trim() ||
      input.segments[index] ||
      input.text;
    const cleanedNote = stripWalletMentions(
      stripAmounts(rawNote),
      input.wallets,
      input.walletRules,
    );
    const note = (cleanedNote || rawNote).slice(0, 120);
    const occurredAt = validOccurredAt(llmItem?.occurred_at, input.now);
    const lowConfidence = (llmItem?.confidence ?? 0) < 0.7;
    const status: "confirmed" | "needs_review" = forcedCategory !== null
      ? "confirmed"
      : input.llm !== null &&
          !countMismatch &&
          !lowConfidence &&
          categoryId !== null
      ? "confirmed"
      : "needs_review";

    if (status === "needs_review") missingCategory = true;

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

  if (input.llm === null && missingCategory) warnings.add("llm_unavailable");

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
