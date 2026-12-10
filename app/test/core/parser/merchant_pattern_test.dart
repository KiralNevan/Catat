import 'package:catat/core/parser/merchant_pattern.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('mengambil merchant dari kalimat', () {
    expect(
      suggestMerchantPattern('belanja di indomaret 50rb', null),
      'indomaret',
    );
    expect(suggestMerchantPattern('Indomaret!!', null), 'indomaret');
    expect(suggestMerchantPattern('go-pay 20rb', null), 'go pay');
    expect(suggestMerchantPattern(null, 'shampo'), 'shampo');
    expect(
      suggestMerchantPattern('coca cola 6rb', 'Indomie'),
      'indomie',
    );
  });

  test('tidak menawarkan pattern untuk kalimat umum atau nominal saja', () {
    expect(suggestMerchantPattern('makan siang 25rb', null), isNull);
    expect(suggestMerchantPattern('25000', null), isNull);
    expect(suggestMerchantPattern('bayar 50rb', null), isNull);
    expect(suggestMerchantPattern('', null), isNull);
  });

  test('pattern yang disarankan selalu valid', () {
    final pattern = suggestMerchantPattern('beli di alfamart 30rb', null);
    expect(pattern, 'alfamart');
    expect(pattern!.length <= 40, isTrue);
  });
}
