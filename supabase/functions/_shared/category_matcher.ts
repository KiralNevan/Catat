export type MerchantRuleRow = { pattern: string; category_id: string };
export type CategoryRowForMatcher = {
  id: string;
  name: string;
  kind: string;
  sort_order?: number;
  deleted_at?: string | null;
};

export type CategoryMatch = { categoryId: string; kind: string };

export function normalizeCategoryText(input: string): string {
  return input
    .toLowerCase()
    .replace(/[^a-z0-9\s]/g, " ")
    .replace(/\s+/g, " ")
    .trim();
}

export function isValidMerchantPattern(input: string): boolean {
  const trimmed = input.trim();
  if (trimmed.length === 0) return false;
  if (!/^[A-Za-z0-9 -]+$/.test(trimmed)) return false;
  const normalized = normalizeCategoryText(trimmed);
  if (normalized.length < 2 || normalized.length > 40) return false;
  return !normalized.startsWith("-") && !normalized.endsWith("-");
}

export function matchCategory(
  text: string,
  rules: MerchantRuleRow[],
  categories: CategoryRowForMatcher[],
): string | null {
  return matchCategoryDetailed(text, rules, categories)?.categoryId ?? null;
}

export function matchCategoryDetailed(
  text: string,
  rules: MerchantRuleRow[],
  categories: CategoryRowForMatcher[],
): CategoryMatch | null {
  const normalized = normalizeCategoryText(text);
  if (normalized.length === 0) return null;
  const haystack = ` ${normalized} `;

  const ordered = [...rules].sort((a, b) => {
    const byTokens = tokenCount(b.pattern) - tokenCount(a.pattern);
    if (byTokens !== 0) return byTokens;
    return b.pattern.length - a.pattern.length;
  });

  for (const rule of ordered) {
    if (!isValidMerchantPattern(rule.pattern)) continue;
    const pattern = normalizeCategoryText(rule.pattern);
    if (pattern.length === 0) continue;
    if (!haystack.includes(` ${pattern} `)) continue;
    const category = categories.find((item) =>
      item.id === rule.category_id &&
      (item.deleted_at === null || item.deleted_at === undefined)
    );
    if (category) {
      return { categoryId: category.id, kind: category.kind };
    }
  }

  const entries = Object.entries(BUILT_IN_KEYWORDS)
    .sort((a, b) => b[0].length - a[0].length);
  for (const [keyword, name] of entries) {
    if (!haystack.includes(` ${keyword} `)) continue;
    const category = categories.find((item) =>
      (item.deleted_at === null || item.deleted_at === undefined) &&
      item.name.toLowerCase() === name.toLowerCase()
    );
    if (category) {
      return { categoryId: category.id, kind: category.kind };
    }
  }

  return null;
}

export function suggestCategoryCandidates(
  note: string,
  kind: string,
  categories: CategoryRowForMatcher[],
  excludeId: string | null = null,
  limit = 3,
): CategoryRowForMatcher[] {
  const normalized = normalizeCategoryText(note);
  const scored = categories
    .filter((item) =>
      item.kind === kind &&
      item.id !== excludeId &&
      (item.deleted_at === null || item.deleted_at === undefined)
    )
    .map((item) => {
      let score = 0;
      for (const [keyword, name] of Object.entries(BUILT_IN_KEYWORDS)) {
        if (
          name.toLowerCase() === item.name.toLowerCase() &&
          normalized.includes(keyword)
        ) {
          score += keyword.length;
        }
      }
      return { item, score };
    })
    .sort((a, b) =>
      b.score - a.score ||
      (a.item.sort_order ?? 0) - (b.item.sort_order ?? 0) ||
      a.item.name.localeCompare(b.item.name)
    );

  return scored.slice(0, Math.max(0, limit)).map((entry) => entry.item);
}

function tokenCount(pattern: string): number {
  return normalizeCategoryText(pattern).split(" ").filter((token) =>
    token.length > 0
  ).length;
}

export const BUILT_IN_KEYWORDS: Record<string, string> = {
  indomaret: "Belanja",
  alfamart: "Belanja",
  alfamidi: "Belanja",
  supermarket: "Belanja",
  minimarket: "Belanja",
  belanja: "Belanja",
  makan: "Makanan",
  nasi: "Makanan",
  mie: "Makanan",
  ayam: "Makanan",
  bakso: "Makanan",
  sate: "Makanan",
  warteg: "Makanan",
  resto: "Makanan",
  restoran: "Makanan",
  teh: "Makanan",
  minum: "Makanan",
  minuman: "Makanan",
  susu: "Makanan",
  tempe: "Makanan",
  tahu: "Makanan",
  telur: "Makanan",
  roti: "Makanan",
  kopi: "Nongkrong",
  cafe: "Nongkrong",
  kafe: "Nongkrong",
  ojol: "Transportasi",
  gojek: "Transportasi",
  grab: "Transportasi",
  bensin: "Transportasi",
  parkir: "Transportasi",
  tol: "Transportasi",
  bus: "Transportasi",
  kereta: "Transportasi",
  listrik: "Tagihan",
  internet: "Tagihan",
  pulsa: "Tagihan",
  token: "Tagihan",
  obat: "Kesehatan",
  dokter: "Kesehatan",
  apotek: "Kesehatan",
  buku: "Pendidikan",
  kursus: "Pendidikan",
  sekolah: "Pendidikan",
  kuliah: "Pendidikan",
  nonton: "Hiburan",
  bioskop: "Hiburan",
  game: "Hiburan",
  gaji: "Gaji",
  gajian: "Gaji",
  freelance: "Freelance",
  bonus: "Gaji",
  "dapat transferan": "Gaji",
  "terima transfer": "Gaji",
};
