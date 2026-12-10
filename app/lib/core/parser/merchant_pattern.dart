import 'category_matcher.dart';

const _stopwords = <String>{
  'makan',
  'minum',
  'sarapan',
  'siang',
  'pagi',
  'sore',
  'malam',
  'tadi',
  'kemarin',
  'besok',
  'hari',
  'ini',
  'itu',
  'beli',
  'belanja',
  'bayar',
  'di',
  'ke',
  'dari',
  'untuk',
  'pakai',
  'dengan',
  'dan',
  'yang',
  'aku',
  'saya',
  'sudah',
  'udah',
  'barusan',
  'sekarang',
  'uang',
  'rb',
  'ribu',
  'jt',
  'juta',
  'k',
};

/// Mengambil satu kandidat merchant dari teks transaksi. Kembalikan null bila
/// teks hanya berisi nominal atau kata umum.
String? suggestMerchantPattern(String? rawText, String? note) {
  // Note adalah teks yang dilihat/diedit pengguna. rawText bisa berasal dari
  // capture lama, jadi jangan dipakai kalau note sudah tersedia.
  final source = (note?.trim().isNotEmpty ?? false)
      ? note!.trim()
      : (rawText?.trim() ?? '');
  if (source.isEmpty) return null;

  final candidates = <String>[];
  for (final match in RegExp(r'[A-Za-z][A-Za-z0-9-]*').allMatches(source)) {
    final token = match.group(0)!;
    if (RegExp(r'^[0-9]+$').hasMatch(token)) continue;
    final normalized = normalizeCategoryText(token);
    if (normalized.isEmpty) continue;
    if (_stopwords.contains(normalized)) continue;
    final first = normalized.split(' ').first;
    if (_stopwords.contains(first)) continue;
    if (!isValidMerchantPattern(normalized)) continue;
    candidates.add(normalized);
  }
  if (candidates.isEmpty) return null;

  candidates.sort((a, b) {
    final byTokens = b.split(' ').length.compareTo(a.split(' ').length);
    if (byTokens != 0) return byTokens;
    return b.length.compareTo(a.length);
  });
  return candidates.first;
}
