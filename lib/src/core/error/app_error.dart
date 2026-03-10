/// Application-level error types.
///
/// User-facing messages contain NO sensitive data (keys, mnemonics, PINs).
sealed class AppError implements Exception {
  const AppError(this.message);

  /// Safe, user-facing error message.
  final String message;

  @override
  String toString() => message;
}

/// BIP-39 mnemonic validation failed.
class InvalidMnemonicError extends AppError {
  const InvalidMnemonicError()
    : super('Invalid mnemonic phrase. Please check your words.');
}

/// Wrong word count (not 12 or 24).
class InvalidWordCountError extends AppError {
  const InvalidWordCountError() : super('Mnemonic must be 12 or 24 words.');
}

/// HD key derivation failed.
class KeyDerivationError extends AppError {
  const KeyDerivationError()
    : super('Key derivation failed. Please try again.');
}

/// AES-256-GCM encryption failed.
class EncryptionError extends AppError {
  const EncryptionError() : super('Encryption failed. Please try again.');
}

/// AES-256-GCM decryption failed (wrong PIN).
class DecryptionError extends AppError {
  const DecryptionError() : super('Incorrect PIN. Please try again.');
}

/// Invalid Ethereum address.
class InvalidAddressError extends AppError {
  const InvalidAddressError() : super('Invalid Ethereum address.');
}

/// Unknown or internal error.
class InternalError extends AppError {
  const InternalError([super.message = 'An unexpected error occurred.']);
}
