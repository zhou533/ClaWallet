//! BIP-39 mnemonic generation, validation, and backup verification.

use crate::error::CoreError;
use crate::types::{MnemonicPhrase, WordSuggestion};
use bip39::{Language, Mnemonic, MnemonicType};

/// Generate a 12-word BIP-39 mnemonic (128-bit entropy).
///
/// The returned `MnemonicPhrase` is zeroized on drop. Caller must use it
/// promptly and allow it to be dropped when no longer needed.
pub fn generate_mnemonic() -> Result<MnemonicPhrase, CoreError> {
    let mnemonic = Mnemonic::new(MnemonicType::Words12, Language::English);
    let words: Vec<String> = mnemonic.phrase().split(' ').map(String::from).collect();
    Ok(MnemonicPhrase::new(words))
}

/// Validate a mnemonic phrase against BIP-39 checksum.
///
/// Accepts 12-word (128-bit) and 24-word (256-bit) mnemonics.
/// Returns `Err(InvalidWordCount)` for wrong counts, `Err(InvalidMnemonic)` for
/// invalid words or failed checksum.
pub fn validate_mnemonic(words: &[String]) -> Result<bool, CoreError> {
    let count = words.len();
    if count != 12 && count != 24 {
        return Err(CoreError::InvalidWordCount(count));
    }
    let phrase = words.join(" ");
    match Mnemonic::from_phrase(&phrase, Language::English) {
        Ok(_) => Ok(true),
        Err(_) => Err(CoreError::InvalidMnemonic),
    }
}

/// BIP-39 wordlist prefix match — returns up to 5 matching candidates.
///
/// Case-insensitive. Empty prefix returns empty list.
pub fn suggest_words(prefix: &str) -> Vec<WordSuggestion> {
    if prefix.is_empty() {
        return Vec::new();
    }
    let lower = prefix.to_lowercase();
    let wordlist = Language::English.wordlist();
    let all_words = wordlist.get_words_by_prefix("");
    wordlist
        .get_words_by_prefix(&lower)
        .iter()
        .take(5)
        .map(|w| {
            let idx = all_words
                .iter()
                .position(|aw| aw == w)
                .unwrap_or(0);
            WordSuggestion {
                word: w.to_string(),
                index: idx as u16,
            }
        })
        .collect()
}

/// Verify backup words at specific positions.
///
/// `positions` are 0-based indices into the mnemonic.
/// Returns a `Vec<bool>` indicating whether each answer matches.
pub fn verify_backup_words(
    mnemonic: &MnemonicPhrase,
    positions: &[usize],
    answers: &[String],
) -> Vec<bool> {
    let words = mnemonic.words();
    positions
        .iter()
        .zip(answers.iter())
        .map(|(&pos, answer)| {
            words
                .get(pos)
                .map(|w| w == answer)
                .unwrap_or(false)
        })
        .collect()
}

/// Pick 3 random non-repeating positions for backup verification.
///
/// Returns 3 distinct indices in `[0, word_count)`, sorted ascending.
pub fn pick_verification_positions(word_count: usize) -> Vec<usize> {
    use rand::seq::SliceRandom;
    let mut rng = rand::thread_rng();
    let mut positions: Vec<usize> = (0..word_count).collect();
    positions.shuffle(&mut rng);
    let mut selected: Vec<usize> = positions.into_iter().take(3).collect();
    selected.sort();
    selected
}

#[cfg(test)]
mod tests {
    use super::*;

    // RU-001
    #[test]
    fn generate_mnemonic_returns_12_words() {
        let mnemonic = generate_mnemonic().unwrap();
        assert_eq!(mnemonic.word_count(), 12);
    }

    // RU-002
    #[test]
    fn generated_words_are_in_bip39_wordlist() {
        let mnemonic = generate_mnemonic().unwrap();
        let wordlist = Language::English.wordlist();
        let all_words = wordlist.get_words_by_prefix("");
        for word in mnemonic.words() {
            assert!(
                all_words.iter().any(|w| w == word),
                "Word '{}' not in BIP-39 wordlist",
                word
            );
        }
    }

    // RU-003
    #[test]
    fn generated_mnemonic_passes_validation() {
        let mnemonic = generate_mnemonic().unwrap();
        let result = validate_mnemonic(mnemonic.words()).unwrap();
        assert!(result);
    }

    // RU-004
    #[test]
    fn entropy_quality_no_duplicates_in_100_generations() {
        let mut all: Vec<String> = Vec::new();
        for _ in 0..100 {
            let m = generate_mnemonic().unwrap();
            let phrase = m.words().join(" ");
            assert!(!all.contains(&phrase), "Duplicate mnemonic generated");
            all.push(phrase);
        }
    }

    // RU-005
    #[test]
    fn generated_mnemonic_is_128_bit_entropy() {
        let m = generate_mnemonic().unwrap();
        // 12 words = 132 bits = 128 bit entropy + 4 bit checksum
        assert_eq!(m.word_count(), 12);
    }

    // RU-006
    #[test]
    fn valid_12_word_mnemonic_passes() {
        let words: Vec<String> = "abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon about"
            .split(' ').map(String::from).collect();
        assert!(validate_mnemonic(&words).unwrap());
    }

    // RU-007
    #[test]
    fn valid_24_word_mnemonic_passes() {
        let words: Vec<String> = "abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon art"
            .split(' ').map(String::from).collect();
        assert!(validate_mnemonic(&words).unwrap());
    }

