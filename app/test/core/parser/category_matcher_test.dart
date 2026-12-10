import 'package:catat/core/db/app_database.dart';
import 'package:catat/core/parser/category_matcher.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final stamp = DateTime.utc(2026, 12, 9);

  Category category(String id, String name, {String kind = 'expense'}) {
    return Category(
      id: id,
      name: name,
      kind: kind,
      sortOrder: 0,
      createdAt: stamp,
      updatedAt: stamp,
      syncStatus: 'synced',
    );
  }

  MerchantRule rule(String pattern, String categoryId) {
    return MerchantRule(
      pattern: pattern,
      categoryId: categoryId,
      createdAt: stamp,
      updatedAt: stamp,
      syncStatus: 'synced',
    );
  }

  final categories = [
    category('makan', 'Makanan'),
    category('belanja', 'Belanja'),
    category('transport', 'Transportasi'),
    category('nongkrong', 'Nongkrong'),
    category('gaji', 'Gaji', kind: 'income'),
    category('lain-income', 'Lain-lain', kind: 'income'),
    category('lain-expense', 'Lain-lain'),
  ];

  test('normalisasi huruf, tanda baca, dan spasi', () {
    expect(
      normalizeCategoryText('  Indomaret!!  Pontianak '),
      'indomaret pontianak',
    );
    expect(normalizeCategoryText('go-pay'), 'go pay');
  });

  test('pattern valid 2-40 karakter dan karakter aman', () {
    expect(isValidMerchantPattern('indomaret'), isTrue);
    expect(isValidMerchantPattern('Indomaret Pontianak'), isTrue);
    expect(isValidMerchantPattern('a'), isFalse);
    expect(isValidMerchantPattern(''), isFalse);
    expect(isValidMerchantPattern('a' * 41), isFalse);
    expect(isValidMerchantPattern('indom@ret'), isFalse);
    expect(isValidMerchantPattern('indomaret!'), isFalse);
    expect(isValidMerchantPattern('   '), isFalse);
  });

  test('rule merchant menang dan case-insensitive', () {
    final rules = [rule('indomaret', 'belanja')];
    expect(matchCategory('Indomaret', rules, categories), 'belanja');
    expect(matchCategory('makan di INDOMARET', rules, categories), 'belanja');
  });

  test('pattern satu token tidak cocok sebagai substring liar', () {
    final rules = [rule('apel', 'makan')];
    expect(matchCategory('apelmalang', rules, categories), isNull);
    expect(matchCategory('beli apel malang', rules, categories), 'makan');
  });

  test('pattern terpanjang menang', () {
    final rules = [
      rule('indomaret', 'belanja'),
      rule('indomaret pontianak', 'makan'),
    ];
    expect(
      matchCategory('belanja di indomaret pontianak', rules, categories),
      'makan',
    );
  });

  test('kamus bawaan dipakai jika tidak ada rule', () {
    expect(matchCategory('indomaret', const [], categories), 'belanja');
    expect(matchCategory('ojol ke kampus', const [], categories), 'transport');
    expect(matchCategory('kopi sore', const [], categories), 'nongkrong');
  });

  test('minuman dan makanan tidak jatuh ke transportasi', () {
    expect(matchCategory('es teh manis hangat', const [], categories), 'makan');
    expect(matchCategory('tempe 1000 gopay', const [], categories), 'makan');
    expect(matchCategory('top up gopay 50000', const [], categories), isNull);
  });

  test('kata pemasukan menghasilkan kategori income', () {
    final match = matchCategoryDetailed('gaji bulan ini', const [], categories);
    expect(match?.categoryId, 'gaji');
    expect(match?.kind, 'income');

    final transfer = matchCategoryDetailed(
      'dapat transferan 200rb',
      const [],
      categories,
    );
    expect(transfer?.categoryId, 'gaji');
    expect(transfer?.kind, 'income');
  });

  test('jual barang atau saham masuk pemasukan Lain-lain', () {
    final sale = matchCategoryDetailed(
      'jual saham untuk 10 juta',
      const [],
      categories,
    );
    expect(sale?.categoryId, 'lain-income');
    expect(sale?.kind, 'income');

    final motor = matchCategoryDetailed('jual motor 5jt', const [], categories);
    expect(motor?.categoryId, 'lain-income');
    expect(motor?.kind, 'income');
  });

  test('rule ke kategori yang tidak ada diabaikan', () {
    final rules = [rule('indomaret', 'kategori-hilang')];
    expect(matchCategory('indomaret', rules, categories), 'belanja');
  });

  test('pattern invalid tidak dipakai', () {
    final rules = [rule('indomaret', 'makan'), rule('x', 'belanja')];
    expect(matchCategory('indomaret', rules, categories), 'makan');
  });
}
