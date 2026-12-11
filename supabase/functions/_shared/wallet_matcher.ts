import { normalizeCategoryText } from "./category_matcher.ts";

export type WalletRowForMatcher = {
  id: string;
  name: string;
  deleted_at?: string | null;
};

const WALLET_ALIASES: Record<string, string> = {
  gopay: "E-wallet",
  "go pay": "E-wallet",
  ovo: "E-wallet",
  dana: "E-wallet",
  shopeepay: "E-wallet",
  "shopee pay": "E-wallet",
  tunai: "Tunai",
  cash: "Tunai",
  rekening: "Rekening bank",
  bank: "Rekening bank",
  bca: "Rekening bank",
  bri: "Rekening bank",
  bni: "Rekening bank",
  mandiri: "Rekening bank",
};

export function matchWallet(
  text: string,
  wallets: WalletRowForMatcher[],
): string | null {
  const normalized = normalizeCategoryText(text);
  if (normalized.length === 0) return null;
  const haystack = ` ${normalized} `;

  for (const wallet of wallets) {
    if (wallet.deleted_at !== null && wallet.deleted_at !== undefined) continue;
    const name = normalizeCategoryText(wallet.name);
    if (name.length === 0) continue;
    if (haystack.includes(` ${name} `)) return wallet.id;
  }

  for (const [alias, target] of Object.entries(WALLET_ALIASES)) {
    if (!haystack.includes(` ${alias} `)) continue;
    const wallet = wallets.find((item) =>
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
): string {
  const patterns = new Set<string>([
    ...Object.keys(WALLET_ALIASES),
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
