type EvalCase = {
  text: string;
  kind: string;
  category: string | null;
  wallet: string | null;
};

type EvalUser = {
  token: string;
  categoryNames: Map<string, string>;
  walletNames: Map<string, string>;
  defaultWalletName: string | null;
};

const baseUrl = Deno.env.get("EVAL_SUPABASE_URL")?.replace(/\/$/, "");
const anonKey = Deno.env.get("EVAL_SUPABASE_ANON_KEY");
if (!baseUrl || !anonKey) {
  console.error(
    "Set EVAL_SUPABASE_URL dan EVAL_SUPABASE_ANON_KEY untuk evaluasi live.",
  );
  Deno.exit(2);
}

const datasetUrl = new URL(
  "../shared/eval/category_wallet_cases.json",
  import.meta.url,
);
const dataset = JSON.parse(await Deno.readTextFile(datasetUrl)) as {
  cases: EvalCase[];
};

const anonHeaders = { apikey: anonKey, "content-type": "application/json" };

async function postJson(
  path: string,
  headers: Record<string, string>,
  body: unknown,
): Promise<{ status: number; json: unknown }> {
  const response = await fetch(`${baseUrl}${path}`, {
    method: "POST",
    headers,
    body: JSON.stringify(body),
  });
  const text = await response.text();
  let json: unknown = null;
  try {
    json = text ? JSON.parse(text) : null;
  } catch {
    json = text;
  }
  return { status: response.status, json };
}

async function createUser(): Promise<EvalUser> {
  const auth = await postJson("/auth/v1/signup", anonHeaders, {});
  const authJson = auth.json as Record<string, unknown> | null;
  if (auth.status >= 400 || !authJson?.access_token) {
    throw new Error(`signup gagal: ${auth.status}`);
  }
  const token = authJson.access_token as string;
  const authUser = authJson.user as { id?: string } | undefined;
  const userId = authUser?.id;
  if (!userId) throw new Error("signup tidak mengembalikan user id");
  const consent = await fetch(
    `${baseUrl}/rest/v1/profiles?id=eq.${encodeURIComponent(userId)}`,
    {
      method: "PATCH",
      headers: {
        apikey: anonKey,
        Authorization: `Bearer ${token}`,
        "content-type": "application/json",
        Prefer: "return=minimal",
      },
      body: JSON.stringify({ llm_consent_at: new Date().toISOString() }),
    },
  );
  if (!consent.ok) {
    throw new Error(`set consent gagal: ${consent.status}`);
  }

  const readHeaders = {
    apikey: anonKey,
    Authorization: `Bearer ${token}`,
  };
  const categories = await (await fetch(
    `${baseUrl}/rest/v1/categories?select=id,name,kind`,
    { headers: readHeaders },
  )).json() as Array<{ id: string; name: string; kind: string }>;
  const walletRows = await (await fetch(
    `${baseUrl}/rest/v1/wallets?select=id,name,is_default`,
    { headers: readHeaders },
  )).json() as Array<{ id: string; name: string; is_default: boolean }>;
  return {
    token,
    categoryNames: new Map(categories.map((row) => [row.id, row.name])),
    walletNames: new Map(walletRows.map((row) => [row.id, row.name])),
    defaultWalletName: walletRows.find((row) => row.is_default)?.name ?? null,
  };
}

const users: EvalUser[] = [];
let categoryCorrect = 0;
let walletCorrect = 0;
let kindCorrect = 0;
let failures = 0;
let llmUnavailable = 0;
const latencies: number[] = [];
const wrongs: string[] = [];

