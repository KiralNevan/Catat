import {
  isValidMerchantPattern,
  matchCategory,
  matchCategoryDetailed,
  normalizeCategoryText,
} from "./category_matcher.ts";
import { assertEquals } from "jsr:@std/assert@1";
import { suggestCategoryCandidates } from "./category_matcher.ts";

const categories = [
  { id: "makan", name: "Makanan", kind: "expense" },
  { id: "belanja", name: "Belanja", kind: "expense" },
  { id: "transport", name: "Transportasi", kind: "expense" },
  { id: "nongkrong", name: "Nongkrong", kind: "expense" },
  { id: "hiburan", name: "Hiburan", kind: "expense" },
  { id: "tagihan", name: "Tagihan", kind: "expense" },
  { id: "kesehatan", name: "Kesehatan", kind: "expense" },
  { id: "pendidikan", name: "Pendidikan", kind: "expense" },
  { id: "gaji", name: "Gaji", kind: "income" },
  { id: "uang-saku", name: "Uang saku", kind: "income" },
  { id: "lain-income", name: "Lain-lain", kind: "income" },
  { id: "lain-expense", name: "Lain-lain", kind: "expense" },
];

Deno.test("matcher menormalisasi huruf, tanda baca, dan spasi", () => {
  assertEquals(
    normalizeCategoryText("  Indomaret!!  Pontianak "),
    "indomaret pontianak",
  );
  assertEquals(normalizeCategoryText("go-pay"), "go pay");
});

Deno.test("matcher memvalidasi pattern", () => {
  assertEquals(isValidMerchantPattern("indomaret"), true);
  assertEquals(isValidMerchantPattern("Indomaret Pontianak"), true);
  assertEquals(isValidMerchantPattern("a"), false);
  assertEquals(isValidMerchantPattern(""), false);
  assertEquals(isValidMerchantPattern("a".repeat(41)), false);
  assertEquals(isValidMerchantPattern("indom@ret"), false);
  assertEquals(isValidMerchantPattern("indomaret!"), false);
});

Deno.test("matcher memakai rule merchant lebih dulu", () => {
  const rules = [{ pattern: "indomaret", category_id: "belanja" }];
  assertEquals(matchCategory("Indomaret", rules, categories), "belanja");
  assertEquals(
    matchCategory("makan di INDOMARET", rules, categories),
    "belanja",
  );
});

Deno.test("matcher tidak mencocokkan substring liar", () => {
  const rules = [{ pattern: "apel", category_id: "makan" }];
  assertEquals(matchCategory("apelmalang", rules, categories), null);
  assertEquals(matchCategory("beli apel malang", rules, categories), "makan");
});

Deno.test("matcher memilih pattern terpanjang", () => {
  const rules = [
    { pattern: "indomaret", category_id: "belanja" },
    { pattern: "indomaret pontianak", category_id: "makan" },
  ];
  assertEquals(
    matchCategory("belanja di indomaret pontianak", rules, categories),
    "makan",
  );
});

Deno.test("matcher memakai kamus bawaan tanpa rule", () => {
  assertEquals(matchCategory("indomaret", [], categories), "belanja");
  assertEquals(matchCategory("ojol ke kampus", [], categories), "transport");
  assertEquals(matchCategory("kopi sore", [], categories), "nongkrong");
});

Deno.test("matcher tidak menganggap gopay sebagai transportasi", () => {
  assertEquals(matchCategory("es teh manis hangat", [], categories), "makan");
  assertEquals(matchCategory("tempe 1000 gopay", [], categories), "makan");
  assertEquals(matchCategory("top up gopay 50000", [], categories), null);
});

Deno.test("matcher mengenali kata sehari-hari yang umum", () => {
  assertEquals(matchCategory("gorengan 10000 tunai", [], categories), "makan");
  assertEquals(matchCategory("taksi online 30rb", [], categories), "transport");
  assertEquals(matchCategory("netflix 54rb", [], categories), "hiburan");
  assertEquals(matchCategory("laundry 30rb", [], categories), "lain-expense");
  assertEquals(matchCategory("bpjs bulan ini", [], categories), "tagihan");
  assertEquals(matchCategory("vitamin 50rb", [], categories), "kesehatan");
  assertEquals(matchCategory("spp sekolah", [], categories), "pendidikan");
  assertEquals(matchCategory("beli kado 100rb", [], categories), "belanja");
});

Deno.test("frase pemasukan menang atas kata biasa", () => {
  const allowance = matchCategoryDetailed("uang saku 500rb", [], categories);
  assertEquals(allowance?.categoryId, "uang-saku");
  assertEquals(allowance?.kind, "income");

  const profit = matchCategoryDetailed("profit usaha 1jt", [], categories);
  assertEquals(profit?.categoryId, "lain-income");
  assertEquals(profit?.kind, "income");
});

Deno.test("matcher mengenali pemasukan", () => {
  const match = matchCategoryDetailed("gaji bulan ini", [], categories);
  assertEquals(match?.categoryId, "gaji");
  assertEquals(match?.kind, "income");
});

Deno.test("matcher mengenali jual barang sebagai pemasukan", () => {
  const sale = matchCategoryDetailed(
    "jual saham untuk 10 juta",
    [],
    categories,
  );
  assertEquals(sale?.categoryId, "lain-income");
  assertEquals(sale?.kind, "income");
});

Deno.test("suggestCategoryCandidates mengutamakan kata kunci dan maksimal 3", () => {
  const all = [
    { id: "makan", name: "Makanan", kind: "expense", sort_order: 10 },
    { id: "belanja", name: "Belanja", kind: "expense", sort_order: 20 },
    { id: "transport", name: "Transportasi", kind: "expense", sort_order: 30 },
    { id: "nongkrong", name: "Nongkrong", kind: "expense", sort_order: 40 },
    { id: "gaji", name: "Gaji", kind: "income", sort_order: 10 },
  ];

  const coffee = suggestCategoryCandidates("kopi sore", "expense", all);
  assertEquals(coffee[0].id, "nongkrong");
  assertEquals(coffee.length, 3);

  const withoutChosen = suggestCategoryCandidates(
    "indomaret",
    "expense",
    all,
    "belanja",
  );
  assertEquals(withoutChosen.some((item) => item.id === "belanja"), false);
  assertEquals(withoutChosen.length, 3);
});

Deno.test("pattern berisi SQL diperlakukan sebagai teks invalid", () => {
  const rules = [
    { pattern: "'; drop table transactions; --", category_id: "makan" },
  ];
  assertEquals(matchCategory("makan 25rb", rules, categories), "makan");
});

Deno.test("matcher mengabaikan rule invalid atau kategori hilang", () => {
  assertEquals(
    matchCategory("indomaret", [
      { pattern: "indomaret", category_id: "kategori-hilang" },
    ], categories),
    "belanja",
  );
  assertEquals(
    matchCategory("indomaret", [
      { pattern: "indomaret", category_id: "makan" },
      { pattern: "x", category_id: "belanja" },
    ], categories),
    "makan",
  );
});
