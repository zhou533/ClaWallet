//! Public types shared across core modules.

use zeroize::{Zeroize, ZeroizeOnDrop};

/// BIP-39 mnemonic phrase wrapper — zeroized on drop.
///
/// Holds 12 or 24 English words. Must not implement Debug, Display, or Serialize
/// to prevent accidental logging of sensitive data.
#[derive(Zeroize, ZeroizeOnDrop)]
pub struct MnemonicPhrase {
    words: Vec<String>,
}

impl MnemonicPhrase {
    /// Create a new MnemonicPhrase from a list of words.
    pub fn new(words: Vec<String>) -> Self {
        Self { words }
    }

    /// Get the words as a slice (borrows, caller must not persist).
    pub fn words(&self) -> &[String] {
        &self.words
    }

    /// Number of words in this mnemonic.
    pub fn word_count(&self) -> usize {
        self.words.len()
    }
}

/// Encrypted seed data — safe to persist and pass across FFI.
#[derive(Clone)]
pub struct EncryptedSeed {
    /// AES-256-GCM ciphertext.
    pub ciphertext: Vec<u8>,
    /// 12-byte GCM nonce.
    pub nonce: Vec<u8>,
    /// 16-byte Argon2id salt.
    pub salt: Vec<u8>,
}

/// Wallet account public information — safe to pass across FFI.
pub struct AccountInfo {
    /// 0x-prefixed EIP-55 checksummed Ethereum address.
    pub address: String,
    /// 33-byte compressed secp256k1 public key.
    pub public_key: Vec<u8>,
    /// BIP-44 derivation path, e.g. "m/44'/60'/0'/0/0".
    pub derivation_path: String,
}

/// BIP-39 word suggestion for auto-complete.
pub struct WordSuggestion {
    /// The complete BIP-39 word.
    pub word: String,
    /// Index in the BIP-39 English wordlist (0-2047).
    pub index: u16,
}
