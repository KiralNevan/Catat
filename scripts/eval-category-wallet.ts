import {
  type CategoryRowForMatcher,
  matchCategoryDetailed,
} from "../supabase/functions/_shared/category_matcher.ts";
import {
  matchWallet,
  stripWalletMentions,
  type WalletRowForMatcher,
} from "../supabase/functions/_shared/wallet_matcher.ts";

type EvalCase = {
  text: string;
  kind: string;
  category: string | null;
  wallet: string | null;
};

const datasetUrl = new URL(
  "../shared/eval/category_wallet_cases.json",
  import.meta.url,
);
const dataset = JSON.parse(await Deno.readTextFile(datasetUrl)) as {
  cases: EvalCase[];
};

const categories: CategoryRowForMatcher[] = [
  { id: "makanan", name: "Makanan", kind: "expense", sort_order: 10 },
  { id: "transport", name: "Transportasi", kind: "expense", sort_order: 20 },
  { id: "belanja", name: "Belanja", kind: "expense", sort_order: 30 },
  { id: "tagihan", name: "Tagihan", kind: "expense", sort_order: 40 },
  { id: "hiburan", name: "Hiburan", kind: "expense", sort_order: 50 },
  { id: "nongkrong", name: "Nongkrong", kind: "expense", sort_order: 60 },
  { id: "kesehatan", name: "Kesehatan", kind: "expense", sort_order: 70 },
  { id: "pendidikan", name: "Pendidikan", kind: "expense", sort_order: 80 },
  {
    id: "keluarga",
    name: "Kirim ke orang tua",
    kind: "expense",
    sort_order: 90,
  },
  { id: "tabungan", name: "Tabungan", kind: "expense", sort_order: 100 },
  { id: "lain-expense", name: "Lain-lain", kind: "expense", sort_order: 110 },
  { id: "gaji", name: "Gaji", kind: "income", sort_order: 10 },
  { id: "uang-saku", name: "Uang saku", kind: "income", sort_order: 20 },
  { id: "freelance", name: "Freelance", kind: "income", sort_order: 30 },
  { id: "lain-income", name: "Lain-lain", kind: "income", sort_order: 40 },
];
const categoryNames = new Map(categories.map((item) => [item.id, item.name]));

const wallets: WalletRowForMatcher[] = [
  { id: "ewallet", name: "E-wallet" },
  { id: "bank", name: "Rekening bank" },
  { id: "tunai", name: "Tunai" },
];
const walletNames = new Map(wallets.map((item) => [item.id, item.name]));

let categoryResolved = 0;
let categoryCorrect = 0;
let categoryWrong = 0;
let walletResolved = 0;
let walletExpected = 0;
let walletCorrect = 0;
let walletWrong = 0;
let kindCorrect = 0;
let needsLlm = 0;
const wrongCategories: string[] = [];
const wrongWallets: string[] = [];

for (const item of dataset.cases) {
  const walletId = matchWallet(item.text, wallets);
  const walletName = walletId ? walletNames.get(walletId) ?? null : null;
  if (walletName !== null) walletResolved++;
  if (item.wallet !== null) {
    walletExpected++;
    if (walletName === item.wallet) {
      walletCorrect++;
    } else {
      walletWrong++;
      wrongWallets.push(
        `${item.text}: got ${walletName ?? "null"}, expected ${item.wallet}`,
      );
    }
  } else if (walletName !== null) {
    walletWrong++;
    wrongWallets.push(`${item.text}: got ${walletName}, expected null`);
  }

  const categoryText = stripWalletMentions(item.text, wallets);
  const match = matchCategoryDetailed(categoryText, [], categories);
  const categoryName = match
    ? categoryNames.get(match.categoryId) ?? null
    : null;
  if (categoryName !== null) {
    categoryResolved++;
    if (categoryName === item.category) {
      categoryCorrect++;
      if (match?.kind === item.kind) kindCorrect++;
    } else {
      categoryWrong++;
      wrongCategories.push(
        `${item.text}: got ${categoryName}/${match?.kind}, expected ${item.category}/${item.kind}`,
      );
    }
  } else if (item.category !== null) {
    needsLlm++;
  }
}

const total = dataset.cases.length;
const pct = (value: number, denominator = total) =>
  denominator === 0 ? "0.0%" : `${((value / denominator) * 100).toFixed(1)}%`;

console.log(`Dataset: ${total} kasus`);
console.log(
  `Kategori deterministik: ${categoryResolved} (${
    pct(categoryResolved)
  }) resolve, ` +
    `${categoryCorrect} benar, ${categoryWrong} salah`,
);
console.log(
  `Akurasi kategori pada yang resolve: ${
    pct(categoryCorrect, categoryResolved)
  }`,
);
console.log(
  `Kind benar pada yang resolve: ${pct(kindCorrect, categoryResolved)}`,
);
console.log(
  `Dompet deterministik: ${walletResolved} resolve, ${walletCorrect} benar, ` +
    `${walletWrong} salah`,
);
console.log(
  `Akurasi dompet (kasus ber-dompet): ${pct(walletCorrect, walletExpected)} ` +
    `(${walletCorrect}/${walletExpected})`,
);
console.log(
  `Perlu LLM (kategori belum resolve): ${needsLlm} (${pct(needsLlm)})`,
);

if (wrongCategories.length > 0) {
  console.log("\nKategori salah (deterministik):");
  for (const line of wrongCategories.slice(0, 20)) console.log(`- ${line}`);
}
if (wrongWallets.length > 0) {
  console.log("\nDompet salah (deterministik):");
  for (const line of wrongWallets.slice(0, 20)) console.log(`- ${line}`);
}

if (categoryWrong > 0 || walletWrong > 0) Deno.exit(1);
