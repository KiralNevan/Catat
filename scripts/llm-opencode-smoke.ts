// Smoke test LLM OpenCode Go lewat edge function parse-transaction.
// Membutuhkan LLM_BASE_URL/LLM_API_KEY/LLM_MODEL di supabase/.env.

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

const userHeaders = {
  ...authHeaders,
  "Authorization": `Bearer ${token}`,
};

const categoryResponse = await fetch(
  `${baseUrl}/rest/v1/categories?select=id,name,kind&user_id=eq.${userId}`,
  { headers: userHeaders },
);
if (!categoryResponse.ok) {
  throw new Error(`categories ${categoryResponse.status}`);
}
const categories = await categoryResponse.json() as Array<{
  id: string;
  name: string;
  kind: string;
}>;
const food = categories.find((category) =>
  category.name === "Makanan" && category.kind === "expense"
);
if (!food) throw new Error("Kategori Makanan tidak ditemukan.");

const clientId = crypto.randomUUID();
const response = await fetch(`${baseUrl}/functions/v1/parse-transaction`, {
  method: "POST",
  headers: userHeaders,
  body: JSON.stringify({
    client_id: clientId,
    text: "makan siang 25rb",
    now: new Date().toISOString(),
  }),
});
const body = await response.json();
if (response.status !== 200) {
  throw new Error(
    `parse-transaction ${response.status}: ${JSON.stringify(body)}`,
  );
}

const item = body.items?.[0];
if (!item) throw new Error("Tidak ada item.");
if (item.amount !== 25000) throw new Error(`nominal salah: ${item.amount}`);
if (item.category_id !== food.id) {
  throw new Error(
    `kategori tidak cocok: ${item.category_id ?? "null"} (harus ${food.id})`,
  );
}
if (item.status !== "confirmed") {
  throw new Error(`status harus confirmed, dapat ${item.status}`);
}
if (Array.isArray(body.warnings) && body.warnings.includes("llm_unavailable")) {
  throw new Error("LLM tidak terpakai (fallback).");
}

console.log(JSON.stringify({
  ok: true,
  amount: item.amount,
  category: food.name,
  status: item.status,
  warnings: body.warnings ?? [],
}));
