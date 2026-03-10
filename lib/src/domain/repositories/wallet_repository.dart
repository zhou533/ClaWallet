import '../entities/account.dart';
import '../entities/wallet.dart';

/// Abstract wallet repository interface.
///
/// Defines the contract for wallet persistence operations.
/// Implementation handles secure storage (Keychain/Keystore) for
/// encrypted seeds and local storage for metadata.
abstract class WalletRepository {
  /// Generate a new 12-word BIP-39 mnemonic.
  Future<List<String>> generateMnemonic();

  /// Create a new wallet from mnemonic and PIN.
  Future<(Wallet, Account)> createWallet({
    required List<String> mnemonicWords,
    required String pin,
    required String walletName,
  });

  /// Import a wallet from existing mnemonic and PIN.
  Future<(Wallet, Account)> importWallet({
    required List<String> mnemonicWords,
    required String pin,
    required String walletName,
  });

  /// Verify PIN against stored encrypted seed.
  Future<bool> verifyPin({required String walletId, required String pin});

  /// Get the currently active wallet, if any.
  Future<Wallet?> getCurrentWallet();

  /// Get the primary account for a wallet.
  Future<Account?> getAccount(String walletId);

  /// Check whether a wallet already exists on this device.
  Future<bool> hasExistingWallet();
}
