import { z } from "npm:zod@3";
import type { SupabaseClient, User } from "npm:@supabase/supabase-js@2";
import { adminClient, requireUser } from "../_shared/auth.ts";
import {
  corsHeaders,
  errorResponse,
  HttpError,
  json,
} from "../_shared/http.ts";

const BodySchema = z.object({
  confirm: z.literal("HAPUS"),
});

const REAUTH_WINDOW_SECONDS = 10 * 60;

export type DeleteAccountDeps = {
  authenticate: (req: Request) => Promise<{ user: User }>;
  admin: SupabaseClient;
  now?: () => number;
};

async function removeStorageFiles(
  admin: SupabaseClient,
  userId: string,
  requestId: string,
): Promise<void> {
  try {
    const { data: files, error } = await admin.storage
      .from("receipts")
      .list(userId);
    if (error) {
      // Bucket belum ada di MVP (struk baru datang di V1.2). Jangan gagal.
      console.error("storage_list_failed", {
        requestId,
        code: error.message,
      });
      return;
    }
    if (!files?.length) return;
    const paths = files.map((file) => `${userId}/${file.name}`);
    const { error: removeError } = await admin.storage
      .from("receipts")
      .remove(paths);
    if (removeError) {
      console.error("storage_remove_failed", {
        requestId,
        code: removeError.message,
      });
    }
  } catch (error) {
    console.error("storage_cleanup_failed", {
      requestId,
      error: error instanceof Error ? error.message : "unknown",
    });
  }
}

export async function deleteAccount(
  req: Request,
  deps: DeleteAccountDeps,
): Promise<Response> {
  const requestId = crypto.randomUUID();
  try {
    if (req.method === "OPTIONS") {
      return new Response("ok", { headers: corsHeaders });
    }
    if (req.method !== "POST") {
      throw new HttpError(405, "method_not_allowed");
    }

    const bodyResult = BodySchema.safeParse(await req.json().catch(() => null));
    if (!bodyResult.success) {
      throw new HttpError(
        400,
        "invalid_input",
        'Ketik "HAPUS" untuk mengonfirmasi.',
      );
    }

    const { user } = await deps.authenticate(req);

    // Akun anonim tidak punya kredensial untuk re-autentikasi; pemilik sesi
    // tetap harus mengetik HAPUS. Akun tertaut wajib punya sesi < 10 menit.
    if (!user.is_anonymous) {
      const signedInAt = user.last_sign_in_at
        ? Date.parse(user.last_sign_in_at) / 1000
        : 0;
      const now = deps.now?.() ?? Date.now() / 1000;
      if (!signedInAt || now - signedInAt > REAUTH_WINDOW_SECONDS) {
        throw new HttpError(
          403,
          "reauth_required",
          "Sesi terlalu lama. Masuk ulang lalu coba lagi.",
        );
      }
    }

    await removeStorageFiles(deps.admin, user.id, requestId);

    const { error } = await deps.admin.auth.admin.deleteUser(user.id);
    if (error) {
      throw new HttpError(
        500,
        "delete_failed",
        "Gagal menghapus akun. Coba lagi.",
      );
    }

    return json({ deleted: true });
  } catch (error) {
    return errorResponse(error, requestId);
  }
}

if (import.meta.main) {
  Deno.serve((req) =>
    deleteAccount(req, {
      authenticate: requireUser,
      admin: adminClient(),
    })
  );
}
