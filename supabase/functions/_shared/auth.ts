import {
  createClient,
  type SupabaseClient,
  type User,
} from "npm:@supabase/supabase-js@2";
import { HttpError } from "./http.ts";

function namedKey(pluralEnv: string, legacyEnv: string): string | null {
  const raw = Deno.env.get(pluralEnv);
  if (raw) {
    try {
      const parsed = JSON.parse(raw) as Record<string, string>;
      const key = parsed["default"];
      if (key) return key;
    } catch {
      // Fall through ke env legacy.
    }
  }
  return Deno.env.get(legacyEnv) ?? null;
}

export function adminClient(): SupabaseClient {
  const url = Deno.env.get("SUPABASE_URL");
  const key = namedKey("SUPABASE_SECRET_KEYS", "SUPABASE_SERVICE_ROLE_KEY");
  if (!url || !key) {
    throw new HttpError(500, "internal", "Supabase env belum lengkap.");
  }
  return createClient(url, key, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
}

export async function requireUser(
  req: Request,
): Promise<{ user: User; client: SupabaseClient }> {
  const authorization = req.headers.get("Authorization");
  if (!authorization) throw new HttpError(401, "unauthorized");

  const url = Deno.env.get("SUPABASE_URL");
  const key = namedKey("SUPABASE_PUBLISHABLE_KEYS", "SUPABASE_ANON_KEY");
  if (!url || !key) {
    throw new HttpError(500, "internal", "Supabase env belum lengkap.");
  }

  const client = createClient(url, key, {
    auth: { persistSession: false, autoRefreshToken: false },
    global: { headers: { Authorization: authorization } },
  });

  const { data, error } = await client.auth.getUser();
  if (error || !data.user) throw new HttpError(401, "unauthorized");
  return { user: data.user, client };
}
