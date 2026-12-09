// Verifikasi konfigurasi Google OAuth lokal tanpa menyelesaikan login Google.
// Memastikan Supabase menghasilkan redirect ke accounts.google.com untuk
// sign-in biasa dan untuk link identity user anonim.

const baseUrl = Deno.env.get("SUPABASE_URL") ?? "http://127.0.0.1:54321";
const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
if (!anonKey) throw new Error("SUPABASE_ANON_KEY belum diisi.");

const redirectTo = "catat://login-callback";
const authHeaders = {
  "apikey": anonKey,
  "content-type": "application/json",
};

function assertGoogleRedirect(response: Response, label: string) {
  if (response.status !== 302) {
    throw new Error(`${label}: status ${response.status}, harus 302`);
  }
  const location = response.headers.get("location") ?? "";
  if (!location.startsWith("https://accounts.google.com/")) {
    throw new Error(`${label}: redirect bukan ke accounts.google.com`);
  }
  if (!location.includes("client_id=") || !location.includes("redirect_uri=")) {
    throw new Error(`${label}: client_id/redirect_uri tidak ada`);
  }
  return new URL(location);
}

const signIn = await fetch(
  `${baseUrl}/auth/v1/authorize?provider=google&redirect_to=${
    encodeURIComponent(redirectTo)
  }`,
  { headers: { apikey: anonKey }, redirect: "manual" },
);
const signInUrl = assertGoogleRedirect(signIn, "sign-in");

const anonResponse = await fetch(`${baseUrl}/auth/v1/signup`, {
  method: "POST",
  headers: authHeaders,
  body: JSON.stringify({ data: {}, gotrue_meta_security: {} }),
});
if (!anonResponse.ok) throw new Error(`anon signup ${anonResponse.status}`);
const anon = await anonResponse.json();
const token = anon.access_token as string;
if (!token) throw new Error("Sesi anonim tidak lengkap.");

const link = await fetch(
  `${baseUrl}/auth/v1/user/identities/authorize?provider=google&redirect_to=${
    encodeURIComponent(redirectTo)
  }`,
  {
    headers: { ...authHeaders, "Authorization": `Bearer ${token}` },
    redirect: "manual",
  },
);
const linkUrl = assertGoogleRedirect(link, "link-identity");

console.log(JSON.stringify({
  ok: true,
  signInHost: signInUrl.host,
  linkHost: linkUrl.host,
  hasClientId: true,
  hasRedirectUri: true,
}));