    // RU-008
    #[test]
    fn invalid_checksum_is_rejected() {
        let words: Vec<String> = "abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon zoo"
            .split(' ').map(String::from).collect();
        assert!(validate_mnemonic(&words).is_err());
    }

    // RU-009
    #[test]
    fn eleven_words_rejected() {
        let words: Vec<String> = "abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon"
            .split(' ').map(String::from).collect();
        let err = validate_mnemonic(&words).unwrap_err();
        assert!(matches!(err, CoreError::InvalidWordCount(11)));
    }

    // RU-010
    #[test]
    fn thirteen_words_rejected() {
        let words: Vec<String> = (0..13).map(|_| "abandon".to_string()).collect();
        let err = validate_mnemonic(&words).unwrap_err();
        assert!(matches!(err, CoreError::InvalidWordCount(13)));
    }

    // RU-011
    #[test]
    fn zero_words_rejected() {
        let words: Vec<String> = vec![];
        let err = validate_mnemonic(&words).unwrap_err();
        assert!(matches!(err, CoreError::InvalidWordCount(0)));
    }

    // RU-012
    #[test]
    fn non_bip39_words_rejected() {
        let mut words: Vec<String> = "abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon about"
            .split(' ').map(String::from).collect();
        words[0] = "xyz123".to_string();
        assert!(validate_mnemonic(&words).is_err());
    }

    // RU-014
    #[test]
    fn suggest_words_returns_matches() {
        let suggestions = suggest_words("aban");
        assert!(!suggestions.is_empty());
        assert!(suggestions.iter().any(|s| s.word == "abandon"));
    }

    // RU-015
    #[test]
    fn suggest_words_case_insensitive() {
        let lower = suggest_words("aban");
        let upper = suggest_words("Aban");
        assert_eq!(lower.len(), upper.len());
        for (l, u) in lower.iter().zip(upper.iter()) {
            assert_eq!(l.word, u.word);
        }
    }

    // RU-016
    #[test]
    fn suggest_words_empty_prefix_returns_empty() {
        let suggestions = suggest_words("");
        assert!(suggestions.is_empty());
    }

    // RU-017
    #[test]
    fn suggest_words_no_match_returns_empty() {
        let suggestions = suggest_words("zzzzz");
        assert!(suggestions.is_empty());
    }

    // RU-018
    #[test]
    fn suggest_words_exact_match_returns_single() {
        let suggestions = suggest_words("abandon");
        assert!(suggestions.iter().any(|s| s.word == "abandon"));
    }

    // RU-019
    #[test]
    fn suggest_words_returns_at_most_5() {
        let suggestions = suggest_words("a");
        assert!(suggestions.len() <= 5);
    }

    // RU-020
    #[test]
    fn verify_backup_all_correct() {
        let m = generate_mnemonic().unwrap();
        let words = m.words();
        let positions = vec![0, 5, 11];
        let answers: Vec<String> = positions.iter().map(|&p| words[p].clone()).collect();
        let results = verify_backup_words(&m, &positions, &answers);
        assert_eq!(results, vec![true, true, true]);
    }

    // RU-021
    #[test]
    fn verify_backup_all_wrong() {
        let m = generate_mnemonic().unwrap();
        let positions = vec![0, 5, 11];
        let answers = vec!["wrong1".to_string(), "wrong2".to_string(), "wrong3".to_string()];
        let results = verify_backup_words(&m, &positions, &answers);
        assert_eq!(results, vec![false, false, false]);
    }

    // RU-022
    #[test]
    fn verify_backup_partial_correct() {
        let m = generate_mnemonic().unwrap();
        let words = m.words();
        let positions = vec![0, 5, 11];
        let answers = vec![words[0].clone(), "wrong".to_string(), "wrong".to_string()];
        let results = verify_backup_words(&m, &positions, &answers);
        assert_eq!(results, vec![true, false, false]);
    }

    // RU-023
    #[test]
    fn verify_backup_case_sensitive() {
        let m = generate_mnemonic().unwrap();
        let words = m.words();
        let positions = vec![0, 5, 11];
        let answers: Vec<String> = positions.iter().map(|&p| {
            let w = words[p].clone();
            w[..1].to_uppercase() + &w[1..]
        }).collect();
        let results = verify_backup_words(&m, &positions, &answers);
        // BIP-39 is all lowercase; capitalized should fail
        assert_eq!(results, vec![false, false, false]);
    }

    // RU-024
    #[test]
    fn pick_positions_returns_3_distinct() {
        let positions = pick_verification_positions(12);
        assert_eq!(positions.len(), 3);
        let mut unique = positions.clone();
        unique.sort();
        unique.dedup();
        assert_eq!(unique.len(), 3);
    }

    // RU-025
    #[test]
    fn pick_positions_in_valid_range() {
        for _ in 0..50 {
            let positions = pick_verification_positions(12);
            for p in &positions {
                assert!(*p < 12, "Position {} out of range", p);
            }
        }
    }

    // RU-026
    #[test]
    fn pick_positions_vary_across_calls() {
        let mut all_same = true;
        let first = pick_verification_positions(12);
        for _ in 0..50 {
            let p = pick_verification_positions(12);
            if p != first {
                all_same = false;
                break;
            }
        }
        assert!(!all_same, "50 calls produced identical positions — entropy issue");
    }
}
