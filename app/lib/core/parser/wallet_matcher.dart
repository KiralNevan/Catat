import '../db/app_database.dart';
import 'category_matcher.dart';

const _walletAliases = <String, String>{
  'gopay': 'E-wallet',
  'go pay': 'E-wallet',
  'ovo': 'E-wallet',
  'dana': 'E-wallet',
  'shopeepay': 'E-wallet',
  'shopee pay': 'E-wallet',
  'linkaja': 'E-wallet',
  'link aja': 'E-wallet',
  'tunai': 'Tunai',
  'cash': 'Tunai',
  'rekening': 'Rekening bank',
  'bank': 'Rekening bank',
  'bca': 'Rekening bank',
  'bca digital': 'Rekening bank',
  'bri': 'Rekening bank',
  'bni': 'Rekening bank',
  'mandiri': 'Rekening bank',
  'bsi': 'Rekening bank',
  'jago': 'Rekening bank',
  'bank jago': 'Rekening bank',
  'seabank': 'Rekening bank',
  'sea bank': 'Rekening bank',
  'jenius': 'Rekening bank',
  'permata': 'Rekening bank',
  'cimb': 'Rekening bank',
  'danamon': 'Rekening bank',
};

/// Mencocokkan nama dompet atau alias umum. Tidak menebak dari merchant.
/// Rule hasil belajar user dipakai sebelum alias/nama bawaan.
String? matchWallet(
  String text,
  List<Wallet> wallets, {
  List<WalletRule> rules = const [],
}) {
  final normalized = normalizeCategoryText(text);
  if (normalized.isEmpty) return null;
  final haystack = ' $normalized ';
  final activeWalletIds = {
    for (final wallet in wallets)
      if (wallet.deletedAt == null) wallet.id,
  };

  final orderedRules = [...rules]
    ..sort(
      (a, b) => normalizeCategoryText(
        b.pattern,
      ).length.compareTo(normalizeCategoryText(a.pattern).length),
    );
  for (final rule in orderedRules) {
    if (!activeWalletIds.contains(rule.walletId)) continue;
    final pattern = normalizeCategoryText(rule.pattern);
    if (pattern.isEmpty) continue;
    if (haystack.contains(' $pattern ')) return rule.walletId;
  }

  final orderedWallets = [...wallets]
    ..sort(
      (a, b) => normalizeCategoryText(
        b.name,
      ).length.compareTo(normalizeCategoryText(a.name).length),
    );
  for (final wallet in orderedWallets) {
    if (wallet.deletedAt != null) continue;
    final name = normalizeCategoryText(wallet.name);
    if (name.isEmpty) continue;
    if (haystack.contains(' $name ')) return wallet.id;
  }

  final aliases = _walletAliases.entries.toList()
    ..sort((a, b) => b.key.length.compareTo(a.key.length));
  for (final entry in aliases) {
    if (!haystack.contains(' ${entry.key} ')) continue;
    final target = entry.value.toLowerCase();
    for (final wallet in orderedWallets) {
      if (wallet.deletedAt != null) continue;
      if (wallet.name.toLowerCase() == target) return wallet.id;
    }
  }

  return null;
}

/// Membersihkan penyebutan dompet dari judul transaksi, mis.
/// "bakso malang bca" menjadi "bakso malang".
String stripWalletMentions(
  String text,
  List<Wallet> wallets, {
  List<WalletRule> rules = const [],
}) {
  final activeWalletIds = {
    for (final wallet in wallets)
      if (wallet.deletedAt == null) wallet.id,
  };
  final patterns =
      (<String>{
          ..._walletAliases.keys,
          for (final rule in rules)
            if (activeWalletIds.contains(rule.walletId)) rule.pattern.trim(),
          for (final wallet in wallets)
            if (wallet.deletedAt == null && wallet.name.trim().length > 1)
              wallet.name.trim(),
        }..removeWhere((pattern) => pattern.isEmpty)).toList()
        ..sort((a, b) => b.length.compareTo(a.length));

  const connector = r'(?:(?:pakai|pake|by|via|dari|di|ke|lewat)\s+)?';
  var cleaned = text;
  for (final pattern in patterns) {
    cleaned = cleaned.replaceAll(
      RegExp(
        '(?<![\\w])$connector${RegExp.escape(pattern)}(?![\\w])',
        caseSensitive: false,
      ),
      ' ',
    );
  }
  return cleaned
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceAll(RegExp(r'^[\s,.;:+\-&]+|[\s,.;:+\-&]+$'), '')
      .trim();
}
