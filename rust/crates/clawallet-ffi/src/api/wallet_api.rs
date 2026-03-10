//! Wallet creation and import FFI functions.

use crate::api::{
    deserialize_encrypted_seed, serialize_encrypted_seed, FfiMnemonicResult, FfiWalletResult,
};
use clawallet_core::hd;
use clawallet_core::mnemonic;
use clawallet_core::types::MnemonicPhrase;
use secrecy::Secret;
use zeroize::Zeroize;

/// Generate a new 12-word BIP-39 mnemonic for wallet creation.
///
/// This is the ONLY time mnemonic words cross FFI — for user display.
pub fn wallet_generate_mnemonic() -> anyhow::Result<FfiMnemonicResult> {
    let m = mnemonic::generate_mnemonic().map_err(|e| anyhow::anyhow!(e.to_string()))?;
    let words: Vec<String> = m.words().to_vec();
    let count = words.len() as u32;
    Ok(FfiMnemonicResult {
        words,
        word_count: count,
    })
}

/// Finalize wallet creation: mnemonic + PIN → encrypted seed + Account 0.
///
/// Mnemonic and PIN are zeroized after use.
pub fn wallet_finalize_creation(
    mut mnemonic_words: Vec<String>,
    mut pin: String,
) -> anyhow::Result<FfiWalletResult> {
    let mnemonic = MnemonicPhrase::new(mnemonic_words.clone());
    let pin_secret = Secret::new(pin.clone());

    let result = hd::create_wallet_from_mnemonic(&mnemonic, &pin_secret)
        .map_err(|e| anyhow::anyhow!(e.to_string()));

    // Zeroize input copies
    for w in &mut mnemonic_words {
        w.zeroize();
    }
    pin.zeroize();

    let (enc_seed, account) = result?;

    Ok(FfiWalletResult {
        encrypted_seed: serialize_encrypted_seed(&enc_seed),
        address: account.address,
        public_key: account.public_key,
    })
}

/// Import wallet: mnemonic + PIN → encrypted seed + Account 0.
///
/// Identical to finalize_creation but semantically distinct for clarity.
pub fn wallet_import(
    mnemonic_words: Vec<String>,
    pin: String,
) -> anyhow::Result<FfiWalletResult> {
    wallet_finalize_creation(mnemonic_words, pin)
}

/// Verify PIN against an encrypted seed.
///
/// Returns true if decryption succeeds (PIN is correct).
pub fn wallet_verify_pin(
    encrypted_seed_bytes: Vec<u8>,
    mut pin: String,
) -> anyhow::Result<bool> {
    let enc_seed =
        deserialize_encrypted_seed(&encrypted_seed_bytes).map_err(|e| anyhow::anyhow!(e))?;
    let pin_secret = Secret::new(pin.clone());
    pin.zeroize();

    clawallet_core::keystore::verify_pin(&enc_seed, &pin_secret)
        .map_err(|e| anyhow::anyhow!(e.to_string()))
}

/// Health check — verify Rust core is reachable from Dart.
pub fn wallet_health_check() -> bool {
    true
}
