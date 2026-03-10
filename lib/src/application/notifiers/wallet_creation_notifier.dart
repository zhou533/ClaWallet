import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/account.dart';
import '../../domain/repositories/wallet_repository.dart';
import '../../services/mnemonic_service.dart';
import '../providers/wallet_providers.dart';

// ---------------------------------------------------------------------------
// State
// ---------------------------------------------------------------------------

/// State machine for the wallet creation flow.
sealed class WalletCreationState {
  const WalletCreationState();
}

class WalletCreationInitial extends WalletCreationState {
  const WalletCreationInitial();
}

class WalletCreationPinSetup extends WalletCreationState {
  const WalletCreationPinSetup();
}

class WalletCreationPinConfirm extends WalletCreationState {
  const WalletCreationPinConfirm({required this.firstPin});
  final String firstPin;
}

class WalletCreationGeneratingMnemonic extends WalletCreationState {
  const WalletCreationGeneratingMnemonic();
}

class WalletCreationMnemonicDisplay extends WalletCreationState {
  const WalletCreationMnemonicDisplay({required this.words});
  final List<String> words;
}

class WalletCreationMnemonicVerification extends WalletCreationState {
  const WalletCreationMnemonicVerification({
    required this.words,
    required this.positions,
  });
  final List<String> words;
  final List<int> positions;
}

class WalletCreationVerificationFailed extends WalletCreationState {
  const WalletCreationVerificationFailed({
    required this.words,
    required this.positions,
    required this.results,
  });
  final List<String> words;
  final List<int> positions;
  final List<bool> results;
}

class WalletCreationCreatingWallet extends WalletCreationState {
  const WalletCreationCreatingWallet();
}

class WalletCreationCompleted extends WalletCreationState {
  const WalletCreationCompleted({required this.account});
  final Account account;
}

class WalletCreationError extends WalletCreationState {
  const WalletCreationError({required this.message});
  final String message;
}

// ---------------------------------------------------------------------------
// Notifier
// ---------------------------------------------------------------------------

/// Manages the wallet creation flow as a state machine.
class WalletCreationNotifier extends Notifier<WalletCreationState> {
  late final WalletRepository _repository;
  late final MnemonicService _mnemonicService;

  // Transient data held across states (cleared on completion/error).
  List<String> _mnemonicWords = [];
  String _pin = '';

  @override
  WalletCreationState build() {
    _repository = ref.watch(walletRepositoryProvider);
    _mnemonicService = ref.watch(mnemonicServiceProvider);
    return const WalletCreationInitial();
  }

  /// Begin creation — transition to PIN setup.
  void startCreation() {
    state = const WalletCreationPinSetup();
  }

  /// User entered first PIN.
  void submitPin(String pin) {
    if (state is! WalletCreationPinSetup) return;
    state = WalletCreationPinConfirm(firstPin: pin);
  }

  /// User confirmed PIN. Validates match, then generates mnemonic.
  Future<void> confirmPin(String pin) async {
    final current = state;
    if (current is! WalletCreationPinConfirm) return;

    if (pin != current.firstPin) {
      // Mismatch — go back to PIN setup.
      state = const WalletCreationPinSetup();
      return;
    }

    _pin = pin;
    state = const WalletCreationGeneratingMnemonic();

    try {
      _mnemonicWords = await _repository.generateMnemonic();
      state = WalletCreationMnemonicDisplay(words: _mnemonicWords);
    } on Exception catch (e) {
      state = WalletCreationError(message: e.toString());
    }
  }

  /// User has seen the mnemonic — move to verification.
  Future<void> confirmMnemonicViewed() async {
    if (state is! WalletCreationMnemonicDisplay) return;

    try {
      final positions = await _mnemonicService.pickVerificationPositions(
        _mnemonicWords.length,
      );
      state = WalletCreationMnemonicVerification(
        words: _mnemonicWords,
        positions: positions,
      );
    } on Exception catch (e) {
      state = WalletCreationError(message: e.toString());
    }
  }

  /// Verify the user's backup answers.
  Future<void> verifyBackup(List<String> answers) async {
    final current = state;
    if (current is! WalletCreationMnemonicVerification) return;

    try {
      final results = await _mnemonicService.verifyBackup(
        mnemonicWords: _mnemonicWords,
        positions: current.positions,
        answers: answers,
      );

      if (results.every((ok) => ok)) {
        await _finalizeCreation();
      } else {
        state = WalletCreationVerificationFailed(
          words: _mnemonicWords,
          positions: current.positions,
          results: results,
        );
      }
    } on Exception catch (e) {
      state = WalletCreationError(message: e.toString());
    }
  }

  /// Retry verification after failure.
  void retryVerification() {
    final current = state;
    if (current is! WalletCreationVerificationFailed) return;
    state = WalletCreationMnemonicVerification(
      words: current.words,
      positions: current.positions,
    );
  }

  /// Finalize wallet creation via repository.
  Future<void> _finalizeCreation() async {
    state = const WalletCreationCreatingWallet();

    try {
      final (_, account) = await _repository.createWallet(
        mnemonicWords: _mnemonicWords,
        pin: _pin,
        walletName: 'My Wallet',
      );
      _clearSensitive();
      state = WalletCreationCompleted(account: account);
      // Invalidate cached wallet state.
      ref.invalidate(currentWalletProvider);
      ref.invalidate(hasExistingWalletProvider);
    } on Exception catch (e) {
      _clearSensitive();
      state = WalletCreationError(message: e.toString());
    }
  }

  void _clearSensitive() {
    _mnemonicWords = [];
    _pin = '';
  }
}

/// Provider for the wallet creation notifier.
final walletCreationNotifierProvider =
    NotifierProvider<WalletCreationNotifier, WalletCreationState>(
      WalletCreationNotifier.new,
    );
