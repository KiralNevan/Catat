// Smoke test parse-transaction lokal: auth, fallback LLM, nominal parser,
// dua transaksi, idempotensi, dan validasi input.
//
// Jalankan setelah `supabase functions serve parse-transaction --no-verify-jwt`.

const baseUrl = Deno.env.get("SUPABASE_URL") ?? "http://127.0.0.1:54321";
const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
if (!anonKey) throw new Error("SUPABASE_ANON_KEY belum diisi.");

const authHeaders = {
  "apikey": anonKey,
  "content-type": "application/json",
};

const anonResponse = await fetch(`${baseUrl}/auth/v1/signup`, {
  method: "POST",
  headers: authHeaders,
  body: JSON.stringify({ data: {}, gotrue_meta_security: {} }),
});
if (!anonResponse.ok) throw new Error(`anon signup ${anonResponse.status}`);
const anon = await anonResponse.json();
const token = anon.access_token as string;
const userId = anon.user?.id as string;
if (!token || !userId) throw new Error("Sesi anonim tidak lengkap.");

const functionHeaders = {
  ...authHeaders,
  "Authorization": `Bearer ${token}`,
};

async function parse(clientId: string, text: string) {
  const response = await fetch(`${baseUrl}/functions/v1/parse-transaction`, {
    method: "POST",
    headers: functionHeaders,
    body: JSON.stringify({
      client_id: clientId,
      text,
      now: new Date().toISOString(),
    }),
  });
  const body = await response.json();
  return { status: response.status, body };
}

const clientId = crypto.randomUUID();
const first = await parse(clientId, "makan siang 25rb");
if (first.status !== 200) throw new Error(`parse pertama ${first.status}`);
if (first.body.items?.length !== 1) throw new Error("harus 1 item");
if (first.body.items[0].amount !== 25000) throw new Error("nominal salah");
if (first.body.items[0].status !== "needs_review") {
  throw new Error("tanpa LLM harus needs_review");
}

const second = await parse(clientId, "makan siang 25rb");
if (second.status !== 200) throw new Error(`parse kedua ${second.status}`);
if (second.body.items[0].id !== first.body.items[0].id) {
  throw new Error("idempotensi gagal: id berubah");
}

const transactions = await fetch(
  `${baseUrl}/rest/v1/transactions?select=id&client_id=eq.${clientId}`,
  { headers: { ...functionHeaders, "Prefer": "count=exact" } },
);
const rows = await transactions.json() as unknown[];
if (rows.length !== 1) {
  throw new Error(`idempotensi gagal: ${rows.length} baris`);
}

const two = await parse(crypto.randomUUID(), "makan 25rb, ojol 18rb");
if (two.status !== 200) throw new Error(`parse dua ${two.status}`);
if (two.body.items?.length !== 2) throw new Error("harus 2 item");
if (two.body.items[0].amount !== 25000 || two.body.items[1].amount !== 18000) {
  throw new Error("nominal dua item salah");
}

const invalid = await parse(crypto.randomUUID(), "makan siang");
if (invalid.status !== 400) {
  throw new Error(`input tanpa nominal harus 400, dapat ${invalid.status}`);
}

const unauth = await fetch(`${baseUrl}/functions/v1/parse-transaction`, {
  method: "POST",
  headers: { "apikey": anonKey, "content-type": "application/json" },
  body: JSON.stringify({
    client_id: crypto.randomUUID(),
    text: "makan 25rb",
    now: new Date().toISOString(),
  }),
});
if (unauth.status !== 401) {
  throw new Error(`tanpa token harus 401, dapat ${unauth.status}`);
}

console.log(JSON.stringify({
  ok: true,
  singleAmount: first.body.items[0].amount,
  twoAmounts: two.body.items.map((item: { amount: number }) => item.amount),
  idempotent: true,
  invalidStatus: invalid.status,
  unauthStatus: unauth.status,
  warnings: first.body.warnings,
}));
