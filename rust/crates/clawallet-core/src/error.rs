//! Core error types — no sensitive data in Display output.

use thiserror::Error;

/// Unified error type for all core cryptographic operations.
#[derive(Error, Debug)]
pub enum CoreError {
    /// BIP-39 checksum verification failed.
    #[error("Invalid mnemonic: checksum verification failed")]
    InvalidMnemonic,

    /// Mnemonic word count is not 12 or 24.
    #[error("Invalid mnemonic word count: expected 12 or 24, got {0}")]
    InvalidWordCount(usize),

    /// HD key derivation failed.
    #[error("Key derivation failed")]
    KeyDerivationFailed,

    /// AES-256-GCM encryption failed.
    #[error("Encryption failed")]
    EncryptionFailed,

    /// AES-256-GCM decryption failed (wrong PIN or corrupted data).
    #[error("Decryption failed: invalid PIN or corrupted data")]
    DecryptionFailed,

    /// BIP-44 derivation path is malformed.
    #[error("Invalid derivation path: {0}")]
    InvalidDerivationPath(String),

    /// Public key is not a valid secp256k1 point.
    #[error("Invalid public key format")]
    InvalidPublicKey,

    /// Ethereum address format is invalid.
    #[error("Invalid address format")]
    InvalidAddress,

    /// Secure random number generation failed.
    #[error("Random number generation failed")]
    RngFailed,
}

#[cfg(test)]
mod tests {
    use super::*;

    // RU-060
    #[test]
    fn invalid_mnemonic_message_contains_no_sensitive_data() {
        let err = CoreError::InvalidMnemonic;
        let msg = err.to_string();
        // Should not contain any BIP-39 words or key material
        assert!(!msg.contains("abandon"));
        assert!(!msg.contains("seed"));
        assert!(!msg.contains("key"));
        assert!(msg.contains("checksum"));
    }

    // RU-061
    #[test]
    fn decryption_failed_message_contains_no_sensitive_data() {
        let err = CoreError::DecryptionFailed;
        let msg = err.to_string();
        assert!(!msg.contains("123456"));
        assert!(!msg.contains("pin"));
        assert!(msg.contains("Decryption failed"));
    }

    // RU-062
    #[test]
    fn key_derivation_failed_message_contains_no_sensitive_data() {
        let err = CoreError::KeyDerivationFailed;
        let msg = err.to_string();
        assert!(!msg.contains("seed"));
        assert!(!msg.contains("key"));
        assert!(msg.contains("derivation failed"));
    }

    // RU-063: Exhaustive audit of all variants
    #[test]
    fn all_error_variants_are_safe() {
        let sensitive_fragments = [
            "abandon", "ability", "private", "0x", "seed_hex",
        ];
        let errors = vec![
            CoreError::InvalidMnemonic,
            CoreError::InvalidWordCount(11),
            CoreError::KeyDerivationFailed,
            CoreError::EncryptionFailed,
            CoreError::DecryptionFailed,
            CoreError::InvalidDerivationPath("bad/path".to_string()),
            CoreError::InvalidPublicKey,
            CoreError::InvalidAddress,
            CoreError::RngFailed,
        ];
        for err in &errors {
            let msg = err.to_string();
            for frag in &sensitive_fragments {
                assert!(
                    !msg.to_lowercase().contains(&frag.to_lowercase()),
                    "Error '{}' contains sensitive fragment '{}'",
                    msg,
                    frag
                );
            }
        }
    }
}
