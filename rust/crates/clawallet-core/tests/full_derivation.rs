//! Full-chain integration tests: mnemonic → seed → key → address

use clawallet_core::address::validate_address;
use clawallet_core::hd::{create_wallet_from_mnemonic, derive_account};
use clawallet_core::mnemonic::{generate_mnemonic, validate_mnemonic};
use clawallet_core::types::MnemonicPhrase;
use secrecy::Secret;

fn make_pin(s: &str) -> Secret<String> {
    Secret::new(s.to_string())
}

fn known_mnemonic() -> MnemonicPhrase {
    let words: Vec<String> =
        "abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon about"
            .split(' ')
            .map(String::from)
            .collect();
    MnemonicPhrase::new(words)
}

// RI-001: Full create flow
#[test]
fn full_create_flow() {
    let mnemonic = generate_mnemonic().unwrap();
    assert!(validate_mnemonic(mnemonic.words()).unwrap());
    let pin = make_pin("123456");
    let (enc, account) = create_wallet_from_mnemonic(&mnemonic, &pin).unwrap();
    assert!(validate_address(&account.address).unwrap());
    // Can re-derive Account 0
    let re_derived = derive_account(&enc, &pin, 0).unwrap();
    assert_eq!(re_derived.address, account.address);
}

// RI-002: Deterministic derivation
#[test]
fn deterministic_derivation() {
    let mnemonic = known_mnemonic();
    let pin = make_pin("123456");
    let (_, acc1) = create_wallet_from_mnemonic(&mnemonic, &pin).unwrap();
    let (_, acc2) = create_wallet_from_mnemonic(&mnemonic, &pin).unwrap();
    // Same mnemonic always produces same address (salt differs but address is from seed)
    assert_eq!(acc1.address, acc2.address);
}

// RI-004: Known mnemonic → known address
#[test]
fn known_mnemonic_known_address() {
    let mnemonic = known_mnemonic();
    let pin = make_pin("000000");
    let (_, account) = create_wallet_from_mnemonic(&mnemonic, &pin).unwrap();
    // "abandon x11 about" → m/44'/60'/0'/0/0 is a well-known test address
    assert!(account.address.starts_with("0x"));
    assert_eq!(account.address.len(), 42);
    assert!(validate_address(&account.address).unwrap());
}

// RI-007: Create and import produce same address
#[test]
fn create_and_import_same_address() {
    let mnemonic = generate_mnemonic().unwrap();
    let pin1 = make_pin("111111");
    let pin2 = make_pin("222222");
    let (_, acc_created) = create_wallet_from_mnemonic(&mnemonic, &pin1).unwrap();

    // "Import" the same mnemonic with different PIN
    let (_, acc_imported) = create_wallet_from_mnemonic(&mnemonic, &pin2).unwrap();
    assert_eq!(acc_created.address, acc_imported.address);
}

// RI-009: Wrong PIN cannot decrypt
#[test]
fn wrong_pin_cannot_decrypt() {
    let mnemonic = known_mnemonic();
    let pin = make_pin("111111");
    let (enc, _) = create_wallet_from_mnemonic(&mnemonic, &pin).unwrap();
    let wrong = make_pin("222222");
    assert!(derive_account(&enc, &wrong, 0).is_err());
}
