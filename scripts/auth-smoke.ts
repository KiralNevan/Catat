// Smoke test auth lokal: anonymous sign-in, seed profil, data tetap setelah
// email ditautkan, dan OTP salah ditolak.
//
// Jalankan:
//   $env:SUPABASE_ANON_KEY = (supabase status -o env | Select-String '^ANON_KEY=').Line.Split('=')[1].Trim('"')
//   deno run --allow-env --allow-net scripts/auth-smoke.ts

const baseUrl = Deno.env.get("SUPABASE_URL") ?? "http://127.0.0.1:54321";
const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
if (!anonKey) {
  throw new Error("SUPABASE_ANON_KEY belum diisi.");
}

const authHeaders = {
  "apikey": anonKey,
  "content-type": "application/json",
};
const restHeaders = {
  ...authHeaders,
  "Prefer": "return=representation",
};

async function request(
  path: string,
  init: RequestInit,
  expected: number[],
): Promise<Response> {
  const response = await fetch(`${baseUrl}${path}`, init);
  if (!expected.includes(response.status)) {
    const body = await response.text();
    throw new Error(`Request ${path} gagal (${response.status}): ${body}`);
  }
  return response;
}

const anonResponse = await request("/auth/v1/signup", {
  method: "POST",
  headers: authHeaders,
  body: JSON.stringify({
    data: {},
    gotrue_meta_security: {},
  }),
}, [200]);

const anon = await anonResponse.json();
const token = anon.access_token as string;
const userId = anon.user?.id as string;
if (!token || !userId) throw new Error("Sesi anonim tidak lengkap.");

const bearer = { ...restHeaders, "Authorization": `Bearer ${token}` };

const profileResponse = await request(
  `/rest/v1/profiles?select=id,plan&id=eq.${userId}`,
  { headers: bearer },
  [200],
);
const profiles = await profileResponse.json() as unknown[];
if (profiles.length !== 1) throw new Error("Profil otomatis tidak dibuat.");

const categoryResponse = await request(
  `/rest/v1/categories?select=id&user_id=eq.${userId}`,
  { headers: bearer },
  [200],
);
const categories = await categoryResponse.json() as unknown[];
if (categories.length !== 15) {
  throw new Error(`Seed kategori tidak lengkap: ${categories.length}`);
}

const walletResponse = await request(
  `/rest/v1/wallets?select=id,is_default&user_id=eq.${userId}`,
  { headers: bearer },
  [200],
);
const wallets = await walletResponse.json() as Array<{ is_default: boolean }>;
if (wallets.length !== 3) {
  throw new Error(`Seed dompet tidak lengkap: ${wallets.length}`);
}
if (wallets.filter((wallet) => wallet.is_default).length !== 1) {
  throw new Error("Dompet default harus tepat satu.");
}

const clientId = crypto.randomUUID();
await request("/rest/v1/transactions", {
  method: "POST",
  headers: bearer,
  body: JSON.stringify({
    client_id: clientId,
    item_index: 0,
    user_id: userId,
    kind: "expense",
    amount: 25000,
    note: "smoke test",
    occurred_at: new Date().toISOString(),
    status: "confirmed",
    source: "text",
  }),
}, [201]);

const email = `anon-${Date.now()}@example.com`;
const updateResponse = await request("/auth/v1/user", {
  method: "PUT",
  headers: { ...authHeaders, "Authorization": `Bearer ${token}` },
  body: JSON.stringify({ email }),
}, [200]);
const updatedUser = await updateResponse.json();
if (updatedUser.id !== userId) {
  throw new Error("User id berubah setelah email ditautkan.");
}

const afterResponse = await request(
  `/rest/v1/transactions?select=id&client_id=eq.${clientId}`,
  { headers: bearer },
  [200],
);
const after = await afterResponse.json() as unknown[];
if (after.length !== 1) {
  throw new Error("Transaksi anonim hilang setelah email ditautkan.");
}

const badOtp = await fetch(`${baseUrl}/auth/v1/verify`, {
  method: "POST",
  headers: authHeaders,
  body: JSON.stringify({
    type: "email",
    email,
    token: "000000",
  }),
});
if (badOtp.status < 400) {
  throw new Error(`OTP salah seharusnya ditolak, dapat ${badOtp.status}.`);
}

console.log(JSON.stringify({
  ok: true,
  profile: true,
  categories: categories.length,
  wallets: wallets.length,
  transactionRetained: true,
  badOtpStatus: badOtp.status,
}));
