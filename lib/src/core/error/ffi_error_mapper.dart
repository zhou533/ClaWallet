import 'app_error.dart';

/// Maps FFI error codes from Rust to typed [AppError] instances.
///
/// Error codes are defined in `clawallet-ffi/src/api/mod.rs` (FfiErrorCode).
/// This mapper ensures no sensitive data leaks into user-facing messages.
abstract final class FfiErrorMapper {
  /// Known FFI error codes.
  static const _invalidMnemonic = 1001;
  static const _invalidWordCount = 1002;
  static const _keyDerivationFailed = 2001;
  static const _encryptionFailed = 3001;
  static const _decryptionFailed = 3002;
  static const _invalidAddress = 4001;
  // 9999 = internal error (catch-all)

  /// Convert an FFI exception to a typed [AppError].
  ///
  /// Parses the error message for an embedded error code. If the message
  /// contains a known code, returns the corresponding [AppError].
  /// Otherwise returns [InternalError].
  static AppError fromException(Object exception) {
    final message = exception.toString();

    // flutter_rust_bridge wraps Rust errors as AnyhowException with
    // the error message string. We check for known error code patterns.
    final code = _extractErrorCode(message);
    if (code != null) {
      return _fromCode(code);
    }

    // Fall back to message-based matching for anyhow error strings.
    if (message.contains('Invalid mnemonic') ||
        message.contains('InvalidMnemonic')) {
      return const InvalidMnemonicError();
    }
    if (message.contains('Invalid word count') ||
        message.contains('InvalidWordCount')) {
      return const InvalidWordCountError();
    }
    if (message.contains('DecryptionFailed') ||
        message.contains('decryption failed')) {
      return const DecryptionError();
    }

    return const InternalError();
  }

  static AppError _fromCode(int code) {
    return switch (code) {
      _invalidMnemonic => const InvalidMnemonicError(),
      _invalidWordCount => const InvalidWordCountError(),
      _keyDerivationFailed => const KeyDerivationError(),
      _encryptionFailed => const EncryptionError(),
      _decryptionFailed => const DecryptionError(),
      _invalidAddress => const InvalidAddressError(),
      _ => const InternalError(),
    };
  }

  /// Try to extract a numeric error code from the exception message.
  static int? _extractErrorCode(String message) {
    final match = RegExp(r'error code:?\s*(\d+)').firstMatch(message);
    if (match != null) {
      return int.tryParse(match.group(1)!);
    }
    return null;
  }
}
