import '../core/error/ffi_error_mapper.dart';

/// Word suggestion from BIP-39 word list.
class WordSuggestion {
  const WordSuggestion({required this.word, required this.index});

  final String word;
  final int index;
}

/// Wraps Rust FFI mnemonic operations with error mapping.
///
/// All methods call the generated flutter_rust_bridge functions
/// and map FFI exceptions to typed [AppError] instances.
class MnemonicService {
  /// Generate a new 12-word mnemonic.
  ///
  /// Delegates to WalletService.generateMnemonic for actual generation.
  /// This method exists for cases where only mnemonic generation is needed.
  Future<List<String>> generateMnemonic() async {
    try {
      // TODO: Call walletGenerateMnemonic() from generated bridge.
      throw UnimplementedError('Bridge not yet generated');
    } on Object catch (e) {
      throw FfiErrorMapper.fromException(e);
    }
  }

  /// Validate a mnemonic phrase.
  ///
  /// Calls Rust `mnemonic_validate`.
  Future<bool> validateMnemonic(List<String> words) async {
    try {
      // TODO: Call mnemonicValidate() from generated bridge.
      throw UnimplementedError('Bridge not yet generated');
    } on Object catch (e) {
      throw FfiErrorMapper.fromException(e);
    }
  }

  /// Get word suggestions for a prefix.
  ///
  /// Calls Rust `mnemonic_suggest`.
  Future<List<WordSuggestion>> suggestWords(String prefix) async {
    try {
      // TODO: Call mnemonicSuggest() from generated bridge.
      throw UnimplementedError('Bridge not yet generated');
    } on Object catch (e) {
      throw FfiErrorMapper.fromException(e);
    }
  }

  /// Pick random positions for backup verification.
  ///
  /// Calls Rust `mnemonic_pick_verification_positions`.
  Future<List<int>> pickVerificationPositions(int wordCount) async {
    try {
      // TODO: Call mnemonicPickVerificationPositions() from generated bridge.
      throw UnimplementedError('Bridge not yet generated');
    } on Object catch (e) {
      throw FfiErrorMapper.fromException(e);
    }
  }

  /// Verify backup words at specific positions.
  ///
  /// Calls Rust `mnemonic_verify_backup`.
  Future<List<bool>> verifyBackup({
    required List<String> mnemonicWords,
    required List<int> positions,
    required List<String> answers,
  }) async {
    try {
      // TODO: Call mnemonicVerifyBackup() from generated bridge.
      throw UnimplementedError('Bridge not yet generated');
    } on Object catch (e) {
      throw FfiErrorMapper.fromException(e);
    }
  }
}
