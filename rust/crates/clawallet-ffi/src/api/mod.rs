//! FFI API module — exposes minimal functions to Dart via flutter_rust_bridge.

pub mod mnemonic_api;
pub mod wallet_api;

/// FFI error code enumeration.
#[derive(Debug, Clone, Copy)]
pub enum FfiErrorCode {
    /// BIP-39 checksum validation failed.
    InvalidMnemonic = 1001,
    /// Wrong word count (not 12 or 24).
    InvalidWordCount = 1002,
    /// HD key derivation failed.
    KeyDerivationFailed = 2001,
    /// AES-256-GCM encryption failed.
    EncryptionFailed = 3001,
    /// AES-256-GCM decryption failed (wrong PIN).
    DecryptionFailed = 3002,
    /// Invalid Ethereum address.
    InvalidAddress = 4001,
    /// Internal error.
    InternalError = 9999,
}

/// Mnemonic generation result (returned once during wallet creation).
pub struct FfiMnemonicResult {
    /// The 12 BIP-39 words (crosses FFI only once, for display).
    pub words: Vec<String>,
    /// Number of words (always 12 for creation).
    pub word_count: u32,
}

/// Wallet creation/import result.
pub struct FfiWalletResult {
    /// Serialized EncryptedSeed (ciphertext || nonce || salt).
    pub encrypted_seed: Vec<u8>,
    /// Account 0 Ethereum address (0x-prefixed, EIP-55).
    pub address: String,
    /// Account 0 compressed public key (33 bytes).
    pub public_key: Vec<u8>,
}

/// Word suggestion for auto-complete.
pub struct FfiWordSuggestion {
    /// The complete BIP-39 word.
    pub word: String,
    /// Index in BIP-39 wordlist.
    pub index: u32,
}

/// Serialize an EncryptedSeed into a flat byte vector for FFI transport.
///
/// Format: `[4-byte ciphertext len (LE)][ciphertext][nonce (12)][salt (16)]`
pub(crate) fn serialize_encrypted_seed(
    seed: &clawallet_core::types::EncryptedSeed,
) -> Vec<u8> {
    let mut data = Vec::new();
    let ct_len = (seed.ciphertext.len() as u32).to_le_bytes();
    data.extend_from_slice(&ct_len);
    data.extend_from_slice(&seed.ciphertext);
    data.extend_from_slice(&seed.nonce);
    data.extend_from_slice(&seed.salt);
    data
}

/// Deserialize a flat byte vector back into an EncryptedSeed.
pub(crate) fn deserialize_encrypted_seed(
    data: &[u8],
) -> Result<clawallet_core::types::EncryptedSeed, String> {
    if data.len() < 4 + 12 + 16 {
        return Err("Data too short".to_string());
    }
    let ct_len = u32::from_le_bytes([data[0], data[1], data[2], data[3]]) as usize;
    let expected = 4 + ct_len + 12 + 16;
    if data.len() != expected {
        return Err(format!("Expected {} bytes, got {}", expected, data.len()));
    }
    let ciphertext = data[4..4 + ct_len].to_vec();
    let nonce = data[4 + ct_len..4 + ct_len + 12].to_vec();
    let salt = data[4 + ct_len + 12..].to_vec();
    Ok(clawallet_core::types::EncryptedSeed {
        ciphertext,
        nonce,
        salt,
    })
}