try {
  let user = await createUser();
  users.push(user);

  for (const item of dataset.cases) {
    let started = Date.now();
    let response = await postJson(
      "/functions/v1/parse-transaction",
      {
        apikey: anonKey,
        Authorization: `Bearer ${user.token}`,
        "content-type": "application/json",
      },
      {
        client_id: crypto.randomUUID(),
        text: item.text,
        now: new Date().toISOString(),
        source: "text",
      },
    );
    let elapsed = Date.now() - started;
    // Kuota LLM free per user terbatas; evaluasi memakai user baru agar
    // semua kasus yang membutuhkan LLM tetap terukur.
    for (
      let attempt = 0;
      isQuotaExceeded(response.status) && attempt < 3;
      attempt++
    ) {
      user = await createUser();
      users.push(user);
      started = Date.now();
      response = await postJson(
        "/functions/v1/parse-transaction",
        {
          apikey: anonKey,
          Authorization: `Bearer ${user.token}`,
          "content-type": "application/json",
        },
        {
          client_id: crypto.randomUUID(),
          text: item.text,
          now: new Date().toISOString(),
          source: "text",
        },
      );
      elapsed = Date.now() - started;
    }

    latencies.push(elapsed);
    if (response.status >= 400) {
      failures++;
      wrongs.push(`${item.text}: HTTP ${response.status}`);
      continue;
    }
    const payload = response.json as {
      warnings?: string[];
      items?: Array<Record<string, unknown>>;
    } | null;
    if ((payload?.warnings ?? []).includes("llm_unavailable")) {
      llmUnavailable++;
    }
    const row = payload?.items?.[0];
    const categoryId = row?.category_id as string | undefined;
    const walletId = row?.wallet_id as string | undefined;
    const categoryName = categoryId
      ? user.categoryNames.get(categoryId) ?? null
      : null;
    const walletName = walletId ? user.walletNames.get(walletId) ?? null : null;
    const expectedWallet = item.wallet ?? user.defaultWalletName;
    const categoryOk = categoryName === item.category;
    const walletOk = walletName === expectedWallet;
    const kindOk = (row?.kind as string | undefined) === item.kind;
    if (categoryOk) categoryCorrect++;
    if (walletOk) walletCorrect++;
    if (kindOk) kindCorrect++;
    if (!categoryOk || !walletOk || !kindOk) {
      wrongs.push(
        `${item.text}: got ${categoryName}/${walletName}/${row?.kind}, ` +
          `expected ${item.category}/${expectedWallet}/${item.kind}`,
      );
    }
  }

  const sorted = [...latencies].sort((a, b) => a - b);
  const percentile = (p: number) =>
    sorted[Math.min(sorted.length - 1, Math.floor(p * sorted.length))] ?? 0;
  const total = dataset.cases.length;
  console.log(`Dataset: ${total} kasus · gagal HTTP: ${failures}`);
  console.log(
    `Akurasi kategori: ${categoryCorrect}/${total} ` +
      `(${((categoryCorrect / total) * 100).toFixed(1)}%)`,
  );
  console.log(
    `Akurasi dompet: ${walletCorrect}/${total} ` +
      `(${((walletCorrect / total) * 100).toFixed(1)}%)`,
  );
  console.log(
    `Akurasi kind: ${kindCorrect}/${total} ` +
      `(${((kindCorrect / total) * 100).toFixed(1)}%)`,
  );
  console.log(
    `Latensi p50=${percentile(0.5)}ms p95=${percentile(0.95)}ms ` +
      `max=${sorted[sorted.length - 1] ?? 0}ms`,
  );
  console.log(`Fallback llm_unavailable: ${llmUnavailable}`);
  if (wrongs.length > 0) {
    console.log("\nKasus salah:");
    for (const line of wrongs.slice(0, 30)) console.log(`- ${line}`);
  }
} catch (error) {
  console.error(error instanceof Error ? error.message : String(error));
  Deno.exitCode = 1;
} finally {
  for (const user of users) {
    try {
      await postJson(
        "/functions/v1/delete-account",
        {
          apikey: anonKey,
          Authorization: `Bearer ${user.token}`,
          "content-type": "application/json",
        },
        { confirm: "HAPUS" },
      );
    } catch {
      // Best effort cleanup user uji.
    }
  }
}

function isQuotaExceeded(status: number): boolean {
  return status === 429;
}
