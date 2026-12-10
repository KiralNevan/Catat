import { assertEquals } from "jsr:@std/assert@1";
import type { SupabaseClient, User } from "npm:@supabase/supabase-js@2";
import { deleteAccount } from "./index.ts";
import { requireUser } from "../_shared/auth.ts";

const USER_ID = "11111111-1111-1111-1111-111111111111";
const NOW_SECONDS = Date.parse("2026-12-10T12:00:00Z") / 1000;

function makeUser(overrides: Partial<User> = {}): User {
  return {
    id: USER_ID,
    is_anonymous: false,
    last_sign_in_at: "2026-12-10T11:55:00Z",
    ...overrides,
  } as unknown as User;
}

function makeRequest(
  body: unknown = { confirm: "HAPUS" },
  headers: Record<string, string> = {},
): Request {
  return new Request("http://localhost/functions/v1/delete-account", {
    method: "POST",
    headers: { "content-type": "application/json", ...headers },
    body: typeof body === "string" ? body : JSON.stringify(body),
  });
}

type FakeCalls = {
  deleteUser: string[];
  removed: string[][];
};

function makeAdmin(options: {
  files?: Array<{ name: string }>;
  deleteError?: { message: string } | null;
} = {}): { admin: SupabaseClient; calls: FakeCalls } {
  const calls: FakeCalls = { deleteUser: [], removed: [] };
  const admin = {
    storage: {
      from: () => ({
        list: () =>
          Promise.resolve({
            data: options.files ?? [],
            error: null,
          }),
        remove: (paths: string[]) => {
          calls.removed.push(paths);
          return Promise.resolve({ data: [], error: null });
        },
      }),
    },
    auth: {
      admin: {
        deleteUser: (id: string) => {
          calls.deleteUser.push(id);
          return Promise.resolve({
            data: { user: null },
            error: options.deleteError ?? null,
          });
        },
      },
    },
  };
  return { admin: admin as unknown as SupabaseClient, calls };
}

Deno.test("delete-account tanpa JWT ditolak 401", async () => {
  const { admin } = makeAdmin();
  const response = await deleteAccount(makeRequest(), {
    authenticate: requireUser,
    admin,
  });

  assertEquals(response.status, 401);
  assertEquals((await response.json()).error, "unauthorized");
});

Deno.test("delete-account menolak konfirmasi yang salah", async () => {
  let authenticated = false;
  const { admin } = makeAdmin();
  const response = await deleteAccount(makeRequest({ confirm: "hapus" }), {
    authenticate: () => {
      authenticated = true;
      return Promise.resolve({ user: makeUser() });
    },
    admin,
  });

  assertEquals(response.status, 400);
  assertEquals((await response.json()).error, "invalid_input");
  assertEquals(authenticated, false);
});

Deno.test("akun tertaut dengan sesi lama minta re-auth", async () => {
  const { admin, calls } = makeAdmin();
  const response = await deleteAccount(makeRequest(), {
    authenticate: () =>
      Promise.resolve({
        user: makeUser({ last_sign_in_at: "2026-12-10T11:00:00Z" }),
      }),
    admin,
    now: () => NOW_SECONDS,
  });

  assertEquals(response.status, 403);
  assertEquals((await response.json()).error, "reauth_required");
  assertEquals(calls.deleteUser, []);
});

Deno.test("akun tertaut dengan sesi baru dihapus beserta file", async () => {
  const { admin, calls } = makeAdmin({
    files: [{ name: "struk-a.jpg" }, { name: "struk-b.jpg" }],
  });
  const response = await deleteAccount(makeRequest(), {
    authenticate: () => Promise.resolve({ user: makeUser() }),
    admin,
    now: () => NOW_SECONDS,
  });

  assertEquals(response.status, 200);
  assertEquals(await response.json(), { deleted: true });
  assertEquals(calls.deleteUser, [USER_ID]);
  assertEquals(calls.removed, [[
    `${USER_ID}/struk-a.jpg`,
    `${USER_ID}/struk-b.jpg`,
  ]]);
});

Deno.test("akun anonim boleh hapus walau sesi lama", async () => {
  const { admin, calls } = makeAdmin();
  const response = await deleteAccount(makeRequest(), {
    authenticate: () =>
      Promise.resolve({
        user: makeUser({
          is_anonymous: true,
          last_sign_in_at: "2026-01-01T00:00:00Z",
        }),
      }),
    admin,
    now: () => NOW_SECONDS,
  });

  assertEquals(response.status, 200);
  assertEquals(calls.deleteUser, [USER_ID]);
});

Deno.test("gagal menghapus auth user mengembalikan 500", async () => {
  const { admin } = makeAdmin({
    deleteError: { message: "db down" },
  });
  const response = await deleteAccount(makeRequest(), {
    authenticate: () => Promise.resolve({ user: makeUser() }),
    admin,
    now: () => NOW_SECONDS,
  });

  assertEquals(response.status, 500);
  assertEquals((await response.json()).error, "delete_failed");
});
