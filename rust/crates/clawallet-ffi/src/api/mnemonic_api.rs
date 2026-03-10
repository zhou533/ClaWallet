//! Mnemonic validation and helper FFI functions.

use crate::api::FfiWordSuggestion;
use clawallet_core::mnemonic;
use clawallet_core::types::MnemonicPhrase;

/// Validate a mnemonic phrase (BIP-39 checksum).
pub fn mnemonic_validate(words: Vec<String>) -> anyhow::Result<bool> {
    match mnemonic::validate_mnemonic(&words) {
        Ok(valid) => Ok(valid),
        Err(e) => Err(anyhow::anyhow!(e.to_string())),
    }
}

/// BIP-39 wordlist prefix auto-complete (max 5 results).
pub fn mnemonic_suggest(prefix: String) -> Vec<FfiWordSuggestion> {
    mnemonic::suggest_words(&prefix)
        .into_iter()
        .map(|s| FfiWordSuggestion {
            word: s.word,
            index: s.index as u32,
        })
        .collect()
}

/// Pick 3 random positions for backup verification.
pub fn mnemonic_pick_verification_positions(word_count: u32) -> Vec<u32> {
    mnemonic::pick_verification_positions(word_count as usize)
        .into_iter()
        .map(|p| p as u32)
        .collect()
}

/// Verify backup words at specific positions.
pub fn mnemonic_verify_backup(
    mnemonic_words: Vec<String>,
    positions: Vec<u32>,
    answers: Vec<String>,
) -> Vec<bool> {
    let mnemonic = MnemonicPhrase::new(mnemonic_words);
    let pos: Vec<usize> = positions.iter().map(|&p| p as usize).collect();
    mnemonic::verify_backup_words(&mnemonic, &pos, &answers)
}
