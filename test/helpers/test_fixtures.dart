import 'package:clawallet/src/domain/entities/account.dart';
import 'package:clawallet/src/domain/entities/wallet.dart';

/// Public BIP-39 test vector mnemonic (from Trezor test vectors).
const testMnemonicWords = [
  'abandon',
  'abandon',
  'abandon',
  'abandon',
  'abandon',
  'abandon',
  'abandon',
  'abandon',
  'abandon',
  'abandon',
  'abandon',
  'about',
];

const testPin = '123456';

const testAddress = '0x9858EfFD232B4033E47d90003D41EC34EcaEda94';

const testPublicKey = [1, 2, 3, 4, 5, 6, 7, 8];

const testDerivationPath = "m/44'/60'/0'/0/0";

final testAccount = Account(
  address: testAddress,
  publicKey: testPublicKey,
  derivationPath: testDerivationPath,
  accountIndex: 0,
);

final testWallet = Wallet(
  id: 'test-wallet-id',
  name: 'My Wallet',
  encryptedSeed: [10, 20, 30, 40],
  createdAt: DateTime(2026, 3, 10),
  source: WalletSource.created,
);
