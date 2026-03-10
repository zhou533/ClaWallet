#![warn(missing_docs)]
#![deny(unsafe_code)]

//! ClaWallet Core — pure cryptographic library for Ethereum HD wallet operations.
//!
//! This crate handles BIP-39 mnemonic generation/validation, BIP-32/44 HD key
//! derivation, Argon2id-based PIN-to-key derivation, and AES-256-GCM seed encryption.
//! No FFI dependencies — can be tested and audited independently.

pub mod address;
pub mod error;
pub mod hd;
pub mod keystore;
pub mod mnemonic;
pub mod types;
