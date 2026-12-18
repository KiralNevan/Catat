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

  WalletRule walletRule(String pattern, String walletId) {
    return WalletRule(
      pattern: pattern,
      walletId: walletId,
      createdAt: stamp,
      updatedAt: stamp,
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

  test('mengenali alias dompet tambahan', () {
    expect(matchWallet('bayar pakai linkaja 10rb', wallets), 'ewallet');
    expect(matchWallet('transfer bsi 50rb', wallets), 'bank');
    expect(matchWallet('pakai jago 20rb', wallets), 'bank');
    expect(matchWallet('seabank 100rb', wallets), 'bank');
    expect(matchWallet('jenius 25rb', wallets), 'bank');
    expect(matchWallet('bca digital 30rb', wallets), 'bank');
  });

  test('nama dompet terpanjang menang', () {
    final custom = [wallet('bank', 'Bank'), wallet('bank-bca', 'Bank BCA')];
    expect(matchWallet('bayar pakai bank bca 50rb', custom), 'bank-bca');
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

  test('rule user dipakai sebelum alias bawaan', () {
    final rules = [walletRule('blue', 'bank')];
    expect(matchWallet('kopi blue 20000', wallets, rules: rules), 'bank');
    expect(
      stripWalletMentions('kopi blue 20000', wallets, rules: rules),
      'kopi 20000',
    );
    final override = [walletRule('gopay', 'tunai')];
    expect(
      matchWallet('pakai gopay makan 25rb', wallets, rules: override),
      'tunai',
    );
  });

  test('rule yang dompetnya terhapus diabaikan', () {
    final rules = [walletRule('blue', 'bank')];
    final deleted = [wallet('bank', 'Rekening bank', deletedAt: stamp)];
    expect(matchWallet('kopi blue 20000', deleted, rules: rules), isNull);
    expect(
      stripWalletMentions('kopi blue 20000', deleted, rules: rules),
      'kopi blue 20000',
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
