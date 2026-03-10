import '../core/error/ffi_error_mapper.dart';

/// Result of wallet creation or import from FFI.
class WalletResult {
  const WalletResult({
    required this.encryptedSeed,
    required this.address,
    required this.publicKey,
  });

  final List<int> encryptedSeed;
  final String address;
  final List<int> publicKey;
}

/// Wraps Rust FFI wallet operations with error mapping.
///
/// All methods call the generated flutter_rust_bridge functions
/// and map FFI exceptions to typed [AppError] instances.
class WalletService {
  /// Generate a new 12-word BIP-39 mnemonic.
  ///
  /// Calls Rust `wallet_generate_mnemonic`.
  Future<List<String>> generateMnemonic() async {
    try {
      // TODO: Call walletGenerateMnemonic() from generated bridge.
      throw UnimplementedError('Bridge not yet generated');
    } on Object catch (e) {
      throw FfiErrorMapper.fromException(e);
    }
  }

  /// Finalize wallet creation with mnemonic and PIN.
  ///
  /// Calls Rust `wallet_finalize_creation`. Returns encrypted seed,
  /// address, and public key. Mnemonic and PIN are zeroized in Rust.
  Future<WalletResult> finalizeCreation({
    required List<String> mnemonicWords,
    required String pin,
  }) async {
    try {
      // TODO: Call walletFinalizeCreation() from generated bridge.
      throw UnimplementedError('Bridge not yet generated');
    } on Object catch (e) {
      throw FfiErrorMapper.fromException(e);
    }
  }

  /// Import a wallet from existing mnemonic and PIN.
  ///
  /// Calls Rust `wallet_import`.
  Future<WalletResult> importWallet({
    required List<String> mnemonicWords,
    required String pin,
  }) async {
    try {
      // TODO: Call walletImport() from generated bridge.
      throw UnimplementedError('Bridge not yet generated');
    } on Object catch (e) {
      throw FfiErrorMapper.fromException(e);
    }
  }

  /// Verify PIN against encrypted seed.
  ///
  /// Calls Rust `wallet_verify_pin`.
  Future<bool> verifyPin({
    required List<int> encryptedSeed,
    required String pin,
  }) async {
    try {
      // TODO: Call walletVerifyPin() from generated bridge.
      throw UnimplementedError('Bridge not yet generated');
    } on Object catch (e) {
      throw FfiErrorMapper.fromException(e);
    }
  }
}
