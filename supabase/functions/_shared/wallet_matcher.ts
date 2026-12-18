import { normalizeCategoryText } from "./category_matcher.ts";

export type WalletRowForMatcher = {
  id: string;
  name: string;
  deleted_at?: string | null;
};

export type WalletRuleRow = {
  pattern: string;
  wallet_id: string;
};

const WALLET_ALIASES: Record<string, string> = {
  gopay: "E-wallet",
  "go pay": "E-wallet",
  ovo: "E-wallet",
  dana: "E-wallet",
  shopeepay: "E-wallet",
  "shopee pay": "E-wallet",
  linkaja: "E-wallet",
  "link aja": "E-wallet",
  tunai: "Tunai",
  cash: "Tunai",
  rekening: "Rekening bank",
  bank: "Rekening bank",
  bca: "Rekening bank",
  "bca digital": "Rekening bank",
  bri: "Rekening bank",
  bni: "Rekening bank",
  mandiri: "Rekening bank",
  bsi: "Rekening bank",
  jago: "Rekening bank",
  "bank jago": "Rekening bank",
  seabank: "Rekening bank",
  "sea bank": "Rekening bank",
  jenius: "Rekening bank",
  permata: "Rekening bank",
  cimb: "Rekening bank",
  danamon: "Rekening bank",
};

export function matchWallet(
  text: string,
  wallets: WalletRowForMatcher[],
  rules: WalletRuleRow[] = [],
): string | null {
  const normalized = normalizeCategoryText(text);
  if (normalized.length === 0) return null;
  const haystack = ` ${normalized} `;
  const activeWalletIds = new Set(
    wallets
      .filter((wallet) =>
        wallet.deleted_at === null || wallet.deleted_at === undefined
      )
      .map((wallet) => wallet.id),
  );

  const orderedRules = [...rules].sort((a, b) =>
    normalizeCategoryText(b.pattern).length -
    normalizeCategoryText(a.pattern).length
  );
  for (const rule of orderedRules) {
    if (!activeWalletIds.has(rule.wallet_id)) continue;
    const pattern = normalizeCategoryText(rule.pattern);
    if (pattern.length === 0) continue;
    if (haystack.includes(` ${pattern} `)) return rule.wallet_id;
  }

  const orderedWallets = [...wallets].sort((a, b) =>
    normalizeCategoryText(b.name).length - normalizeCategoryText(a.name).length
  );
  for (const wallet of orderedWallets) {
    if (wallet.deleted_at !== null && wallet.deleted_at !== undefined) continue;
    const name = normalizeCategoryText(wallet.name);
    if (name.length === 0) continue;
    if (haystack.includes(` ${name} `)) return wallet.id;
  }

  const aliases = Object.entries(WALLET_ALIASES).sort((a, b) =>
    b[0].length - a[0].length
  );
  for (const [alias, target] of aliases) {
    if (!haystack.includes(` ${alias} `)) continue;
    const wallet = orderedWallets.find((item) =>
      (item.deleted_at === null || item.deleted_at === undefined) &&
      item.name.toLowerCase() === target.toLowerCase()
    );
    if (wallet) return wallet.id;
  }

  return null;
}

/** Membersihkan penyebutan dompet dari judul, mis. "bakso bca" -> "bakso". */
export function stripWalletMentions(
  text: string,
  wallets: WalletRowForMatcher[],
  rules: WalletRuleRow[] = [],
): string {
  const activeWalletIds = new Set(
    wallets
      .filter((wallet) =>
        wallet.deleted_at === null || wallet.deleted_at === undefined
      )
      .map((wallet) => wallet.id),
  );
  const patterns = new Set<string>([
    ...Object.keys(WALLET_ALIASES),
    ...rules
      .filter((rule) => activeWalletIds.has(rule.wallet_id))
      .map((rule) => rule.pattern.trim())
      .filter((pattern) => pattern.length > 0),
    ...wallets
      .filter((wallet) =>
        (wallet.deleted_at === null || wallet.deleted_at === undefined) &&
        wallet.name.trim().length > 1
      )
      .map((wallet) => wallet.name.trim()),
  ]);

  const connector = String.raw`(?:(?:pakai|pake|by|via|dari|di|ke|lewat)\s+)?`;
  let cleaned = text;
  for (const pattern of [...patterns].sort((a, b) => b.length - a.length)) {
    const escaped = pattern.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
    cleaned = cleaned.replace(
      new RegExp(`(?<![\\w])${connector}${escaped}(?![\\w])`, "gi"),
      " ",
    );
  }
  return cleaned
    .replace(/\s+/g, " ")
    .replace(/^[\s,.;:+&-]+|[\s,.;:+&-]+$/g, "")
    .trim();
}
