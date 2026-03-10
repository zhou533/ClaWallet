//! Ethereum address derivation and EIP-55 validation.

use crate::error::CoreError;
use k256::elliptic_curve::sec1::ToEncodedPoint;
use k256::PublicKey;
use sha3::{Digest, Keccak256};

/// Derive an EIP-55 checksummed Ethereum address from a 33-byte compressed public key.
///
/// 1. Decompress to 65-byte uncompressed key
/// 2. Take last 64 bytes, hash with Keccak-256
/// 3. Take last 20 bytes as address
/// 4. Apply EIP-55 mixed-case checksum
pub fn public_key_to_address(compressed_pubkey: &[u8]) -> Result<String, CoreError> {
    let pubkey =
        PublicKey::from_sec1_bytes(compressed_pubkey).map_err(|_| CoreError::InvalidPublicKey)?;

    let uncompressed = pubkey.to_encoded_point(false);
    let bytes = uncompressed.as_bytes();
    // Skip the 0x04 prefix byte, take the 64 bytes of x||y
    let hash = Keccak256::digest(&bytes[1..]);
    let addr_bytes = &hash[12..]; // last 20 bytes

    let addr_hex = hex::encode(addr_bytes);
    Ok(eip55_checksum(&addr_hex))
}

/// Apply EIP-55 mixed-case checksum encoding to a lowercase hex address.
fn eip55_checksum(addr_hex: &str) -> String {
    let hash = Keccak256::digest(addr_hex.as_bytes());
    let mut checksummed = String::with_capacity(42);
    checksummed.push_str("0x");
    for (i, c) in addr_hex.chars().enumerate() {
        if c.is_ascii_digit() {
            checksummed.push(c);
        } else {
            // If the ith nibble of the hash is >= 8, uppercase
            let nibble = hash[i / 2];
            let val = if i % 2 == 0 {
                nibble >> 4
            } else {
                nibble & 0x0F
            };
            if val >= 8 {
                checksummed.push(c.to_ascii_uppercase());
            } else {
                checksummed.push(c);
            }
        }
    }
    checksummed
}

/// Validate an Ethereum address format, optionally checking EIP-55 checksum.
///
/// - Must start with "0x"
/// - Must be 42 characters total (0x + 40 hex)
/// - If mixed-case, must pass EIP-55 checksum
pub fn validate_address(address: &str) -> Result<bool, CoreError> {
    if !address.starts_with("0x") {
        return Err(CoreError::InvalidAddress);
    }
    let hex_part = &address[2..];
    if hex_part.len() != 40 {
        return Err(CoreError::InvalidAddress);
    }
    // Check all characters are valid hex
    if !hex_part.chars().all(|c| c.is_ascii_hexdigit()) {
        return Err(CoreError::InvalidAddress);
    }
    // If all lowercase or all uppercase, it's valid (no checksum to verify)
    if hex_part == hex_part.to_lowercase() || hex_part == hex_part.to_uppercase() {
        return Ok(true);
    }
    // Mixed case — verify EIP-55
    let expected = eip55_checksum(&hex_part.to_lowercase());
    Ok(address == expected)
}

#[cfg(test)]
mod tests {
    use super::*;

    // Known test vector: a valid compressed public key
    fn test_pubkey_and_address() -> (Vec<u8>, &'static str) {
        let pubkey = hex::decode(
            "0339a36013301597daef41fbe593a02cc513d0b55527ec2df1050e2e8ff49c85c2",
        )
        .unwrap();
        (pubkey, "") // We'll verify format, not exact address for this vector
    }

    // RU-051: Known pubkey generates valid address
    #[test]
    fn known_pubkey_generates_valid_address() {
        let (pubkey, _) = test_pubkey_and_address();
        let address = public_key_to_address(&pubkey).unwrap();
        assert!(address.starts_with("0x"));
        assert_eq!(address.len(), 42);
        assert!(validate_address(&address).unwrap());
    }

    // RU-052: EIP-55 checksum is correct
    #[test]
    fn eip55_checksum_is_correct() {
        // EIP-55 test vectors from the spec
        assert!(validate_address("0x5aAeb6053F3E94C9b9A09f33669435E7Ef1BeAed").unwrap());
        assert!(validate_address("0xfB6916095ca1df60bB79Ce92cE3Ea74c37c5d359").unwrap());
        assert!(validate_address("0xdbF03B407c01E7cD3CBea99509d93f8DDDC8C6FB").unwrap());
        assert!(validate_address("0xD1220A0cf47c7B9Be7A2E6BA89F429762e7b9aDb").unwrap());
    }

    // RU-053: Invalid pubkey rejected
    #[test]
    fn invalid_pubkey_rejected() {
        let bad = vec![0x03; 33]; // Not a valid secp256k1 point
        assert!(matches!(
            public_key_to_address(&bad),
            Err(CoreError::InvalidPublicKey)
        ));
    }

    // RU-054: Wrong length pubkey rejected
    #[test]
    fn wrong_length_pubkey_rejected() {
        let short = vec![0x02; 32];
        assert!(matches!(
            public_key_to_address(&short),
            Err(CoreError::InvalidPublicKey)
        ));
    }

    // RU-055
    #[test]
    fn valid_eip55_address_passes() {
        assert!(validate_address("0x5aAeb6053F3E94C9b9A09f33669435E7Ef1BeAed").unwrap());
    }

    // RU-056: All lowercase passes (no checksum to verify)
    #[test]
    fn all_lowercase_address_passes() {
        assert!(validate_address("0x5aaeb6053f3e94c9b9a09f33669435e7ef1beaed").unwrap());
    }

    // RU-057
    #[test]
    fn no_0x_prefix_rejected() {
        assert!(matches!(
            validate_address("5aAeb6053F3E94C9b9A09f33669435E7Ef1BeAed"),
            Err(CoreError::InvalidAddress)
        ));
    }

    // RU-058
    #[test]
    fn wrong_length_rejected() {
        assert!(matches!(
            validate_address("0x1234"),
            Err(CoreError::InvalidAddress)
        ));
    }

    // RU-059
    #[test]
    fn non_hex_chars_rejected() {
        assert!(matches!(
            validate_address("0xGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGG"),
            Err(CoreError::InvalidAddress)
        ));
    }

    // Wrong EIP-55 checksum (mixed case but incorrect)
    #[test]
    fn wrong_eip55_checksum_rejected() {
        // Flip one letter's case to break checksum
        assert!(!validate_address("0x5AAeb6053F3E94C9b9A09f33669435E7Ef1BeAed").unwrap());
    }
}
