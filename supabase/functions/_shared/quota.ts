import type { SupabaseClient, User } from "npm:@supabase/supabase-js@2";
import { HttpError } from "./http.ts";

export function limitFor(user: User): number {
  if (user.is_anonymous) return 10;
  return 30;
}

export async function consumeQuota(
  admin: SupabaseClient,
  userId: string,
  limit: number,
): Promise<boolean> {
  const { data, error } = await admin.rpc("consume_quota", {
    p_user: userId,
    p_limit: limit,
  });
  if (error) throw new HttpError(500, "internal", "Gagal memeriksa kuota.");
  return data === true;
}
