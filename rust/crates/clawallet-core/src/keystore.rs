//! Argon2id PIN-to-key derivation and AES-256-GCM seed encryption.

use crate::error::CoreError;
use crate::types::EncryptedSeed;
use aes_gcm::{
    aead::{Aead, KeyInit},
    Aes256Gcm, Nonce,
};
use argon2::Argon2;
use rand::RngCore;
use secrecy::{ExposeSecret, Secret};
use zeroize::Zeroize;

/// Argon2id parameter configuration.
pub struct Argon2Params {
    /// Memory cost in KiB (default: 65536 = 64 MiB).
    pub memory_cost_kb: u32,
    /// Number of iterations (default: 3).
    pub time_cost: u32,
    /// Degree of parallelism (default: 4).
    pub parallelism: u32,
    /// Output key length in bytes (default: 32).
    pub output_len: usize,
}

impl Default for Argon2Params {
    fn default() -> Self {
        Self {
            memory_cost_kb: 65536,
            time_cost: 3,
            parallelism: 4,
            output_len: 32,
        }
    }
}

/// Derive a 32-byte encryption key from PIN + salt using Argon2id.
pub(crate) fn derive_key_from_pin(
    pin: &Secret<String>,
    salt: &[u8],
    params: &Argon2Params,
) -> Result<Secret<Vec<u8>>, CoreError> {
    let argon2 = Argon2::new(
        argon2::Algorithm::Argon2id,
        argon2::Version::V0x13,
        argon2::Params::new(
            params.memory_cost_kb,
            params.time_cost,
            params.parallelism,
            Some(params.output_len),
        )
        .map_err(|_| CoreError::KeyDerivationFailed)?,
    );

    let mut key = vec![0u8; params.output_len];
    argon2
        .hash_password_into(pin.expose_secret().as_bytes(), salt, &mut key)
        .map_err(|_| CoreError::KeyDerivationFailed)?;

    Ok(Secret::new(key))
}

/// Encrypt a BIP-39 seed with AES-256-GCM.
///
/// Generates a random 12-byte nonce. The caller provides the encryption key
/// (derived from PIN via Argon2id) and a pre-generated salt.
#[allow(dead_code)] // Used by hd module and FFI layer in later tasks
pub(crate) fn encrypt_seed(
    seed: &[u8],
    key: &Secret<Vec<u8>>,
    salt: Vec<u8>,
) -> Result<EncryptedSeed, CoreError> {
    let cipher =
        Aes256Gcm::new_from_slice(key.expose_secret()).map_err(|_| CoreError::EncryptionFailed)?;

    let mut nonce_bytes = [0u8; 12];
    rand::thread_rng().fill_bytes(&mut nonce_bytes);
    let nonce = Nonce::from(nonce_bytes);

    let ciphertext = cipher
        .encrypt(&nonce, seed)
        .map_err(|_| CoreError::EncryptionFailed)?;

    Ok(EncryptedSeed {
        ciphertext,
        nonce: nonce_bytes.to_vec(),
        salt,
    })
}

/// Decrypt an encrypted seed with AES-256-GCM.
///
/// Returns the plaintext seed wrapped in Secret for zeroize-on-drop.
pub(crate) fn decrypt_seed(
    encrypted: &EncryptedSeed,
    key: &Secret<Vec<u8>>,
) -> Result<Secret<Vec<u8>>, CoreError> {
    let cipher =
        Aes256Gcm::new_from_slice(key.expose_secret()).map_err(|_| CoreError::DecryptionFailed)?;

    let nonce_array: [u8; 12] = encrypted
        .nonce
        .as_slice()
        .try_into()
        .map_err(|_| CoreError::DecryptionFailed)?;
    let nonce = Nonce::from(nonce_array);

    let mut plaintext = cipher
        .decrypt(&nonce, encrypted.ciphertext.as_ref())
        .map_err(|_| CoreError::DecryptionFailed)?;

    let result = Secret::new(plaintext.clone());
    plaintext.zeroize();
    Ok(result)
}

