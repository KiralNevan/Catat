import { assertEquals } from "jsr:@std/assert@1";
import { matchWallet } from "./wallet_matcher.ts";

const wallets = [
  { id: "tunai", name: "Tunai" },
  { id: "ewallet", name: "E-wallet" },
  { id: "bank", name: "Rekening bank" },
];

Deno.test("matchWallet mengenali nama dompet", () => {
  assertEquals(matchWallet("tunai kopi 18rb", wallets), "tunai");
  assertEquals(matchWallet("pakai E-Wallet 20rb", wallets), "ewallet");
  assertEquals(matchWallet("bayar dari rekening bank", wallets), "bank");
});

Deno.test("matchWallet mengenali alias populer", () => {
  assertEquals(matchWallet("pakai gopay makan 25rb", wallets), "ewallet");
  assertEquals(matchWallet("ovo 10rb", wallets), "ewallet");
  assertEquals(matchWallet("bca 50rb", wallets), "bank");
  assertEquals(matchWallet("cash 5rb", wallets), "tunai");
});

Deno.test("matchWallet tidak menebak dari merchant", () => {
  assertEquals(matchWallet("indomaret 25rb", wallets), null);
  assertEquals(matchWallet("makan siang 25rb", wallets), null);
});

Deno.test("matchWallet mengabaikan dompet terhapus", () => {
  assertEquals(
    matchWallet("gopay 10rb", [
      { id: "ewallet", name: "E-wallet", deleted_at: "2026-01-01" },
    ]),
    null,
  );
});
