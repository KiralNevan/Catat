import '../db/app_database.dart';

/// Normalisasi yang sama dipakai klien dan server. Hanya huruf, angka, dan
/// spasi; tanda hubung dan tanda baca menjadi pemisah token.
String normalizeCategoryText(String input) {
  return input
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

/// Pattern disimpan dalam bentuk ternormalisasi, 2-40 karakter, hanya huruf,
/// angka, spasi, dan tanda hubung.
bool isValidMerchantPattern(String input) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) return false;
  if (!RegExp(r'^[A-Za-z0-9 -]+$').hasMatch(trimmed)) return false;
  final normalized = normalizeCategoryText(trimmed);
  if (normalized.length < 2 || normalized.length > 40) return false;
  return !normalized.startsWith('-') && !normalized.endsWith('-');
}

class CategoryMatch {
  const CategoryMatch({required this.categoryId, required this.kind});

  final String categoryId;
  final String kind;
}

/// Urutan: merchant rules user (pattern terpanjang menang), lalu kamus bawaan.
String? matchCategory(
  String text,
  List<MerchantRule> rules,
  List<Category> categories,
) {
  return matchCategoryDetailed(text, rules, categories)?.categoryId;
}

CategoryMatch? matchCategoryDetailed(
  String text,
  List<MerchantRule> rules,
  List<Category> categories,
) {
  final normalized = normalizeCategoryText(text);
  if (normalized.isEmpty) return null;
  final haystack = ' $normalized ';

  final orderedRules = [...rules]
    ..sort((a, b) {
      final byTokens = _tokenCount(b.pattern).compareTo(_tokenCount(a.pattern));
      if (byTokens != 0) return byTokens;
      return b.pattern.length.compareTo(a.pattern.length);
    });

  for (final rule in orderedRules) {
    if (!isValidMerchantPattern(rule.pattern)) continue;
    final pattern = normalizeCategoryText(rule.pattern);
    if (pattern.isEmpty) continue;
    if (!haystack.contains(' $pattern ')) continue;

    final category = _findCategory(categories, rule.categoryId);
    if (category != null) {
      return CategoryMatch(categoryId: category.id, kind: category.kind);
    }
  }

  final entries = <({String keyword, String name, String kind})>[
    for (final entry in _incomeKeywords.entries)
      (keyword: entry.key, name: entry.value, kind: 'income'),
    for (final entry in _builtInKeywords.entries)
      (keyword: entry.key, name: entry.value, kind: 'expense'),
  ]..sort((a, b) => b.keyword.length.compareTo(a.keyword.length));
  for (final entry in entries) {
    if (!haystack.contains(' ${entry.keyword} ')) continue;
    final category = _findCategoryByName(
      categories,
      entry.name,
      kind: entry.kind,
    );
    if (category != null) {
      return CategoryMatch(categoryId: category.id, kind: category.kind);
    }
  }

  return null;
}

int _tokenCount(String pattern) =>
    normalizeCategoryText(pattern).split(' ').where((t) => t.isNotEmpty).length;

Category? _findCategory(List<Category> categories, String id) {
  for (final category in categories) {
    if (category.id == id && category.deletedAt == null) return category;
  }
  return null;
}

Category? _findCategoryByName(
  List<Category> categories,
  String name, {
  String? kind,
}) {
  for (final category in categories) {
    if (category.deletedAt != null) continue;
    if (kind != null && category.kind != kind) continue;
    if (category.name.toLowerCase() == name.toLowerCase()) return category;
  }
  return null;
}

const _incomeKeywords = <String, String>{
  'gaji': 'Gaji',
  'gajian': 'Gaji',
  'bonus': 'Gaji',
  'freelance': 'Freelance',
  'dapat transferan': 'Gaji',
  'terima transfer': 'Gaji',
  'jual': 'Lain-lain',
  'jualan': 'Lain-lain',
  'dagang': 'Lain-lain',
  'dagangan': 'Lain-lain',
  'omzet': 'Lain-lain',
  'komisi': 'Lain-lain',
  'dividen': 'Lain-lain',
  'cuan': 'Lain-lain',
  'untung': 'Lain-lain',
  'refund': 'Lain-lain',
  'cashback': 'Lain-lain',
  'menang': 'Lain-lain',
  'honor': 'Lain-lain',
  'honorarium': 'Lain-lain',
  'profit': 'Lain-lain',
  'keuntungan': 'Lain-lain',
  'uang saku': 'Uang saku',
};

const _builtInKeywords = <String, String>{
  'indomaret': 'Belanja',
  'alfamart': 'Belanja',
  'alfamidi': 'Belanja',
  'supermarket': 'Belanja',
  'minimarket': 'Belanja',
  'belanja': 'Belanja',
  'kado': 'Belanja',
  'baju': 'Belanja',
  'pakaian': 'Belanja',
  'sepatu': 'Belanja',
  'makan': 'Makanan',
  'nasi': 'Makanan',
  'mie': 'Makanan',
  'ayam': 'Makanan',
  'bakso': 'Makanan',
  'sate': 'Makanan',
  'warteg': 'Makanan',
  'resto': 'Makanan',
  'restoran': 'Makanan',
  'teh': 'Makanan',
  'minum': 'Makanan',
  'minuman': 'Makanan',
  'susu': 'Makanan',
  'tempe': 'Makanan',
  'tahu': 'Makanan',
  'telur': 'Makanan',
  'roti': 'Makanan',
  'gorengan': 'Makanan',
  'bakwan': 'Makanan',
  'seblak': 'Makanan',
  'cilok': 'Makanan',
  'es kelapa': 'Makanan',
  'martabak': 'Makanan',
  'soto': 'Makanan',
  'pecel': 'Makanan',
  'kopi': 'Nongkrong',
  'cafe': 'Nongkrong',
  'kafe': 'Nongkrong',
  'ojol': 'Transportasi',
  'gojek': 'Transportasi',
  'grab': 'Transportasi',
  'bensin': 'Transportasi',
  'parkir': 'Transportasi',
  'tol': 'Transportasi',
  'bus': 'Transportasi',
  'kereta': 'Transportasi',
  'taksi': 'Transportasi',
  'angkot': 'Transportasi',
  'ojek': 'Transportasi',
  'krl': 'Transportasi',
  'mrt': 'Transportasi',
  'lrt': 'Transportasi',
  'listrik': 'Tagihan',
  'internet': 'Tagihan',
  'pulsa': 'Tagihan',
  'token': 'Tagihan',
  'pdam': 'Tagihan',
  'wifi': 'Tagihan',
  'bpjs': 'Tagihan',
  'cicilan': 'Tagihan',
  'obat': 'Kesehatan',
  'dokter': 'Kesehatan',
  'apotek': 'Kesehatan',
  'klinik': 'Kesehatan',
  'vitamin': 'Kesehatan',
  'rumah sakit': 'Kesehatan',
  'buku': 'Pendidikan',
  'kursus': 'Pendidikan',
  'sekolah': 'Pendidikan',
  'kuliah': 'Pendidikan',
  'spp': 'Pendidikan',
  'bimbel': 'Pendidikan',
  'ujian': 'Pendidikan',
  'nonton': 'Hiburan',
  'bioskop': 'Hiburan',
  'game': 'Hiburan',
  'netflix': 'Hiburan',
  'spotify': 'Hiburan',
  'youtube': 'Hiburan',
  'konser': 'Hiburan',
  'karaoke': 'Hiburan',
  'laundry': 'Lain-lain',
  'potong rambut': 'Lain-lain',
  'sumbangan': 'Lain-lain',
  'donasi': 'Lain-lain',
};
