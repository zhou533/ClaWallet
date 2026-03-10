//! BIP-32/44 HD key derivation and wallet creation.

use crate::address::public_key_to_address;
use crate::error::CoreError;
use crate::keystore::{decrypt_seed, derive_key_from_pin, encrypt_seed, Argon2Params};
use crate::types::{AccountInfo, EncryptedSeed, MnemonicPhrase};
use bip39::{Language, Mnemonic, Seed};
use coins_bip32::{path::DerivationPath, xkeys::XPriv};
use rand::RngCore;
use secrecy::{ExposeSecret, Secret};
use std::str::FromStr;

/// The standard BIP-44 Ethereum derivation path prefix.
const ETH_BIP44_PREFIX: &str = "m/44'/60'/0'/0";

/// Create a wallet from a mnemonic: derive seed, encrypt with PIN, derive Account 0.
///
/// 1. mnemonic → BIP-39 seed (PBKDF2-HMAC-SHA512, no passphrase)
/// 2. PIN + random salt → Argon2id → 32-byte encryption key
/// 3. AES-256-GCM(key, seed) → EncryptedSeed
/// 4. seed → BIP-32 master → BIP-44 path → AccountInfo
/// 5. Zeroize: seed, master key, encryption key
pub fn create_wallet_from_mnemonic(
    mnemonic: &MnemonicPhrase,
    pin: &Secret<String>,
) -> Result<(EncryptedSeed, AccountInfo), CoreError> {
    let phrase = mnemonic.words().join(" ");
    let bip39_mnemonic =
        Mnemonic::from_phrase(&phrase, Language::English).map_err(|_| CoreError::InvalidMnemonic)?;

    // Derive BIP-39 seed (no passphrase)
    let bip39_seed = Seed::new(&bip39_mnemonic, "");
    let seed_bytes = bip39_seed.as_bytes();

    // Generate random salt for Argon2id
    let mut salt = vec![0u8; 16];
    rand::thread_rng().fill_bytes(&mut salt);

    // Derive encryption key from PIN
    let params = Argon2Params::default();
    let enc_key = derive_key_from_pin(pin, &salt, &params)?;

    // Encrypt the seed
    let encrypted_seed = encrypt_seed(seed_bytes, &enc_key, salt)?;

    // Derive Account 0
    let account_info = derive_account_from_seed(seed_bytes, 0)?;

    Ok((encrypted_seed, account_info))
}

/// Derive an account from an encrypted seed + PIN.
///
/// Decrypts the seed, derives the BIP-44 path, returns public AccountInfo.
pub fn derive_account(
    encrypted_seed: &EncryptedSeed,
    pin: &Secret<String>,
    account_index: u32,
) -> Result<AccountInfo, CoreError> {
    let params = Argon2Params::default();
    let key = derive_key_from_pin(pin, &encrypted_seed.salt, &params)?;
    let seed_secret = decrypt_seed(encrypted_seed, &key)?;
    derive_account_from_seed(seed_secret.expose_secret(), account_index)
}

/// Internal: derive account from plaintext seed bytes.
fn derive_account_from_seed(seed: &[u8], account_index: u32) -> Result<AccountInfo, CoreError> {
    let path_str = format!("{}/{}", ETH_BIP44_PREFIX, account_index);
    let path = DerivationPath::from_str(&path_str)
        .map_err(|_| CoreError::InvalidDerivationPath(path_str.clone()))?;

    let master =
        XPriv::root_from_seed(seed, None).map_err(|_| CoreError::KeyDerivationFailed)?;

    let derived = master
        .derive_path(&path)
        .map_err(|_| CoreError::KeyDerivationFailed)?;

    let signing_key: &coins_bip32::prelude::SigningKey = derived.as_ref();
    let verifying_key = signing_key.verifying_key();
    let compressed = verifying_key.to_encoded_point(true);
    let pubkey_bytes = compressed.as_bytes().to_vec();

    let address = public_key_to_address(&pubkey_bytes)?;

    Ok(AccountInfo {
        address,
        public_key: pubkey_bytes,
        derivation_path: path_str,
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    fn test_pin() -> Secret<String> {
        Secret::new("123456".to_string())
    }

    fn known_12_word_mnemonic() -> MnemonicPhrase {
        let words: Vec<String> = "abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon about"
            .split(' ').map(String::from).collect();
        MnemonicPhrase::new(words)
    }

    // RU-028: BIP-44 Account 0 derivation
    #[test]
    fn bip44_account0_derivation() {
        let mnemonic = known_12_word_mnemonic();
        let pin = test_pin();
        let (_, account) = create_wallet_from_mnemonic(&mnemonic, &pin).unwrap();
        assert!(account.address.starts_with("0x"));
        assert_eq!(account.address.len(), 42);
        assert_eq!(account.derivation_path, "m/44'/60'/0'/0/0");
    }

    // RU-029: EncryptedSeed has valid structure
    #[test]
    fn encrypted_seed_has_valid_structure() {
        let mnemonic = known_12_word_mnemonic();
        let pin = test_pin();
        let (enc, _) = create_wallet_from_mnemonic(&mnemonic, &pin).unwrap();
        assert!(!enc.ciphertext.is_empty());
        assert_eq!(enc.nonce.len(), 12);
        assert_eq!(enc.salt.len(), 16);
    }

    // RU-030: AccountInfo has valid fields
    #[test]
    fn account_info_valid() {
        let mnemonic = known_12_word_mnemonic();
        let pin = test_pin();
        let (_, account) = create_wallet_from_mnemonic(&mnemonic, &pin).unwrap();
        assert!(account.address.starts_with("0x"));
        assert_eq!(account.public_key.len(), 33);
        assert_eq!(account.derivation_path, "m/44'/60'/0'/0/0");
    }

    // RU-036: Derive Account 0 from encrypted seed
    #[test]
    fn derive_account_0_matches_creation() {
        let mnemonic = known_12_word_mnemonic();
        let pin = test_pin();
        let (enc, original) = create_wallet_from_mnemonic(&mnemonic, &pin).unwrap();
        let derived = derive_account(&enc, &pin, 0).unwrap();
        assert_eq!(derived.address, original.address);
    }

    // RU-037: Account 1 differs from Account 0
    #[test]
    fn account_1_differs_from_account_0() {
        let mnemonic = known_12_word_mnemonic();
        let pin = test_pin();
        let (enc, account0) = create_wallet_from_mnemonic(&mnemonic, &pin).unwrap();
        let account1 = derive_account(&enc, &pin, 1).unwrap();
        assert_ne!(account0.address, account1.address);
    }

    // RU-038: Wrong PIN fails
    #[test]
    fn wrong_pin_derive_fails() {
        let mnemonic = known_12_word_mnemonic();
        let pin = test_pin();
        let (enc, _) = create_wallet_from_mnemonic(&mnemonic, &pin).unwrap();
        let wrong = Secret::new("654321".to_string());
        assert!(derive_account(&enc, &wrong, 0).is_err());
    }

    // Determinism: same mnemonic + different PINs produce same address
    #[test]
    fn same_mnemonic_same_address_different_pins() {
        let mnemonic = known_12_word_mnemonic();
        let pin1 = Secret::new("111111".to_string());
        let pin2 = Secret::new("222222".to_string());
        let (_, acc1) = create_wallet_from_mnemonic(&mnemonic, &pin1).unwrap();
        let (_, acc2) = create_wallet_from_mnemonic(&mnemonic, &pin2).unwrap();
        assert_eq!(acc1.address, acc2.address); // PIN only affects encryption, not derivation
    }
}
