import '../db/app_database.dart';
import 'category_matcher.dart';

const _walletAliases = <String, String>{
  'gopay': 'E-wallet',
  'go pay': 'E-wallet',
  'ovo': 'E-wallet',
  'dana': 'E-wallet',
  'shopeepay': 'E-wallet',
  'shopee pay': 'E-wallet',
  'tunai': 'Tunai',
  'cash': 'Tunai',
  'rekening': 'Rekening bank',
  'bank': 'Rekening bank',
  'bca': 'Rekening bank',
  'bri': 'Rekening bank',
  'bni': 'Rekening bank',
  'mandiri': 'Rekening bank',
};

/// Mencocokkan nama dompet atau alias umum. Tidak menebak dari merchant.
String? matchWallet(String text, List<Wallet> wallets) {
  final normalized = normalizeCategoryText(text);
  if (normalized.isEmpty) return null;
  final haystack = ' $normalized ';

  for (final wallet in wallets) {
    if (wallet.deletedAt != null) continue;
    final name = normalizeCategoryText(wallet.name);
    if (name.isEmpty) continue;
    if (haystack.contains(' $name ')) return wallet.id;
  }

  for (final entry in _walletAliases.entries) {
    if (!haystack.contains(' ${entry.key} ')) continue;
    final target = entry.value.toLowerCase();
    for (final wallet in wallets) {
      if (wallet.deletedAt != null) continue;
      if (wallet.name.toLowerCase() == target) return wallet.id;
    }
  }

  return null;
}

/// Membersihkan penyebutan dompet dari judul transaksi, mis.
/// "bakso malang bca" menjadi "bakso malang".
String stripWalletMentions(String text, List<Wallet> wallets) {
  final patterns = <String>{
    ..._walletAliases.keys,
    for (final wallet in wallets)
      if (wallet.deletedAt == null && wallet.name.trim().length > 1)
        wallet.name.trim(),
  }.toList()..sort((a, b) => b.length.compareTo(a.length));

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
