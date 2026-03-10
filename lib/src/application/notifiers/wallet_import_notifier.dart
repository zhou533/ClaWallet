import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/account.dart';
import '../../domain/repositories/wallet_repository.dart';
import '../../services/mnemonic_service.dart';
import '../providers/wallet_providers.dart';

// ---------------------------------------------------------------------------
// State
// ---------------------------------------------------------------------------

/// State machine for the wallet import flow.
sealed class WalletImportState {
  const WalletImportState();
}

class WalletImportInitial extends WalletImportState {
  const WalletImportInitial();
}

class WalletImportMnemonicInput extends WalletImportState {
  const WalletImportMnemonicInput();
}

class WalletImportValidatingMnemonic extends WalletImportState {
  const WalletImportValidatingMnemonic();
}

class WalletImportMnemonicInvalid extends WalletImportState {
  const WalletImportMnemonicInvalid();
}

class WalletImportPinSetup extends WalletImportState {
  const WalletImportPinSetup();
}

class WalletImportPinConfirm extends WalletImportState {
  const WalletImportPinConfirm({required this.firstPin});
  final String firstPin;
}

class WalletImportImporting extends WalletImportState {
  const WalletImportImporting();
}

class WalletImportCompleted extends WalletImportState {
  const WalletImportCompleted({required this.account});
  final Account account;
}

class WalletImportError extends WalletImportState {
  const WalletImportError({required this.message});
  final String message;
}

// ---------------------------------------------------------------------------
// Notifier
// ---------------------------------------------------------------------------

/// Manages the wallet import flow as a state machine.
class WalletImportNotifier extends Notifier<WalletImportState> {
  late final WalletRepository _repository;
  late final MnemonicService _mnemonicService;

  // Transient data held across states (cleared on completion/error).
  List<String> _mnemonicWords = [];
  String _pin = '';

  @override
  WalletImportState build() {
    _repository = ref.watch(walletRepositoryProvider);
    _mnemonicService = ref.watch(mnemonicServiceProvider);
    return const WalletImportInitial();
  }

  /// Begin import — transition to mnemonic input.
  void startImport() {
    state = const WalletImportMnemonicInput();
  }

  /// User submitted mnemonic words — validate them.
  Future<void> submitMnemonic(List<String> words) async {
    if (state is! WalletImportMnemonicInput &&
        state is! WalletImportMnemonicInvalid) {
      return;
    }

    state = const WalletImportValidatingMnemonic();

    try {
      final valid = await _mnemonicService.validateMnemonic(words);
      if (valid) {
        _mnemonicWords = List.unmodifiable(words);
        state = const WalletImportPinSetup();
      } else {
        state = const WalletImportMnemonicInvalid();
      }
    } on Exception catch (e) {
      state = WalletImportError(message: e.toString());
    }
  }

  /// User entered first PIN.
  void submitPin(String pin) {
    if (state is! WalletImportPinSetup) return;
    state = WalletImportPinConfirm(firstPin: pin);
  }

  /// User confirmed PIN. Validates match, then imports wallet.
  Future<void> confirmPin(String pin) async {
    final current = state;
    if (current is! WalletImportPinConfirm) return;

    if (pin != current.firstPin) {
      // Mismatch — go back to PIN setup.
      state = const WalletImportPinSetup();
      return;
    }

    _pin = pin;
    state = const WalletImportImporting();

    try {
      final (_, account) = await _repository.importWallet(
        mnemonicWords: _mnemonicWords,
        pin: _pin,
        walletName: 'My Wallet',
      );
      _clearSensitive();
      state = WalletImportCompleted(account: account);
      // Invalidate cached wallet state.
      ref.invalidate(currentWalletProvider);
      ref.invalidate(hasExistingWalletProvider);
    } on Exception catch (e) {
      _clearSensitive();
      state = WalletImportError(message: e.toString());
    }
  }

  /// Go back to mnemonic input from invalid state.
  void retryMnemonic() {
    if (state is! WalletImportMnemonicInvalid) return;
    state = const WalletImportMnemonicInput();
  }

  void _clearSensitive() {
    _mnemonicWords = [];
    _pin = '';
  }
}

/// Provider for the wallet import notifier.
final walletImportNotifierProvider =
    NotifierProvider<WalletImportNotifier, WalletImportState>(
      WalletImportNotifier.new,
    );
