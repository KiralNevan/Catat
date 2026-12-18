import { z } from "npm:zod@3";
import { adminClient, requireUser } from "../_shared/auth.ts";
import {
  corsHeaders,
  errorResponse,
  HttpError,
  json,
} from "../_shared/http.ts";
import {
  matchCategoryDetailed,
  suggestCategoryCandidates,
} from "../_shared/category_matcher.ts";
import {
  matchWallet,
  stripWalletMentions,
  type WalletRuleRow,
} from "../_shared/wallet_matcher.ts";
import {
  callParseLlmWithUsage,
  LlmError,
  type LlmInvocation,
} from "../_shared/llm.ts";
import {
  summarizeParseSources,
  toLlmFailureRecord,
  toLlmRequestRecord,
} from "../_shared/llm_log.ts";
import { extractAmounts, splitCaptureSegments } from "../_shared/parser.ts";
import { PARSE_PROMPT_VERSION } from "../_shared/prompt.ts";
import { consumeQuota, limitFor } from "../_shared/quota.ts";
import type { LlmParseResult } from "../_shared/schema.ts";
import {
  buildItems,
  type CategoryRow,
  type WalletRow,
} from "../_shared/transaction_builder.ts";

const BodySchema = z.object({
  client_id: z.string().uuid(),
  text: z.string().trim().min(1).max(500),
  now: z.string().datetime({ offset: true }),
  source: z.enum(["text", "voice"]).default("text"),
});

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  const requestId = crypto.randomUUID();
  try {
    if (req.method !== "POST") throw new HttpError(405, "method_not_allowed");

    const bodyResult = BodySchema.safeParse(await req.json().catch(() => null));
    if (!bodyResult.success) throw new HttpError(400, "invalid_input");
    const body = bodyResult.data;

    const { user } = await requireUser(req);
    const admin = adminClient();

    const { data: profile, error: profileError } = await admin
      .from("profiles")
      .select("llm_consent_at")
      .eq("id", user.id)
      .maybeSingle();
    if (profileError) throw new HttpError(500, "internal");
    const llmAllowed = profile?.llm_consent_at != null;

    const amounts = extractAmounts(body.text);
    if (amounts.length === 0) {
      throw new HttpError(
        400,
        "invalid_input",
        'Nominal belum ketemu. Coba tulis seperti "makan 25rb".',
      );
    }
    if (amounts.length > 10) {
      throw new HttpError(
        400,
        "invalid_input",
        "Maksimal 10 transaksi per kalimat.",
      );
    }

    const { data: userCategories, error: categoryError } = await admin
      .from("categories")
      .select("id,name,kind,sort_order")
      .eq("user_id", user.id)
      .is("deleted_at", null);
    if (categoryError) throw new HttpError(500, "internal");

    let categories = userCategories;
    if (!categories || categories.length === 0) {
      const { data: defaultCategories, error: defaultCategoryError } =
        await admin
          .from("categories")
          .select("id,name,kind,sort_order")
          .is("user_id", null)
          .is("deleted_at", null);
      if (defaultCategoryError) throw new HttpError(500, "internal");
      categories = defaultCategories;
    }

    const { data: wallets, error: walletError } = await admin
      .from("wallets")
      .select("id,name,is_default")
      .eq("user_id", user.id)
      .is("deleted_at", null);
    if (walletError) throw new HttpError(500, "internal");

    const categoryRows = (categories ?? []) as CategoryRow[];
    const walletRows = (wallets ?? []) as WalletRow[];

    const { data: ruleRows, error: ruleError } = await admin
      .from("merchant_rules")
      .select("pattern,category_id")
      .eq("user_id", user.id);
    if (ruleError) throw new HttpError(500, "internal");

    const { data: walletRuleData, error: walletRuleError } = await admin
      .from("wallet_rules")
      .select("pattern,wallet_id")
      .eq("user_id", user.id);
    if (walletRuleError) throw new HttpError(500, "internal");
    const walletRuleRows = (walletRuleData ?? []) as WalletRuleRow[];

    const segments = splitCaptureSegments(body.text);
    const walletMatches = segments.map((segment) =>
      matchWallet(segment, walletRows, walletRuleRows)
    );
    const matches = segments.map((segment) =>
      matchCategoryDetailed(
        stripWalletMentions(segment, walletRows, walletRuleRows),
        ruleRows ?? [],
        categoryRows,
      )
    );
    const forcedCategoryIds = amounts.map((_, index) =>
      matches[index]?.categoryId ?? null
    );
    const forcedWalletIds = amounts.map((_, index) =>
      walletMatches[index] ?? null
    );
    const defaultWalletId = walletRows.find((wallet) =>
      wallet.is_default
    )?.id ??
      null;
    const allMatched = forcedCategoryIds.every((id) => id !== null);

    let llm: LlmParseResult | null = null;
    let invocation: LlmInvocation | null = null;
    let llmAttempted = false;
    let llmErrorCode: string | null = null;
    let llmFailureLatencyMs = 0;

    if (!allMatched && llmAllowed) {
      const allowed = await consumeQuota(admin, user.id, limitFor(user));
      if (!allowed) throw new HttpError(429, "quota_exceeded");

      llmAttempted = true;
      const llmStartedAt = Date.now();
      try {
        invocation = await callParseLlmWithUsage({
          text: body.text,
          now: body.now,
          categories: categoryRows,
          wallets: walletRows,
          sessionId: body.client_id,
        });
        llm = invocation.result;
      } catch (error) {
        llmErrorCode = error instanceof LlmError
          ? error.code
          : "llm_unavailable";
        llmFailureLatencyMs = error instanceof LlmError && error.latencyMs > 0
          ? error.latencyMs
          : Date.now() - llmStartedAt;
        console.error("llm_failed", {
          requestId,
          code: llmErrorCode,
        });
      }
    }

    const built = buildItems({
      text: body.text,
      segments,
      amounts,
      llm,
      categories: categoryRows,
      wallets: walletRows,
      now: body.now,
      source: body.source,
      forcedCategoryIds,
      forcedWalletIds,
      walletRules: walletRuleRows,
      defaultWalletId,
    });

    const rows = built.items.map((item) => ({
      user_id: user.id,
      client_id: body.client_id,
      raw_text: body.text,
      ...item,
    }));

    const { data: inserted, error: insertError } = await admin
      .from("transactions")
      .upsert(rows, {
        onConflict: "user_id,client_id,item_index",
        ignoreDuplicates: true,
      })
      .select();

    if (insertError) throw new HttpError(500, "internal");

    let saved = inserted ?? [];
    if (saved.length !== rows.length) {
      const { data: existing, error: existingError } = await admin
        .from("transactions")
        .select()
        .eq("user_id", user.id)
        .eq("client_id", body.client_id)
        .order("item_index", { ascending: true });
      if (existingError) throw new HttpError(500, "internal");
      saved = existing ?? [];
    }

    const sources = summarizeParseSources({
      llm,
      forcedCategoryIds,
      forcedWalletIds,
    });

    try {
      if (invocation) {
        await admin.from("llm_requests").insert(
          toLlmRequestRecord(user.id, "parse-transaction", invocation, true, {
            categorySource: sources.categorySource,
            walletSource: sources.walletSource,
            errorCode: null,
          }),
        );
      } else if (llmAttempted) {
        await admin.from("llm_requests").insert(
          toLlmFailureRecord({
            userId: user.id,
            fn: "parse-transaction",
            promptVersion: PARSE_PROMPT_VERSION,
            model: Deno.env.get("LLM_MODEL") ?? "unknown",
            latencyMs: llmFailureLatencyMs,
            errorCode: llmErrorCode ?? "llm_unavailable",
            categorySource: sources.categorySource,
            walletSource: sources.walletSource,
          }),
        );
      }
    } catch (error) {
      console.error("llm_log_failed", {
        requestId,
        error: error instanceof Error ? error.message : "unknown",
      });
    }

    const responseItems = saved.map((row) => {
      const candidates = row.status === "needs_review"
        ? suggestCategoryCandidates(
          row.note ?? body.text,
          row.kind,
          categoryRows,
          row.category_id,
        ).map((candidate) => ({
          id: candidate.id,
          name: candidate.name,
        }))
        : [];
      return { ...row, category_candidates: candidates };
    });

    return json({ items: responseItems, warnings: built.warnings }, 200);
  } catch (error) {
    return errorResponse(error, requestId);
  }
});
