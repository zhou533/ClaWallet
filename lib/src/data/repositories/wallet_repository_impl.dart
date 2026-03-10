import 'package:uuid/uuid.dart';

import '../../domain/entities/account.dart';
import '../../domain/entities/wallet.dart';
import '../../domain/repositories/wallet_repository.dart';
import '../../services/mnemonic_service.dart';
import '../../services/wallet_service.dart';
import '../datasources/local_storage_source.dart';
import '../datasources/secure_storage_source.dart';

/// Concrete wallet repository implementation.
///
/// Coordinates between FFI services, secure storage (encrypted seed),
/// and local storage (metadata).
class WalletRepositoryImpl implements WalletRepository {
  WalletRepositoryImpl({
    required WalletService walletService,
    required MnemonicService mnemonicService,
    required SecureStorageSource secureStorage,
    required LocalStorageSource localStorage,
  }) : _walletService = walletService,
       _mnemonicService = mnemonicService,
       _secureStorage = secureStorage,
       _localStorage = localStorage;

  final WalletService _walletService;
  final MnemonicService _mnemonicService;
  final SecureStorageSource _secureStorage;
  final LocalStorageSource _localStorage;

  static const _uuid = Uuid();
  static const _defaultDerivationPath = "m/44'/60'/0'/0/0";

  @override
  Future<List<String>> generateMnemonic() {
    return _mnemonicService.generateMnemonic();
  }

  @override
  Future<(Wallet, Account)> createWallet({
    required List<String> mnemonicWords,
    required String pin,
    required String walletName,
  }) async {
    return _createOrImport(
      mnemonicWords: mnemonicWords,
      pin: pin,
      walletName: walletName,
      source: WalletSource.created,
    );
  }

  @override
  Future<(Wallet, Account)> importWallet({
    required List<String> mnemonicWords,
    required String pin,
    required String walletName,
  }) async {
    return _createOrImport(
      mnemonicWords: mnemonicWords,
      pin: pin,
      walletName: walletName,
      source: WalletSource.imported,
    );
  }

  Future<(Wallet, Account)> _createOrImport({
    required List<String> mnemonicWords,
    required String pin,
    required String walletName,
    required WalletSource source,
  }) async {
    final result = await _walletService.finalizeCreation(
      mnemonicWords: mnemonicWords,
      pin: pin,
    );

    final walletId = _uuid.v4();

    // Save encrypted seed to secure storage.
    await _secureStorage.saveEncryptedSeed(walletId, result.encryptedSeed);

    final wallet = Wallet(
      id: walletId,
      name: walletName,
      encryptedSeed: result.encryptedSeed,
      createdAt: DateTime.now(),
      source: source,
    );

    final account = Account(
      address: result.address,
      publicKey: result.publicKey,
      derivationPath: _defaultDerivationPath,
      accountIndex: 0,
    );

    // Save metadata to local storage.
    await _localStorage.saveWallet(wallet);
    await _localStorage.saveAccount(account);
    await _localStorage.setActiveWalletId(walletId);

    return (wallet, account);
  }

  @override
  Future<bool> verifyPin({
    required String walletId,
    required String pin,
  }) async {
    final seedBytes = await _secureStorage.readEncryptedSeed(walletId);
    if (seedBytes == null) return false;
    return _walletService.verifyPin(encryptedSeed: seedBytes, pin: pin);
  }

  @override
  Future<Wallet?> getCurrentWallet() async {
    final activeId = _localStorage.getActiveWalletId();
    if (activeId == null) return null;
    final wallet = _localStorage.readWallet();
    if (wallet == null || wallet.id != activeId) return null;

    // Hydrate with encrypted seed from secure storage.
    final seedBytes = await _secureStorage.readEncryptedSeed(activeId);
    if (seedBytes == null) return null;
    return wallet.copyWith(encryptedSeed: seedBytes);
  }

  @override
  Future<Account?> getAccount(String walletId) async {
    return _localStorage.readAccount();
  }

  @override
  Future<bool> hasExistingWallet() async {
    return _localStorage.hasWallet() && await _secureStorage.hasEncryptedSeed();
  }
}
