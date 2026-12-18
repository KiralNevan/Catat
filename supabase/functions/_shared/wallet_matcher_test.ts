import { assertEquals } from "jsr:@std/assert@1";
import { matchCategory } from "./category_matcher.ts";
import { matchWallet, stripWalletMentions } from "./wallet_matcher.ts";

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

Deno.test("matchWallet mengenali alias tambahan", () => {
  assertEquals(matchWallet("bayar pakai linkaja 10rb", wallets), "ewallet");
  assertEquals(matchWallet("transfer bsi 50rb", wallets), "bank");
  assertEquals(matchWallet("pakai jago 20rb", wallets), "bank");
  assertEquals(matchWallet("seabank 100rb", wallets), "bank");
  assertEquals(matchWallet("jenius 25rb", wallets), "bank");
  assertEquals(matchWallet("bca digital 30rb", wallets), "bank");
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

Deno.test("stripWalletMentions membersihkan nama dan alias dompet", () => {
  assertEquals(
    stripWalletMentions("bakso malang bca", wallets),
    "bakso malang",
  );
  assertEquals(stripWalletMentions("tempe gopay", wallets), "tempe");
  assertEquals(stripWalletMentions("kopi tunai", wallets), "kopi");
  assertEquals(
    stripWalletMentions("tisu pakai blue by BCA", wallets),
    "tisu pakai blue",
  );
  assertEquals(stripWalletMentions("bayar pakai gopay", wallets), "bayar");
  assertEquals(stripWalletMentions("makan siang", wallets), "makan siang");
});

Deno.test("matchWallet memakai rule user sebelum alias bawaan", () => {
  const rules = [{ pattern: "blue", wallet_id: "bank" }];
  assertEquals(
    matchWallet("kopi blue 20000", wallets, rules),
    "bank",
  );
  assertEquals(
    stripWalletMentions("kopi blue 20000", wallets, rules),
    "kopi 20000",
  );
  const override = [{ pattern: "gopay", wallet_id: "tunai" }];
  assertEquals(
    matchWallet("pakai gopay makan 25rb", wallets, override),
    "tunai",
  );
});

Deno.test("matchWallet mengabaikan rule yang dompetnya sudah dihapus", () => {
  const rules = [{ pattern: "blue", wallet_id: "bank" }];
  const deleted = wallets.map((wallet) =>
    wallet.id === "bank" ? { ...wallet, deleted_at: "2026-01-01" } : wallet
  );
  assertEquals(matchWallet("kopi blue 20000", deleted, rules), null);
  assertEquals(
    stripWalletMentions("kopi blue 20000", deleted, rules),
    "kopi blue 20000",
  );
});

Deno.test("kategori dicocokkan setelah sinyal dompet dibuang", () => {
  const categories = [
    { id: "makan", name: "Makanan", kind: "expense" },
    { id: "transport", name: "Transportasi", kind: "expense" },
  ];
  const cleaned = stripWalletMentions(
    "es teh manis hangat 5000 gopay",
    wallets,
  );
  assertEquals(matchCategory(cleaned, [], categories), "makan");
});
