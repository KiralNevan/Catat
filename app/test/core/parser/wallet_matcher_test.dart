import 'package:catat/core/db/app_database.dart';
import 'package:catat/core/parser/wallet_matcher.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final stamp = DateTime.utc(2026, 12, 10);

  Wallet wallet(String id, String name, {DateTime? deletedAt}) {
    return Wallet(
      id: id,
      name: name,
      openingBalance: 0,
      isDefault: false,
      createdAt: stamp,
      updatedAt: stamp,
      deletedAt: deletedAt,
      syncStatus: 'synced',
    );
  }

  final wallets = [
    wallet('tunai', 'Tunai'),
    wallet('ewallet', 'E-wallet'),
    wallet('bank', 'Rekening bank'),
  ];

  test('mengenali nama dompet', () {
    expect(matchWallet('tunai kopi 18rb', wallets), 'tunai');
    expect(matchWallet('pakai E-Wallet 20rb', wallets), 'ewallet');
    expect(matchWallet('bayar dari rekening bank', wallets), 'bank');
  });

  test('mengenali alias populer', () {
    expect(matchWallet('pakai gopay makan 25rb', wallets), 'ewallet');
    expect(matchWallet('ovo 10rb', wallets), 'ewallet');
    expect(matchWallet('bca 50rb', wallets), 'bank');
    expect(matchWallet('cash 5rb', wallets), 'tunai');
  });

  test('tidak menebak dompet dari merchant', () {
    expect(matchWallet('indomaret 25rb', wallets), isNull);
    expect(matchWallet('makan siang 25rb', wallets), isNull);
  });

  test('mengabaikan dompet terhapus', () {
    expect(
      matchWallet('gopay 10rb', [
        wallet('ewallet', 'E-wallet', deletedAt: stamp),
      ]),
      isNull,
    );
  });

  test('membersihkan nama dompet dan alias dari judul', () {
    expect(stripWalletMentions('bakso malang bca', wallets), 'bakso malang');
    expect(stripWalletMentions('tempe gopay', wallets), 'tempe');
    expect(stripWalletMentions('kopi tunai', wallets), 'kopi');
    expect(
      stripWalletMentions('tisu pakai blue by BCA', wallets),
      'tisu pakai blue',
    );
    expect(stripWalletMentions('bayar pakai gopay', wallets), 'bayar');
    expect(stripWalletMentions('makan siang', wallets), 'makan siang');
  });
}