/// Verify PIN correctness by attempting decryption.
///
/// Returns `Ok(true)` if decryption succeeds (GCM tag valid), `Ok(false)` otherwise.
pub fn verify_pin(encrypted_seed: &EncryptedSeed, pin: &Secret<String>) -> Result<bool, CoreError> {
    let params = Argon2Params::default();
    let key = derive_key_from_pin(pin, &encrypted_seed.salt, &params)?;
    match decrypt_seed(encrypted_seed, &key) {
        Ok(_) => Ok(true),
        Err(CoreError::DecryptionFailed) => Ok(false),
        Err(e) => Err(e),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn test_params() -> Argon2Params {
        // Use fast params for tests
        Argon2Params {
            memory_cost_kb: 1024, // 1 MiB for fast tests
            time_cost: 1,
            parallelism: 1,
            output_len: 32,
        }
    }

    fn make_pin(s: &str) -> Secret<String> {
        Secret::new(s.to_string())
    }

    fn random_salt() -> Vec<u8> {
        let mut salt = vec![0u8; 16];
        rand::thread_rng().fill_bytes(&mut salt);
        salt
    }

    // RU-039
    #[test]
    fn derive_key_produces_32_bytes() {
        let pin = make_pin("123456");
        let salt = random_salt();
        let key = derive_key_from_pin(&pin, &salt, &test_params()).unwrap();
        assert_eq!(key.expose_secret().len(), 32);
    }

    // RU-040
    #[test]
    fn same_input_produces_same_key() {
        let pin = make_pin("123456");
        let salt = random_salt();
        let params = test_params();
        let k1 = derive_key_from_pin(&pin, &salt, &params).unwrap();
        let k2 = derive_key_from_pin(&pin, &salt, &params).unwrap();
        assert_eq!(k1.expose_secret(), k2.expose_secret());
    }

    // RU-041
    #[test]
    fn different_pin_produces_different_key() {
        let salt = random_salt();
        let params = test_params();
        let k1 = derive_key_from_pin(&make_pin("123456"), &salt, &params).unwrap();
        let k2 = derive_key_from_pin(&make_pin("654321"), &salt, &params).unwrap();
        assert_ne!(k1.expose_secret(), k2.expose_secret());
    }

    // RU-042
    #[test]
    fn different_salt_produces_different_key() {
        let pin = make_pin("123456");
        let params = test_params();
        let k1 = derive_key_from_pin(&pin, &random_salt(), &params).unwrap();
        let k2 = derive_key_from_pin(&pin, &random_salt(), &params).unwrap();
        assert_ne!(k1.expose_secret(), k2.expose_secret());
    }

    // RU-043
    #[test]
    fn default_params_match_spec() {
        let p = Argon2Params::default();
        assert_eq!(p.memory_cost_kb, 65536);
        assert_eq!(p.time_cost, 3);
        assert_eq!(p.parallelism, 4);
        assert_eq!(p.output_len, 32);
    }

    // RU-044
    #[test]
    fn encrypt_decrypt_roundtrip() {
        let pin = make_pin("123456");
        let salt = random_salt();
        let params = test_params();
        let key = derive_key_from_pin(&pin, &salt, &params).unwrap();

        let seed = vec![42u8; 64];
        let encrypted = encrypt_seed(&seed, &key, salt).unwrap();
        let decrypted = decrypt_seed(&encrypted, &key).unwrap();
        assert_eq!(decrypted.expose_secret().as_slice(), &seed);
    }

    // RU-045
    #[test]
    fn encrypted_seed_has_correct_field_lengths() {
        let pin = make_pin("123456");
        let salt = random_salt();
        let params = test_params();
        let key = derive_key_from_pin(&pin, &salt.clone(), &params).unwrap();

        let encrypted = encrypt_seed(&[0u8; 64], &key, salt).unwrap();
        assert_eq!(encrypted.nonce.len(), 12);
        assert_eq!(encrypted.salt.len(), 16);
        assert!(!encrypted.ciphertext.is_empty());
    }

    // RU-046
    #[test]
    fn wrong_key_decryption_fails() {
        let salt = random_salt();
        let params = test_params();
        let key_a = derive_key_from_pin(&make_pin("111111"), &salt, &params).unwrap();
        let key_b = derive_key_from_pin(&make_pin("222222"), &salt, &params).unwrap();

        let encrypted = encrypt_seed(&[0u8; 64], &key_a, salt).unwrap();
        let result = decrypt_seed(&encrypted, &key_b);
        assert!(result.is_err());
    }

    // RU-047
    #[test]
    fn tampered_ciphertext_fails() {
        let pin = make_pin("123456");
        let salt = random_salt();
        let params = test_params();
        let key = derive_key_from_pin(&pin, &salt.clone(), &params).unwrap();

        let mut encrypted = encrypt_seed(&[0u8; 64], &key, salt).unwrap();
        encrypted.ciphertext[0] ^= 0xFF;
        assert!(decrypt_seed(&encrypted, &key).is_err());
    }

    // RU-048
    #[test]
    fn tampered_nonce_fails() {
        let pin = make_pin("123456");
        let salt = random_salt();
        let params = test_params();
        let key = derive_key_from_pin(&pin, &salt.clone(), &params).unwrap();

        let mut encrypted = encrypt_seed(&[0u8; 64], &key, salt).unwrap();
        encrypted.nonce[0] ^= 0xFF;
        assert!(decrypt_seed(&encrypted, &key).is_err());
    }

    // RU-049
    #[test]
    fn correct_pin_verifies() {
        let pin = make_pin("123456");
        let salt = random_salt();
        let params = test_params();
        let key = derive_key_from_pin(&pin, &salt.clone(), &params).unwrap();

        let encrypted = encrypt_seed(&[0u8; 64], &key, salt).unwrap();
        // verify_pin uses default params (64MB) — test logic directly with test params
        let key2 = derive_key_from_pin(&pin, &encrypted.salt, &params).unwrap();
        assert!(decrypt_seed(&encrypted, &key2).is_ok());
    }

    // RU-050
    #[test]
    fn wrong_pin_fails_verification() {
        let salt = random_salt();
        let params = test_params();
        let key = derive_key_from_pin(&make_pin("123456"), &salt.clone(), &params).unwrap();

        let encrypted = encrypt_seed(&[0u8; 64], &key, salt).unwrap();
        let wrong_key = derive_key_from_pin(&make_pin("654321"), &encrypted.salt, &params).unwrap();
        assert!(decrypt_seed(&encrypted, &wrong_key).is_err());
    }
}
